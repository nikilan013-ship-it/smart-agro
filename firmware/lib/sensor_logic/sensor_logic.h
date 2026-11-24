// Pure sensor helpers (no Arduino headers) so they run in PC tests.
// A reading that fails a check becomes "invalid" and is sent as JSON null —
// never as a made-up number.
#pragma once
#include <stdint.h>

namespace sensors {

struct Value {
  bool ok;
  float v;
};

// DHT22 physical range: -40..80 C, 0..100 %RH. NaN or outside -> not ok.
Value checkTemp(float c);
Value checkHumidity(float rh);

// Capacitive soil sensor v2 on the NodeMCU A0 pin (0..1023).
// Higher raw = drier. dry_raw = reading in air, wet_raw = reading in water
// (calibrate on the real sensor in P9). Raw values near 0 or 1023 mean a
// loose wire / short, so they are faults, not 0 % or 100 %.
struct SoilCal {
  int dry_raw;
  int wet_raw;
};
// Measured on the owner's capacitive sensor (3.3 V, NodeMCU A0), 2026-11-24:
// dry air = 801-807 raw, dipped in water to the line = 313 raw.
constexpr SoilCal kDefaultSoilCal = {803, 313};
constexpr int kSoilRawMinValid = 20;
constexpr int kSoilRawMaxValid = 1000;
Value soilPercent(int raw, SoilCal cal = kDefaultSoilCal);

// Rain-sensor board used as a leaf-wetness sensor. Its digital pin goes LOW
// when the plate is wet (typical module). Pass the raw pin level.
inline bool leafIsWet(int digital_level) { return digital_level == 0; }

// Counts how long the leaf has been wet in the CURRENT wet spell.
// Resets to 0 when the leaf is dry. Rollover-safe (uses differences).
class WetnessTracker {
 public:
  WetnessTracker() : wet_(false), wet_ms_(0), last_ms_(0), started_(false) {}
  void update(bool wet, uint32_t now_ms);
  float hours() const { return wet_ms_ / 3600000.0f; }
  bool wet() const { return wet_; }

 private:
  bool wet_;
  uint32_t wet_ms_;
  uint32_t last_ms_;
  bool started_;
};

}  // namespace sensors
