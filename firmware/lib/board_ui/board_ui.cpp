#include "board_ui.h"

namespace boardui {

State pick(bool setup, bool wifi, bool login, bool pumpOn, bool refusedRecently, bool sensorFault) {
  if (setup) return State::Setup;
  if (pumpOn) return State::PumpOn;  // pump state matters most once running
  if (!wifi) return State::NoWifi;
  if (!login) return State::NoLogin;
  if (refusedRecently) return State::Refused;
  if (sensorFault) return State::SensorFault;
  return State::Ok;
}

bool ledOn(State s, uint32_t ms) {
  switch (s) {
    case State::Setup: return (ms / 100) % 2 == 0;
    case State::NoWifi: return (ms / 250) % 2 == 0;
    case State::NoLogin: return (ms / 600) % 2 == 0;
    case State::PumpOn: return true;
    case State::Refused: {  // 3 flashes of 80 ms, then a gap, every 1 s
      const uint32_t p = ms % 1000;
      return p < 480 && (p % 160) < 80;
    }
    case State::SensorFault: {  // two 80 ms flashes every 2 s
      const uint32_t p = ms % 2000;
      return p < 80 || (p >= 240 && p < 320);
    }
    case State::Ok: return ms % 2000 < 80;
  }
  return false;
}

bool Tap::update(bool pressed, uint32_t ms) {
  if (pressed && !down_) {
    down_ = true;
    since_ = ms;
    return false;
  }
  if (!pressed && down_) {
    down_ = false;
    const uint32_t held = ms - since_;  // rollover-safe
    return held >= kTapMinMs && held <= kTapMaxMs;
  }
  return false;
}

}  // namespace boardui
