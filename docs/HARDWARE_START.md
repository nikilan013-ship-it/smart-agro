# Hardware: your step-by-step job list (owner)

Do these in order. Each step ends with a **check**. If a check fails, stop and tell Claude
what you saw (copy the serial text). Wiring details are in `docs/HARDWARE.md`.

## 0. Parts on the table
- ESP8266 NodeMCU v2 + good **data** USB cable (some cables only charge)
- DHT22, one 10 kΩ resistor (skip if your DHT22 is on a small 3-pin board, it has one)
- Capacitive soil moisture sensor v2
- Rain sensor (plate + small board with blue knob)
- 1-channel relay module (5 V coil is OK on NodeMCU **VIN** when USB-powered)
- Small DC pump (3–6 V) + its **own** battery/adapter + tube + water container
- Breadboard + jumper wires, a tray to catch water

**Safety:** never 230 V mains. Board and relay sit **above and away** from water. Unplug
USB before changing wires.

## 1. Board only — upload the firmware
1. Plug the NodeMCU into the PC (nothing else connected).
2. Windows should find it as a COM port (Device Manager → Ports). If not, install the USB
   driver printed on the chip near the USB socket: **CP2102** (Silicon Labs) or **CH340** (WCH).
3. In PowerShell:
   ```powershell
   cd "C:\Users\USER\WPS Cloud Files\smart-agro\firmware"
   pio run -e nodemcuv2 -t upload
   pio device monitor
   ```
   (Close the monitor with Ctrl+C. If upload fails, hold the FLASH button while it starts.)
- **Check:** serial shows `[boot] Smart Agro firmware, pump OFF`, then `[wifi] using ... network`,
  then `[auth] signed in`. A few `[auth] sign-in failed, HTTP -2` lines first are normal: the
  board waits for the internet clock before it trusts Google's certificates.
  `-2` that never stops = no internet time (check Wi-Fi). Sensor values will be `null`
  (nothing wired yet) — that is correct, not a bug.

## 2. DHT22 (temperature + humidity)
- DHT22 `+`/VCC → **3V3**, `−`/GND → **G**, data → **D4**. 10 kΩ between data and 3V3.
- **Check:** `[sensors]` line shows `temp_c` ≈ room temperature and `humidity_pct` 30–90.
  Breathe on it → humidity goes up.

## 3. Soil sensor
- VCC → **3V3**, GND → **G**, AOUT → **A0**. Only push it in the soil up to the line on the board.
- **Check:** `soil_pct` changes between dry air and a glass of water.
  Write down both numbers for Claude (calibration in P9).

## 4. Rain sensor as leaf-wetness
- Small board VCC → **3V3**, GND → **G**, **DO** → **D5** (AO not used).
- Turn the blue knob until the board's LED is **off** when the plate is dry.
- **Check:** wet the plate with a finger → `leaf_wet` becomes 1. Dry it → 0.

## 5. Relay — still NO pump
- Relay VCC → **VIN** (5 V from USB), GND → **G**, IN → **D1**.
- **Check at boot:** relay must **not click on**. If it clicks on at boot, stop — tell Claude
  (the module may be active-HIGH; one setting changes it).
- Later (after Claude finishes the Firebase setup) a test command from the PC should make it
  click ON and then OFF by itself within 20 s.

## 6. Pump — empty container first
- Pump `+` → its own battery `+`; battery `−` → relay **COM**; relay **NO** → pump `−`.
  (The relay just breaks the pump's negative wire.)
- Test with the pump **in an empty container** (only a few seconds — pumps don't like
  running dry), then with water, tube pointing into the tray.
- **Check:** a 5 s command → pump runs about 5 s; a second command right after →
  `refused:cooldown` (10-minute safety gap).

## 7. Change Wi-Fi without re-uploading
See "Change Wi-Fi without re-uploading" in `docs/HARDWARE.md` (FLASH button 3 s → hotspot
`SmartAgro-Setup`). Do the checklist there when you have time.

## What to send Claude
- "hardware step N done" or the serial text if something looks wrong.
- The two soil numbers (dry air / water).
- Whether the relay clicked at boot.
