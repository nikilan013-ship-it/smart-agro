#include "auto_water.h"

namespace autowater {

bool Planner::update(bool soil_ok, float soil_pct, bool raining, bool pump_ready, uint32_t now_ms) {
  // Rolling 24 h window for the daily cap (unsigned math: millis rollover safe).
  if (day_started_ && now_ms - day_start_ms_ >= kDayMs) {
    day_started_ = false;
    runs_ = 0;
  }
  // Uncertain or wet -> no watering, start counting again.
  if (!soil_ok || soil_pct != soil_pct /* NaN */ || soil_pct >= kDryBelowPct) {
    dry_ = 0;
    return false;
  }
  if (dry_ < kDryReadingsNeeded) dry_++;
  if (raining) return false;                  // rain is watering already
  if (dry_ < kDryReadingsNeeded) return false;
  if (!pump_ready) return false;              // keep the count; try on a later reading
  if (has_run_ && now_ms - last_run_ms_ < kMinAutoGapMs) return false;
  if (runs_ >= kMaxPerDay) return false;
  return true;
}

bool rainSoon(int prob_pct, int64_t at_ms, int64_t now_ms) {
  if (now_ms <= 0 || at_ms <= 0) return false;
  if (now_ms - at_ms > kRainHintMaxAgeMs || at_ms - now_ms > 5LL * 60 * 1000) return false;
  return prob_pct >= kRainSoonPct && prob_pct <= 100;
}

void Planner::ran(uint32_t now_ms) {
  has_run_ = true;
  last_run_ms_ = now_ms;
  if (!day_started_) {
    day_started_ = true;
    day_start_ms_ = now_ms;
  }
  runs_++;
  dry_ = 0;  // the soil must read dry again before the next run
}

}  // namespace autowater
