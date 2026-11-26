// Pin map. ESP8266 NodeMCU is the real board; ESP32 is only for the Wokwi demo.
#pragma once
#include <Arduino.h>

#ifdef SMART_AGRO_ESP32
constexpr uint8_t PIN_DHT = 15;
constexpr uint8_t PIN_SOIL = 34;   // ADC1 (12-bit, scaled to 0..1023 in code)
constexpr uint8_t PIN_RAIN = 27;
constexpr uint8_t PIN_RELAY = 26;
constexpr uint8_t PIN_SETUP_BTN = 0;  // BOOT button
constexpr uint8_t PIN_LED = 2;        // on-board LED
constexpr bool LED_ACTIVE_LOW = false;
#else
constexpr uint8_t PIN_DHT = D4;    // GPIO2, 10k pull-up to 3.3 V (also a boot pin: pull-up is OK)
constexpr uint8_t PIN_SOIL = A0;   // only analog pin on the NodeMCU
constexpr uint8_t PIN_RAIN = D5;   // GPIO14, rain board digital out (LOW = wet)
constexpr uint8_t PIN_RELAY = D1;  // GPIO5, safe at boot (no boot glitch)
// On-board FLASH button (GPIO0). Hold 3 s while running -> Wi-Fi setup hotspot.
// (Holding it while pressing RESET enters upload mode instead — don't do that.)
constexpr uint8_t PIN_SETUP_BTN = D3;
// On-board LED next to the USB port (GPIO16, ON when LOW). No wiring needed.
// (The other blue LED is on GPIO2 = D4, used by the DHT, so we leave it alone.)
constexpr uint8_t PIN_LED = D0;
constexpr bool LED_ACTIVE_LOW = true;
#endif

// Temperature/humidity sensor model: DHT11 (owner's prototype) or DHT22 (better: reads
// 0-100 % humidity; DHT11 stops near 90 %, so high-humidity fungal alerts may not fire).
#define SMART_AGRO_DHT_TYPE DHT11

// Most cheap relay modules switch ON when the input is LOW.
// If your relay clicks ON at boot, flip this to false.
constexpr bool RELAY_ACTIVE_LOW = true;

// Owner's relay: LOW-trigger module powered from 5 V (VV/VU pin). A 3.3 V "HIGH" is not
// enough to switch it OFF, so OFF = release the pin (input); the module pulls IN up to its
// own VCC. ON = drive LOW. Also safer: reset, boot or a loose IN wire all mean OFF.
constexpr bool RELAY_OFF_RELEASES_PIN = true;
