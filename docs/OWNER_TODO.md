# Owner to-do list (everything only YOU can do)

Tick each box. When a step is done, tell Claude "step N done" (or paste the error).

## A. Firebase (10 min, PC) — finishes P3
- [ ] **A1.** Open PowerShell and log in to Firebase (a browser opens, pick your Google account):
  ```powershell
  npx firebase-tools@15.37.0 login
  ```
  Answer "n" if it asks to send usage data.
- [ ] **A2.** Run the setup + live test (creates a test owner user, uploads the security rules,
  tests reading/writing with a virtual board):
  ```powershell
  cd "C:\Users\USER\WPS Cloud Files\smart-agro"
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/firebase-setup.ps1
  ```
  - **Check:** the last line says `[live] 9/9 checks passed`. Copy the output to Claude.
  - If it says "wait 30 s", wait and run it again (safety limit: 1 pump command per 30 s).

## B. Hardware (when you have the parts) — full steps in `docs/HARDWARE_START.md`
- [ ] **B1.** Upload firmware, see `[auth] signed in` in serial (do **A** first).
- [ ] **B2.** DHT22 on D4 works (temperature + humidity show).
- [ ] **B3.** Soil sensor on A0 works — write down the dry-air and in-water numbers.
- [ ] **B4.** Rain plate on D5 shows wet = 1, dry = 0.
- [ ] **B5.** Relay on D1 does **not** click at boot.
- [ ] **B6.** Pump test (empty container first): 5 s command → runs ~5 s.
- [ ] **B7.** Wi-Fi setup hotspot checklist (`docs/HARDWARE.md`).

## C. Other
- [ ] **C1.** A native Tamil speaker reviews all Tamil text (before the exhibition).
- [ ] **C2.** Decide about the `21st` MCP server that appeared in Claude's tools (not approved,
  Claude does not use it). Remove it if you didn't add it.
- [ ] **C3.** (Optional) Delete the 2 old Flutter zips in Downloads to free ~1.9 GB on C:.
