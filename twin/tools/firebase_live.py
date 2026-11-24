"""Live Firebase helpers (real project from .env). Never prints passwords or tokens.

  python tools/firebase_live.py setup OUT.json   ensure test owner user, write members JSON
  python tools/firebase_live.py check            smoke test against the deployed rules
"""
from __future__ import annotations

import json
import secrets
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from smart_agro.rtdb_rest import SERVER_TIMESTAMP, FirebaseError, Session, Target, load_env  # noqa: E402
from smart_agro.virtual_device import VirtualDevice  # noqa: E402

ENV_PATH = Path(__file__).resolve().parents[2] / ".env"
NEEDED = ["FIREBASE_PROJECT_ID", "FIREBASE_WEB_API_KEY", "FIREBASE_DB_URL",
          "DEVICE_EMAIL", "DEVICE_PASSWORD", "DEVICE_ID"]


def _env() -> dict:
    env = load_env(ENV_PATH)
    # Only placeholder *values* count as missing. (The device login really uses an
    # @example.test address — that is a valid Firebase email user.)
    missing = [k for k in NEEDED if not env.get(k) or env[k].startswith("your-")]
    if missing:
        raise SystemExit(f"[live] .env is missing real values for: {', '.join(missing)}")
    return env


def setup(out_file: str) -> int:
    env = _env()
    target = Target.live(env)
    if not env.get("OWNER_TEST_EMAIL"):
        email = "owner-test@smart-agro.test"
        password = secrets.token_urlsafe(18)
        Session.sign_up(target, email, password)
        with ENV_PATH.open("a", encoding="utf-8") as f:
            f.write("\n# Test owner user for PC tests (made by tools/firebase_live.py)\n"
                    f"OWNER_TEST_EMAIL={email}\nOWNER_TEST_PASSWORD={password}\n")
        env = load_env(ENV_PATH)
        print("[live] created test owner user (password saved in .env, not shown)")
    device = Session.sign_in(target, env["DEVICE_EMAIL"], env["DEVICE_PASSWORD"])
    owner = Session.sign_in(target, env["OWNER_TEST_EMAIL"], env["OWNER_TEST_PASSWORD"])
    Path(out_file).write_text(json.dumps({device.uid: "device", owner.uid: "owner"}), encoding="utf-8")
    print(f"[live] device uid {device.uid} -> device, test owner uid {owner.uid} -> owner")
    return 0


def check() -> int:
    env = _env()
    target = Target.live(env)
    dev_id = env["DEVICE_ID"]
    base = f"devices/{dev_id}"
    device = Session.sign_in(target, env["DEVICE_EMAIL"], env["DEVICE_PASSWORD"])
    owner = Session.sign_in(target, env["OWNER_TEST_EMAIL"], env["OWNER_TEST_PASSWORD"])
    anon = Session.anonymous(target)
    results = []

    def expect(name, ok):
        results.append(ok)
        print(f"  [{'PASS' if ok else 'FAIL'}] {name}")

    twin = VirtualDevice(device, dev_id, "healthy")
    twin.seed_last_id()
    r = twin.send_reading(time.time())
    expect("device writes latest + history", "latest 200, history 200" in twin.log[-1])
    code, latest = owner.get(f"{base}/latest")
    expect("owner reads latest, numbers match", code == 200 and latest.get("t") == r["t"]
           and latest.get("temp_c") == r.get("temp_c"))
    expect("anonymous read blocked", anon.get(f"{base}/latest")[0] in (401, 403))
    expect("owner cannot fake sensor data", owner.put(f"{base}/latest", r)[0] in (401, 403))
    bad = {"id": "bad", "seconds": 300, "requested_at": SERVER_TIMESTAMP, "source": "test", "by": owner.uid}
    expect("300 s command blocked by rules", owner.put(f"{base}/pump_cmd", bad)[0] in (401, 403))

    cmd = {"id": f"live-{int(time.time())}", "seconds": 5, "requested_at": SERVER_TIMESTAMP,
           "source": "test", "by": owner.uid}
    code, _ = owner.put(f"{base}/pump_cmd", cmd)
    if code in (401, 403):
        print("  (last command < 30 s ago — wait 30 s and run again)")
    expect("owner sends 5 s command", code == 200)
    res = twin.poll_command(time.monotonic(), time.time())
    expect(f"virtual board answered: {res}", res in ("started", "refused:cooldown"))
    code, pr = owner.get(f"{base}/pump_result")
    expect("owner sees pump_result for that id", code == 200 and pr and pr.get("id") == cmd["id"])
    while twin.pump.on:  # finish the virtual run (<= 5 s) and report 'done'
        time.sleep(1)
        twin.poll_command(time.monotonic(), time.time())
    print(f"[live] {sum(results)}/{len(results)} checks passed")
    return 0 if all(results) else 1


if __name__ == "__main__":
    try:
        if len(sys.argv) >= 3 and sys.argv[1] == "setup":
            sys.exit(setup(sys.argv[2]))
        if len(sys.argv) >= 2 and sys.argv[1] == "check":
            sys.exit(check())
    except FirebaseError as e:
        print(f"[live] {e}")
        sys.exit(1)
    print(__doc__)
    sys.exit(2)
