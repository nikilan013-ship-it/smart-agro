"""Virtual Smart Agro board: replays a scenario into Firebase and obeys pump commands.

It behaves like firmware/src/main.cpp so the app (P4) and Jarvis (P5) can be built without
the real board. The pump rules are a copy of firmware/lib/pump_logic (same numbers, same
result words) and are unit-tested; the firmware stays the real safety authority.

Run (from twin/):
  python -m smart_agro.virtual_device --target emulator --scenario drought --steps 5
  python -m smart_agro.virtual_device --target live --scenario healthy --minutes 5 --interval 10
"""
from __future__ import annotations

import argparse
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

from . import scenarios
from .rtdb_rest import SERVER_TIMESTAMP, FirebaseError, Session, Target, load_env

# Same values as firmware/lib/pump_logic/safety_config.h — never read these from Firebase.
MAX_RUN_S = 20
MIN_GAP_S = 10 * 60
STALE_S = 60
FUTURE_TOLERANCE_S = 5
MIN_REQUEST_S = 1
ID_MAX = 40


@dataclass
class PumpController:
    """Pure pump logic. Times are passed in: mono_s (steady clock) and epoch_s (wall clock)."""
    on: bool = False
    has_run: bool = False
    start_s: float = 0.0
    run_s: float = 0.0
    off_s: float = 0.0
    last_id: str = ""

    def tick(self, mono_s: float) -> bool:
        """Turn off when time is up. Returns True exactly when the pump just stopped."""
        if not self.on:
            return False
        elapsed = mono_s - self.start_s
        if elapsed >= self.run_s or elapsed >= MAX_RUN_S:
            self.on, self.has_run, self.off_s = False, True, mono_s
            return True
        return False

    def cooldown_remaining(self, mono_s: float) -> float:
        if self.on:
            return MIN_GAP_S
        if not self.has_run:
            return 0.0
        since = mono_s - self.off_s
        return 0.0 if since >= MIN_GAP_S else MIN_GAP_S - since

    def handle(self, cmd: dict, mono_s: float, epoch_s: float) -> str:
        self.tick(mono_s)
        cid = cmd.get("id")
        if not isinstance(cid, str) or not (0 < len(cid) <= ID_MAX):
            return "refused:invalid"
        if cid == self.last_id:
            return "ignored:duplicate"
        self.last_id = cid

        if epoch_s <= 0:
            return "ignored:stale"
        req = cmd.get("requested_at")
        req_s = req // 1000 if isinstance(req, int) and not isinstance(req, bool) else 0
        age = int(epoch_s) - req_s
        if age > STALE_S or age < -FUTURE_TOLERANCE_S:
            return "ignored:stale"

        secs = cmd.get("seconds")
        if not isinstance(secs, int) or isinstance(secs, bool) or secs < MIN_REQUEST_S:
            return "refused:invalid"
        if self.on:
            return "refused:busy"
        if self.cooldown_remaining(mono_s) > 0:
            return "refused:cooldown"

        clamped = secs > MAX_RUN_S
        self.run_s = MAX_RUN_S if clamped else secs
        self.start_s, self.on = mono_s, True
        return "clamped" if clamped else "started"


@dataclass
class VirtualDevice:
    session: Session
    device_id: str
    scenario: str = "healthy"
    pump: PumpController = field(default_factory=PumpController)
    _samples: list = field(default_factory=list)
    _i: int = 0
    _wet_steps: int = 0
    running_id: str = ""
    log: list = field(default_factory=list)

    def __post_init__(self):
        self._samples = scenarios.generate(self.scenario)

    @property
    def base(self) -> str:
        return f"devices/{self.device_id}"

    def next_reading(self, epoch_s: float, step_min: float) -> dict:
        s = self._samples[self._i % len(self._samples)]
        self._i += 1
        self._wet_steps = self._wet_steps + 1 if s["leaf_wet"] else 0
        reading = {k: v for k, v in s.items() if v is not None}  # missing = absent, like Firebase
        reading["t"] = int(epoch_s)
        reading["leaf_wet_hours"] = round(self._wet_steps * step_min / 60, 2)
        reading["pump_on"] = self.pump.on
        return reading

    def send_reading(self, epoch_s: float, step_min: float = 1.0) -> dict:
        r = self.next_reading(epoch_s, step_min)
        c1, _ = self.session.put(f"{self.base}/latest", r)
        c2, _ = self.session.post(f"{self.base}/readings", r)
        self.log.append(f"reading {r} -> latest {c1}, history {c2}")
        return r

    def write_result(self, cid: str, result: str, mono_s: float) -> int:
        body = {
            "id": cid,
            "result": result,
            "run_s": int(self.pump.run_s) if result in ("started", "clamped", "done") else 0,
            "cooldown_s": int(self.pump.cooldown_remaining(mono_s)),
            "at": SERVER_TIMESTAMP,
        }
        code, _ = self.session.put(f"{self.base}/pump_result", body)
        self.log.append(f"pump_result {result} -> {code}")
        return code

    def poll_command(self, mono_s: float, epoch_s: float) -> str | None:
        if self.pump.tick(mono_s) and self.running_id:
            self.write_result(self.running_id, "done", mono_s)
        code, cmd = self.session.get(f"{self.base}/pump_cmd")
        if code != 200 or not isinstance(cmd, dict):
            return None
        result = self.pump.handle(cmd, mono_s, epoch_s)
        if result == "ignored:duplicate":
            return None
        if result in ("started", "clamped"):
            self.running_id = cmd["id"]
            self.log.append(f"PUMP ON for {self.pump.run_s:.0f} s (virtual)")
        self.write_result(str(cmd.get("id", ""))[:ID_MAX], result, mono_s)
        return result

    def seed_last_id(self) -> None:
        """Like the firmware: an old command waiting in Firebase must never run at start-up."""
        code, cmd = self.session.get(f"{self.base}/pump_cmd/id")
        if code == 200 and isinstance(cmd, str):
            self.pump.last_id = cmd


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Smart Agro virtual board")
    ap.add_argument("--target", choices=["emulator", "live"], default="emulator")
    ap.add_argument("--scenario", choices=scenarios.SCENARIOS, default="healthy")
    ap.add_argument("--interval", type=float, default=60, help="seconds between readings")
    ap.add_argument("--minutes", type=float, default=0, help="run time (0 = use --steps)")
    ap.add_argument("--steps", type=int, default=3)
    ap.add_argument("--env", default=str(Path(__file__).resolve().parents[2] / ".env"))
    a = ap.parse_args(argv)

    env = load_env(a.env)
    device_id = env.get("DEVICE_ID", "tulsi-01")
    try:
        if a.target == "live":
            target = Target.live(env)
            session = Session.sign_in(target, env["DEVICE_EMAIL"], env["DEVICE_PASSWORD"])
        else:
            target = Target.emulator()
            session = Session.sign_in(target, env.get("TWIN_EMULATOR_EMAIL", "device@twin.test"),
                                      env.get("TWIN_EMULATOR_PASSWORD", "device-pass-123"))
    except (FirebaseError, KeyError) as e:
        print(f"[twin] login failed: {e}")
        return 1
    print(f"[twin] signed in as device ({a.target}), scenario={a.scenario}")

    dev = VirtualDevice(session, device_id, a.scenario)
    dev.seed_last_id()
    end = time.monotonic() + a.minutes * 60 if a.minutes else None
    steps, next_reading = 0, 0.0
    while True:
        mono = time.monotonic()
        if mono >= next_reading:
            if end is None and steps >= a.steps:
                break
            r = dev.send_reading(time.time(), step_min=a.interval / 60)
            print(f"[twin] reading t={r['t']} temp={r.get('temp_c')} hum={r.get('humidity_pct')} "
                  f"soil={r.get('soil_pct')} pump_on={r['pump_on']} -> {dev.log[-1].rsplit('->', 1)[1].strip()}")
            steps += 1
            next_reading = mono + a.interval
        res = dev.poll_command(mono, time.time())
        if res:
            print(f"[twin] pump command -> {res}")
        if end is not None and mono >= end and not dev.pump.on:
            break
        time.sleep(min(5.0, a.interval))
    while dev.pump.on:  # never leave the virtual pump on
        time.sleep(1)
        dev.poll_command(time.monotonic(), time.time())
    print("[twin] stopped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
