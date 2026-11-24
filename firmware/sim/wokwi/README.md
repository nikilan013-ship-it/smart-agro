# Wokwi demo (optional)

Wokwi does **not** support the ESP8266, so this demo uses an ESP32 as a stand-in.
The pump/sensor logic is the same code; only the pins differ (`include/board_pins.h`).

| Part in Wokwi | Stands for | ESP32 pin |
|---|---|---|
| DHT22 | DHT22 | 15 |
| Potentiometer | soil moisture sensor | 34 |
| Slide switch (to GND = wet) | rain / leaf-wetness | 27 |
| Blue LED (lit = pump ON, active-LOW like the relay) | relay + pump | 26 |

Steps (needs ~1.5 GB download for the ESP32 toolchain, and a free Wokwi account):
1. `pio run -e esp32` (from `firmware/`).
2. Copy `firmware.bin` and `firmware.elf` from
   `%LOCALAPPDATA%\smart-agro\pio\build\esp32\` into this folder (they are gitignored).
3. VS Code + Wokwi extension → open `diagram.json` → start simulation.

In the ESP32 build, Wi-Fi uses Wokwi's free `Wokwi-GUEST` network automatically.
Part names/pins were written from Wokwi docs memory — if a part shows an error, fix it in
the Wokwi editor (this file is optional and not part of the tests).
