// Automatic watering decision (pure logic, no Arduino headers -> PC tests).
// The board waters by itself only when the soil is really dry, and the
// request still goes through pump::Controller (20 s max, 10 min gap).
// Extra limits stop flooding if the soil sensor is wrong or mis-calibrated.
#pragma once
#include <stdint.h>

namespace autowater {

constexpr float kDryBelowPct = 30.0f;                      // same "dry" level as the app/rules
constexpr int kDryReadingsNeeded = 3;                       // dry in 3 readings in a row
constexpr int32_t kRunS = 10;                               // one short drink
constexpr uint32_t kMinAutoGapMs = 30UL * 60UL * 1000UL;    // 30 min between automatic runs
constexpr int kMaxPerDay = 6;                               // at most 6 automatic runs per 24 h
constexpr uint32_t kDayMs = 24UL * 60UL * 60UL * 1000UL;

// Rain hint from the app's weather forecast (Firebase /rain_hint).
constexpr int kRainSoonPct = 70;                              // skip at 70 % or more
constexpr int64_t kRainHintMaxAgeMs = 3LL * 60 * 60 * 1000;   // trust a hint for 3 h
constexpr uint32_t kRainHintEveryMs = 10UL * 60UL * 1000UL;   // read it every 10 min

// True = rain is likely soon, treat it like rain (no automatic watering).
// at_ms / now_ms are real time in ms; a missing clock or an old hint -> false.
bool rainSoon(int prob_pct, int64_t at_ms, int64_t now_ms);

class Planner {
 public:
  // One new reading. soil_ok=false (missing / out of range) never waters.
  // pump_ready = pump off and no cooldown. Returns true: water NOW.
  bool update(bool soil_ok, float soil_pct, bool raining, bool pump_ready, uint32_t now_ms);

  // The automatic run really started.
  void ran(uint32_t now_ms);

  int dryCount() const { return dry_; }
  int runsToday() const { return runs_; }

 private:
  int dry_ = 0;
  bool has_run_ = false;
  uint32_t last_run_ms_ = 0;
  bool day_started_ = false;
  uint32_t day_start_ms_ = 0;
  int runs_ = 0;
};

}  // namespace autowater
