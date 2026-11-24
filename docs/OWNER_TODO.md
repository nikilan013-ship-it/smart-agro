# Owner to-do list (everything only YOU can do)

Tick each box. When a step is done, tell Claude "step N done" (or paste the error).

## A. Firebase (10 min, PC) — finishes P3
- [x] **A1.** Open PowerShell and log in to Firebase (a browser opens, pick your Google account):
  ```powershell
  npx firebase-tools@15.37.0 login
  ```
  Answer "n" if it asks to send usage data.
- [x] **A2.** Run the setup + live test (creates a test owner user, uploads the security rules,
  tests reading/writing with a virtual board):
  ```powershell
  cd "C:\Users\USER\WPS Cloud Files\smart-agro"
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/firebase-setup.ps1
  ```
  - **Check:** the last line says `[live] 8/8 checks passed`. Copy the output to Claude.
  - If it says "wait 30 s", wait and run it again (safety limit: 1 pump command per 30 s).

## B. Hardware — Claude guides you one step at a time (details: `docs/HARDWARE_START.md`)
- [x] **B1.** Upload firmware, see `[auth] signed in` in serial (do **A** first).
- [x] **B2.** DHT11 on D4 works (31.6 °C, 67 %). Swap to DHT22 before the exhibition = change one line in `firmware/include/board_pins.h`.
- [x] **B3.** Soil sensor on A0 calibrated: dry air 803, in water 313 (water now = 100 %).
- [x] **B4.** Rain plate on D5: wet → leaf_wet 1 (wet hours counting), dry → 0. Tested on real board.
- [x] **B5.** Relay on D1: no click at boot; 5 s test → ON then OFF after 5.3 s; 2nd command → refused:cooldown (553 s left). Tested on real board. Pump test: `twin/tools/send_test_pump.py 5`.
- [x] **B6.** Pump (18650 battery via relay COM/NO): 5 s command with water → ran 5 s, stopped by itself (result done).
- [x] **B7.** Wi-Fi setup hotspot checklist (`docs/HARDWARE.md`).

## C. Other
- [ ] **C1.** You (native Tamil speaker) review all Tamil text (before the exhibition).
- [x] **C2.** Decide about the `21st` MCP server that appeared in Claude's tools (not approved,
  Claude does not use it). Decided: kept (it is for all projects), not used here.
- [x] **C3.** (Optional) Delete the 2 old Flutter zips in Downloads to free ~1.9 GB on C:.
