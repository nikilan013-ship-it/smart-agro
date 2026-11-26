// On-board LED patterns + FLASH-button tap. Pure logic (no Arduino headers),
// tested on the PC:  pio test -e native
#pragma once
#include <stdint.h>

namespace boardui {

enum class State : uint8_t {
  Setup,        // Wi-Fi setup hotspot open      -> very fast blink
  NoWifi,       // connecting to Wi-Fi           -> fast blink
  NoLogin,      // Wi-Fi ok, signing in          -> slow blink
  PumpOn,       // watering                      -> steady ON
  Refused,      // button tap refused (cooldown) -> 3 quick flashes, repeating
  SensorFault,  // a sensor reading is broken    -> double flash every 2 s
  Ok,           // all good                      -> one short flash every 2 s
};

// Picks the state to show (highest priority first).
State pick(bool setup, bool wifi, bool login, bool pumpOn, bool refusedRecently, bool sensorFault);

// Is the LED on at time ms for this state?
bool ledOn(State s, uint32_t ms);

// Short press of the FLASH button = "water now". A press counts when it is
// released after 50..1500 ms (debounce; a 3 s hold is the Wi-Fi setup, never a tap).
class Tap {
 public:
  // Call every loop. Returns true once, on release of a valid short press.
  bool update(bool pressed, uint32_t ms);

 private:
  bool down_ = false;
  uint32_t since_ = 0;
};

constexpr uint32_t kTapMinMs = 50;
constexpr uint32_t kTapMaxMs = 1500;
constexpr uint32_t kTapWaterS = 5;            // button watering: 5 s
constexpr uint32_t kRefusedShowMs = 3000;     // show "refused" for 3 s

}  // namespace boardui
