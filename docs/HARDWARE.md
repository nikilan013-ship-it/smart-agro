# Smart Agro — hardware & firmware (P2)

Real board: **ESP8266 NodeMCU v2**. Firmware: `firmware/` (PlatformIO).

## Wiring

| Part | NodeMCU pin | Notes |
|---|---|---|
| DHT22 data | **D4** (GPIO2) | 10 kΩ pull-up from data to 3.3 V. VCC 3.3 V, GND. |
| Capacitive soil sensor v2 (AOUT) | **A0** | The only analog pin. VCC 3.3 V, GND. |
| Rain sensor board (DO) | **D5** (GPIO14) | Used as a leaf-wetness sensor. LOW = wet. Set its blue pot so a dry plate reads HIGH. |
| Relay module (IN) | **D1** (GPIO5) | Most modules are **active-LOW** (`RELAY_ACTIVE_LOW` in `include/board_pins.h`). |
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

## Firebase paths used by the device (final layout + security rules in P3)

| Path | Who writes | Content |
|---|---|---|
| `/devices/{DEVICE_ID}/latest` | device (PUT, every 60 s) | `{t, temp_c, humidity_pct, soil_pct, leaf_wet, leaf_wet_hours, pump_on}` — bad readings are `null` |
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
- **TLS check**: firmware uses `setInsecure()` for HTTPS today. Add Google root-CA checking
  in P3 when live Firebase tests are possible.
- **Soil calibration**: `kDefaultSoilCal = {620, 310}` is a placeholder. Measure dry-in-air
  and in-water readings on the real sensor (P9).
- Building with no `secrets.h` uses fake values (compile warning) — it builds but won't connect.
