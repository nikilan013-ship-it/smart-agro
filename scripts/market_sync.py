"""Fetch today's Tamil Nadu mandi prices (Agmarknet, data.gov.in) and save them to
Firebase for the app:  devices/<DEVICE_ID>/market

The data.gov.in key stays here on the PC (.env DATA_GOV_IN_API_KEY); the app never
has it. Writes as the owner account (.env OWNER_TEST_EMAIL / OWNER_TEST_PASSWORD).
Run:  python scripts/market_sync.py          (prints no secrets)
"""
import os
import pathlib
import sys
import urllib.error

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "twin"))
from smart_agro import mandi  # noqa: E402
from smart_agro.rtdb_rest import SERVER_TIMESTAMP, Session, Target, load_env  # noqa: E402

env = load_env(ROOT / ".env")
# In GitHub Actions there is no .env: the same names come from encrypted repository secrets.
NAMES = ["DATA_GOV_IN_API_KEY", "FIREBASE_PROJECT_ID", "FIREBASE_WEB_API_KEY", "FIREBASE_DB_URL",
         "OWNER_TEST_EMAIL", "OWNER_TEST_PASSWORD", "DEVICE_ID"]
for n in NAMES:
    if not env.get(n) and os.environ.get(n):
        env[n] = os.environ[n]
key = env.get("DATA_GOV_IN_API_KEY", "")
if not key or key.startswith("your-"):
    sys.exit("DATA_GOV_IN_API_KEY missing in .env")
try:
    records = mandi.fetch(key)
except urllib.error.HTTPError as e:
    sys.exit(f"data.gov.in replied HTTP {e.code} - their server may be down, try again later")
except Exception as e:  # noqa: BLE001
    sys.exit(f"data.gov.in not reachable ({type(e).__name__}: {str(getattr(e, 'reason', e))[:120]}) - try again later")
rows = mandi.pick_rows(records)
print(f"fetched {len(records)} Tamil Nadu rows -> {len(rows)} for the app")
if not rows:
    sys.exit("no usable rows today; nothing written")
for r in rows:
    print(f"  {r['commodity']:<20} {r['market']:<18} Rs {r['modal']}/quintal  ({r['date']})")
s = Session.sign_in(Target.live(env), env["OWNER_TEST_EMAIL"], env["OWNER_TEST_PASSWORD"])
code, _ = s.put(f"devices/{env['DEVICE_ID']}/market",
                {"at": SERVER_TIMESTAMP, "source": mandi.SOURCE, "rows": rows})
print("saved to Firebase" if code == 200 else f"Firebase write failed: HTTP {code}")
