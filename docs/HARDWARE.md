# Smart Agro — hardware & firmware (P2)

Real board: **ESP8266 NodeMCU v2**. Firmware: `firmware/` (PlatformIO).

**Owner's step-by-step build list: `docs/HARDWARE_START.md`.**

## Wiring

| Part | NodeMCU pin | Notes |
|---|---|---|
| DHT22 data | **D4** (GPIO2) | 10 kΩ pull-up from data to 3.3 V. VCC 3.3 V, GND. |
| Capacitive soil sensor v2 (AOUT) | **A0** | The only analog pin. VCC 3.3 V, GND. |
| Rain sensor board (DO) | **D5** (GPIO14) | Used as a leaf-wetness sensor. LOW = wet. Set its blue pot so a dry plate reads HIGH. |
| Relay module (IN) | **D1** (GPIO5) | Relay **VCC → VV/VU** (USB 5 V; on CH340 boards VIN gives nothing). Active-LOW module; OFF = pin released (`RELAY_OFF_RELEASES_PIN` in `include/board_pins.h`) because 3.3 V HIGH can't switch a 5 V module off. |
| Pump | relay COM/NO | On its **own low-voltage DC supply**. Never 230 V mains. |

Safety (see `.claude/skills/agro-safety-rules`):
- Relay is forced OFF before the pin becomes an output at boot.
- Keep the board and relay **above and away from water**. Test with the water container empty first.
- ESP and pump supplies are separate; join grounds only if the relay module needs it.

## Pump limits (cannot be changed remotely)

`firmware/lib/pump_logic/safety_config.h`: max run **20 s**, gap **10 min** after OFF,
commands older than **60 s** ignored. Two layers enforce the 20 s:
1. `pump_logic` state machine (tested on the PC, 12 tests).
2. A 100 ms timer "backstop" in `main.cpp` that switches the relay OFF even if a slow
   network call is blocking the main loop.
Wi-Fi lost → pump OFF at once. A reboot never repeats a command (last id is read back
from Firebase before any command is accepted).

## Change Wi-Fi without re-uploading (setup hotspot)

First boot uses `WIFI_SSID` / `WIFI_PASSWORD` from `secrets.h`. To change network later:

1. Start setup mode: **hold the FLASH button 3 s** while the board runs, or just wait —
   it starts by itself if no Wi-Fi works for **2 minutes**.
2. On your phone, join Wi-Fi **`SmartAgro-Setup`** (password = `SETUP_AP_PASSWORD` in `secrets.h`).
3. Open **http://192.168.4.1** (many phones open it by themselves).
4. Pick or type the new network + password → **Try & Save**.
   - Works → saved in the board's flash memory, board restarts on the new network.
   - Fails → "old network kept", nothing changes.
5. **Forget saved Wi-Fi** → back to the `secrets.h` network.

Notes: only 2.4 GHz Wi-Fi. **Pump is OFF** and pump commands are ignored while setup mode is
open. Setup mode closes after 5 min with no activity. Saved Wi-Fi is NOT written to
`secrets.h`; it lives in the board (LittleFS file `/wifi.json`).
Don't hold FLASH while pressing RESET (that is upload mode).

### Real-board test checklist (P9 — no simulator supports the ESP8266)
- [ ] Hold FLASH 3 s → serial shows `[setup] hotspot SmartAgro-Setup open`.
- [ ] Phone joins with the password; a wrong password is rejected.
- [ ] Page shows current network name, never a password.
- [ ] Wrong password for the new Wi-Fi → "Could not connect… old network kept"; after 5 min idle
      it reconnects to the old network.
- [ ] Correct new Wi-Fi → "Connected and saved", restart, serial shows `using saved network`.
- [ ] Power off/on → still uses the saved network.
- [ ] Forget → restart, serial shows `using secrets.h network`.
- [ ] Router off for 2 min → hotspot opens by itself.
- [ ] Send a pump command while the hotspot is open → pump stays OFF.

## Firebase paths used by the device

Full layout + who-can-write table: `shared/FIREBASE_LAYOUT.md` (rules: `database.rules.json`).

| Path | Who writes | Content |
|---|---|---|
| `/devices/{DEVICE_ID}/latest` | device (PUT, set to every 2 s; measured every 6–10 s on the real board because each HTTPS request takes 1–3 s) | `{t, temp_c, humidity_pct, soil_pct, leaf_wet, leaf_wet_hours, pump_on}` — bad readings are `null` |
| `/devices/{DEVICE_ID}/readings` | device (POST, every 60 s) | same, history for graphs + disease engine (only when the clock is set) |
| `/devices/{DEVICE_ID}/pump_cmd` | app / Jarvis | `{id, seconds, requested_at, source}` — `requested_at` = Firebase server time in **ms** (`{".sv":"timestamp"}`) |
| `/devices/{DEVICE_ID}/pump_result` | device | `{id, result, run_s, cooldown_s, at}` |

`result` values: `started`, `clamped`, `done`, `refused:cooldown`, `refused:busy`,
`refused:invalid`, `ignored:stale`. (Duplicates are silently ignored.)

The device polls the command every 5 s (~17 000 small requests/day; fine for the Spark plan,
re-check usage in P3).

## Commands

```powershell
cd firmware
pio test -e native          # PC safety + sensor tests (needs g++ from WinLibs)
pio run -e nodemcuv2        # build for the real board
pio run -e nodemcuv2 -t upload   # flash (board on USB) — P9
pio device monitor          # serial log, 115200 baud
```

PC "fake board" simulator (Wokwi cannot simulate the ESP8266):
`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sim-firmware.ps1`
Optional ESP32 Wokwi demo: `firmware/sim/wokwi/README.md`.

## Known gaps (to do later)
- ~~TLS check~~ DONE in P3: HTTPS now trusts only Google's GTS Root R1/R4
  (`include/google_roots.h`, valid to 2036). The board waits for the internet clock before any
  HTTPS call (`-2` = clock not set yet).
- ~~Soil calibration~~ DONE: dry 803 / wet 313 raw (`kDefaultSoilCal`). Re-measure if you change the sensor: serial log shows `[soil] raw N`.
- Building with no `secrets.h` uses fake values (compile warning) — it builds but won't connect.
