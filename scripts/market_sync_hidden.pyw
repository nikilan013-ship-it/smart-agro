# Runs market_sync.py with no window (for Windows Task Scheduler) and appends
# its output to %LOCALAPPDATA%\smart-agro\market_sync.log. Exit code 1 on failure
# so the task retries. Prints no secrets (market_sync.py never prints them).
import datetime
import os
import pathlib
import runpy
import sys

log_dir = pathlib.Path(os.environ.get("LOCALAPPDATA", ".")) / "smart-agro"
log_dir.mkdir(parents=True, exist_ok=True)
f = open(log_dir / "market_sync.log", "a", encoding="utf-8")
sys.stdout = sys.stderr = f
print(f"\n== {datetime.datetime.now():%Y-%m-%d %H:%M}")
code = 0
try:
    runpy.run_path(str(pathlib.Path(__file__).with_name("market_sync.py")), run_name="__main__")
except SystemExit as e:
    if e.code not in (None, 0):
        print(e.code)
        code = 1
except Exception as e:  # noqa: BLE001
    print(f"error: {type(e).__name__}")
    code = 1
f.flush()
sys.exit(code)
