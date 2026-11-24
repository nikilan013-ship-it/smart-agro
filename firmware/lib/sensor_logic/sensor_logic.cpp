#include "sensor_logic.h"

#include <math.h>

namespace sensors {

static Value inRange(float x, float lo, float hi) {
  if (isnan(x) || isinf(x) || x < lo || x > hi) return {false, 0.0f};
  return {true, x};
}

Value checkTemp(float c) { return inRange(c, -40.0f, 80.0f); }
Value checkHumidity(float rh) { return inRange(rh, 0.0f, 100.0f); }

Value soilPercent(int raw, SoilCal cal) {
  if (raw < kSoilRawMinValid || raw > kSoilRawMaxValid) return {false, 0.0f};
  if (cal.dry_raw <= cal.wet_raw) return {false, 0.0f};  // bad calibration
  float pct = (cal.dry_raw - raw) * 100.0f / (cal.dry_raw - cal.wet_raw);
  if (pct < 0.0f) pct = 0.0f;
  if (pct > 100.0f) pct = 100.0f;
  return {true, roundf(pct * 10.0f) / 10.0f};  // one decimal place
}

void WetnessTracker::update(bool wet, uint32_t now_ms) {
  if (started_ && wet_ && wet) {
    wet_ms_ += now_ms - last_ms_;  // still wet: add the time since last update
  }
  if (!wet) wet_ms_ = 0;  // dry: spell is over
  wet_ = wet;
  last_ms_ = now_ms;
  started_ = true;
}

}  // namespace sensors
