// Automatic watering rules. Run on the PC:  pio test -e native
#include <unity.h>

#include "auto_water.h"

using autowater::Planner;

void setUp() {}
void tearDown() {}

static const uint32_t MIN = 60UL * 1000UL;

// Feed n dry readings 8 s apart starting at t; returns the last decision.
static bool dry(Planner& p, int n, uint32_t& t, bool rain = false, bool ready = true) {
  bool w = false;
  for (int i = 0; i < n; i++, t += 8000) w = p.update(true, 20.0f, rain, ready, t);
  return w;
}

void test_three_dry_readings_water_two_do_not() {
  Planner p;
  uint32_t t = 1000;
  TEST_ASSERT_FALSE(dry(p, 2, t));
  TEST_ASSERT_TRUE(dry(p, 1, t));
}

void test_a_wet_reading_resets_the_count() {
  Planner p;
  uint32_t t = 1000;
  dry(p, 2, t);
  TEST_ASSERT_FALSE(p.update(true, 55.0f, false, true, t));
  TEST_ASSERT_FALSE(dry(p, 2, t));
  TEST_ASSERT_TRUE(dry(p, 1, t));
}

void test_exactly_30_percent_is_not_dry() {
  Planner p;
  for (uint32_t t = 0; t < 10; t++) TEST_ASSERT_FALSE(p.update(true, 30.0f, false, true, t * 8000));
}

void test_raining_never_waters() {
  Planner p;
  uint32_t t = 1000;
  TEST_ASSERT_FALSE(dry(p, 10, t, /*rain=*/true));
}

void test_broken_or_nan_soil_never_waters() {
  Planner p;
  uint32_t t = 1000;
  for (int i = 0; i < 10; i++, t += 8000) TEST_ASSERT_FALSE(p.update(false, 0.0f, false, true, t));
  float nan = 0.0f / 0.0f;
  for (int i = 0; i < 10; i++, t += 8000) TEST_ASSERT_FALSE(p.update(true, nan, false, true, t));
}

void test_pump_busy_or_cooling_waits_then_waters() {
  Planner p;
  uint32_t t = 1000;
  TEST_ASSERT_FALSE(dry(p, 5, t, false, /*ready=*/false));
  TEST_ASSERT_TRUE(dry(p, 1, t));
}

void test_30_minute_gap_between_automatic_runs() {
  Planner p;
  uint32_t t = 1000;
  TEST_ASSERT_TRUE(dry(p, 3, t));
  p.ran(t);
  uint32_t start = t;
  t += 8000;
  while (t - start < 30 * MIN - 8000) TEST_ASSERT_FALSE(dry(p, 1, t));
  t = start + 30 * MIN;
  TEST_ASSERT_TRUE(dry(p, 1, t));
}

void test_at_most_6_runs_per_day_then_new_day() {
  Planner p;
  uint32_t t = 1000, first = 0;
  for (int i = 0; i < 6; i++) {
    TEST_ASSERT_TRUE(dry(p, 3, t));
    if (i == 0) first = t;
    p.ran(t);
    t += 31 * MIN;
  }
  TEST_ASSERT_EQUAL(6, p.runsToday());
  TEST_ASSERT_FALSE(dry(p, 3, t));  // 7th run in the same day refused
  t = first + 24UL * 60UL * MIN - 16000;  // 3 readings later = 24 h after the first run
  TEST_ASSERT_TRUE(dry(p, 3, t));
}

void test_millis_rollover_keeps_the_gap() {
  Planner p;
  uint32_t t = 0xFFFFFFFFUL - 5 * MIN;  // 5 min before rollover
  TEST_ASSERT_TRUE(dry(p, 3, t));
  p.ran(t);
  uint32_t start = t;
  t = start + 10 * MIN;  // wraps past 0
  TEST_ASSERT_FALSE(dry(p, 3, t));
  t = start + 31 * MIN;
  TEST_ASSERT_TRUE(dry(p, 3, t));
}

int main(int, char**) {
  UNITY_BEGIN();
  RUN_TEST(test_three_dry_readings_water_two_do_not);
  RUN_TEST(test_a_wet_reading_resets_the_count);
  RUN_TEST(test_exactly_30_percent_is_not_dry);
  RUN_TEST(test_raining_never_waters);
  RUN_TEST(test_broken_or_nan_soil_never_waters);
  RUN_TEST(test_pump_busy_or_cooling_waits_then_waters);
  RUN_TEST(test_30_minute_gap_between_automatic_runs);
  RUN_TEST(test_at_most_6_runs_per_day_then_new_day);
  RUN_TEST(test_millis_rollover_keeps_the_gap);
  return UNITY_END();
}
