---
description: Run every Smart Agro test/check that exists and show the real output
---

Run all checks that exist in this repo right now. Skip (and say "not created yet") any
part whose folder or config is missing — never pretend it passed.

1. Python twin / engine: if `twin/` has tests → `python -m pytest -q` (inside the twin venv if present).
2. Firmware logic: if `firmware/platformio.ini` exists → `pio test -e native` (from `firmware/`).
3. Shared data: if `shared/*.json` exist → check every file parses as JSON.
4. App: if `app/pubspec.yaml` exists → `flutter analyze` then `flutter test` (from `app/`).
5. Secrets guard: `git status --porcelain` must not show `.env`, `secrets.h`,
   `google-services.json`; and grep tracked files for obvious keys (e.g. `AIza`, `AAAA`
   bot-token patterns). Report file names only, never print a secret.

Then print a short table: check | command | PASS / FAIL / SKIPPED, followed by the first
error of any failure, explained in simple English. Show the actual command output.
