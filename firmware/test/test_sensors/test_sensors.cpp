// Sensor helper tests. Run on the PC:  pio test -e native
#include <math.h>
#include <unity.h>

#include "sensor_logic.h"

using namespace sensors;

void setUp() {}
void tearDown() {}

void test_nan_temp_and_humidity_invalid() {
  TEST_ASSERT_FALSE(checkTemp(NAN).ok);
  TEST_ASSERT_FALSE(checkHumidity(NAN).ok);
  TEST_ASSERT_FALSE(checkTemp(INFINITY).ok);
}

void test_out_of_range_invalid() {
  TEST_ASSERT_FALSE(checkTemp(-41.0f).ok);
  TEST_ASSERT_FALSE(checkTemp(81.0f).ok);
  TEST_ASSERT_FALSE(checkHumidity(-0.1f).ok);
  TEST_ASSERT_FALSE(checkHumidity(100.1f).ok);
}

void test_normal_values_pass_through() {
  Value t = checkTemp(31.4f);
  TEST_ASSERT_TRUE(t.ok);
  TEST_ASSERT_EQUAL_FLOAT(31.4f, t.v);
  TEST_ASSERT_TRUE(checkHumidity(100.0f).ok);
}

void test_soil_percent_scale() {
  SoilCal cal{620, 310};
  TEST_ASSERT_EQUAL_FLOAT(0.0f, soilPercent(620, cal).v);
  TEST_ASSERT_EQUAL_FLOAT(100.0f, soilPercent(310, cal).v);
  TEST_ASSERT_EQUAL_FLOAT(50.0f, soilPercent(465, cal).v);
  // beyond calibration points is clamped, still valid
  TEST_ASSERT_EQUAL_FLOAT(0.0f, soilPercent(700, cal).v);
  TEST_ASSERT_EQUAL_FLOAT(100.0f, soilPercent(250, cal).v);
}

void test_soil_wire_fault_invalid() {
  TEST_ASSERT_FALSE(soilPercent(0).ok);     // shorted / unplugged
  TEST_ASSERT_FALSE(soilPercent(1023).ok);  // floating pin
  TEST_ASSERT_FALSE(soilPercent(400, SoilCal{300, 600}).ok);  // bad calibration
}

void test_leaf_wet_level() {
  TEST_ASSERT_TRUE(leafIsWet(0));
  TEST_ASSERT_FALSE(leafIsWet(1));
}

void test_wetness_hours_accumulate_and_reset() {
  WetnessTracker w;
  w.update(true, 0);
  w.update(true, 1800000);  // 30 min
  w.update(true, 3600000);  // 60 min
  TEST_ASSERT_FLOAT_WITHIN(0.001f, 1.0f, w.hours());
  w.update(false, 3700000);
  TEST_ASSERT_EQUAL_FLOAT(0.0f, w.hours());
  w.update(true, 3800000);  // new spell starts at 0
  TEST_ASSERT_EQUAL_FLOAT(0.0f, w.hours());
}

void test_wetness_rollover_safe() {
  WetnessTracker w;
  uint32_t start = 0xFFFFFFFFu - 999u;
  w.update(true, start);
  w.update(true, start + 3600000u);  // wraps
  TEST_ASSERT_FLOAT_WITHIN(0.001f, 1.0f, w.hours());
}

int main(int, char**) {
  UNITY_BEGIN();
  RUN_TEST(test_nan_temp_and_humidity_invalid);
  RUN_TEST(test_out_of_range_invalid);
  RUN_TEST(test_normal_values_pass_through);
  RUN_TEST(test_soil_percent_scale);
  RUN_TEST(test_soil_wire_fault_invalid);
  RUN_TEST(test_leaf_wet_level);
  RUN_TEST(test_wetness_hours_accumulate_and_reset);
  RUN_TEST(test_wetness_rollover_safe);
  return UNITY_END();
}
