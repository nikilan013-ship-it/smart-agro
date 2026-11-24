"""Send ONE pump test command to the real board as the test owner, then print the board's answer.

  python tools/send_test_pump.py 5       (seconds, 1-20; the board still enforces its own limits)
"""
from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from smart_agro.rtdb_rest import SERVER_TIMESTAMP, Session, Target, load_env  # noqa: E402

env = load_env(Path(__file__).resolve().parents[2] / ".env")
secs = int(sys.argv[1]) if len(sys.argv) > 1 else 5
owner = Session.sign_in(Target.live(env), env["OWNER_TEST_EMAIL"], env["OWNER_TEST_PASSWORD"])
base = f"devices/{env['DEVICE_ID']}"
cid = f"test-{int(time.time())}"
code, _ = owner.put(f"{base}/pump_cmd", {"id": cid, "seconds": secs, "requested_at": SERVER_TIMESTAMP,
                                         "source": "test", "by": owner.uid})
print(f"[test] sent {secs} s command id={cid} -> HTTP {code}")
if code != 200:
    sys.exit(1)
seen = set()
end = time.time() + secs + 25
while time.time() < end:
    c, r = owner.get(f"{base}/pump_result")
    if c == 200 and r and r.get("id") == cid and r.get("result") not in seen:
        seen.add(r["result"])
        print(f"[test] board says: {r['result']} (run {r.get('run_s')} s, cooldown {r.get('cooldown_s')} s)")
        if r["result"] in ("done", "refused:cooldown", "refused:busy", "refused:invalid", "ignored:stale"):
            break
    time.sleep(2)
if not seen:
    print("[test] no answer from the board yet")
