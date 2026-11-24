---
description: Run every Smart Agro test/check that exists and show the real output
---

Run all checks that exist in this repo right now. Skip (and say "not created yet") any
part whose folder or config is missing — never pretend it passed.

1. Python twin / engine: if `twin/` has tests →
   `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-twin.ps1`
   (venv lives in %LOCALAPPDATA%\smart-agro\twin-venv; also checks vectors are current).
1b. Dart engine: if `packages/agro_engine/` exists →
   `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-engine-dart.ps1`
   (dart analyze + dart test incl. Python↔Dart parity vectors).
1c. Firebase security rules: if `database.rules.json` exists →
   `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-rules.ps1`
   (local emulators, pretend project demo-smart-agro; needs portable Java 21 in
   %LOCALAPPDATA%\smart-agro\jre21). Count the dots / "passed"; exit code must be 0.
2. Firmware logic: if `firmware/platformio.ini` exists → `pio test -e native` (from `firmware/`).
   (g++ = WinLibs; if not on PATH, prepend
   `%LOCALAPPDATA%\Microsoft\WinGet\Packages\BrechtSanders.WinLibs.POSIX.UCRT_Microsoft.Winget.Source_8wekyb3d8bbwe\mingw64\bin`.)
2b. Firmware build: `pio run -e nodemcuv2` (from `firmware/`) with env
   `PLATFORMIO_BUILD_FLAGS=-DSMART_AGRO_EXAMPLE_SECRETS` (fake secrets, so the check never
   depends on the owner's secrets.h) → must say SUCCESS; report RAM/Flash %.
2c. Firmware simulator: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sim-firmware.ps1`
   → last line must be `SIM OK (0 failed checks)`.
3. Shared data: if `shared/*.json` exist → check every file (and `database.rules.json`,
   `firebase.json`) parses as JSON.
4. App: if `app/pubspec.yaml` exists → `flutter analyze` then `flutter test` (from `app/`).
   If `app/lib/firebase_options.dart` is missing, first run `python scripts/app_firebase_config.py`
   (gitignored, generated from the owner's Firebase project).
5. Secrets guard: `git status --porcelain` must not show `.env`, `secrets.h`,
   `google-services.json`, `app/lib/firebase_options.dart`; and grep tracked files for obvious keys (e.g. `AIza`, `AAAA`
   bot-token patterns). Report file names only, never print a secret.

Then print a short table: check | command | PASS / FAIL / SKIPPED, followed by the first
error of any failure, explained in simple English. Show the actual command output.
