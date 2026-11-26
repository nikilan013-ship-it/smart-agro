// LED patterns + FLASH-button tap. Run on the PC:  pio test -e native
#include <unity.h>

#include "board_ui.h"

using namespace boardui;

void setUp() {}
void tearDown() {}

void test_priority_order() {
  TEST_ASSERT_EQUAL(State::Setup, pick(true, true, true, true, true, true));
  TEST_ASSERT_EQUAL(State::PumpOn, pick(false, true, true, true, true, true));
  TEST_ASSERT_EQUAL(State::NoWifi, pick(false, false, false, false, true, true));
  TEST_ASSERT_EQUAL(State::NoLogin, pick(false, true, false, false, true, true));
  TEST_ASSERT_EQUAL(State::Refused, pick(false, true, true, false, true, true));
  TEST_ASSERT_EQUAL(State::SensorFault, pick(false, true, true, false, false, true));
  TEST_ASSERT_EQUAL(State::Ok, pick(false, true, true, false, false, false));
}

void test_pump_on_is_steady() {
  for (uint32_t t = 0; t < 5000; t += 37) TEST_ASSERT_TRUE(ledOn(State::PumpOn, t));
}

void test_ok_is_a_short_heartbeat() {
  int on = 0;
  for (uint32_t t = 0; t < 2000; t++) on += ledOn(State::Ok, t);
  TEST_ASSERT_EQUAL(80, on);
}

void test_sensor_fault_flashes_twice() {
  int edges = 0;
  bool last = false;
  for (uint32_t t = 0; t < 2000; t++) {
    bool v = ledOn(State::SensorFault, t);
    if (v && !last) edges++;
    last = v;
  }
  TEST_ASSERT_EQUAL(2, edges);
}

void test_refused_flashes_three_times() {
  int edges = 0;
  bool last = false;
  for (uint32_t t = 0; t < 1000; t++) {
    bool v = ledOn(State::Refused, t);
    if (v && !last) edges++;
    last = v;
  }
  TEST_ASSERT_EQUAL(3, edges);
}

void test_short_press_is_a_tap() {
  Tap b;
  TEST_ASSERT_FALSE(b.update(true, 1000));
  TEST_ASSERT_FALSE(b.update(true, 1200));
  TEST_ASSERT_TRUE(b.update(false, 1300));
  TEST_ASSERT_FALSE(b.update(false, 1400));  // only once
}

void test_bounce_is_not_a_tap() {
  Tap b;
  b.update(true, 1000);
  TEST_ASSERT_FALSE(b.update(false, 1020));
}

void test_setup_hold_is_not_a_tap() {
  Tap b;
  b.update(true, 1000);
  TEST_ASSERT_FALSE(b.update(false, 4000));
}

void test_tap_across_millis_rollover() {
  Tap b;
  b.update(true, 0xFFFFFF00u);
  TEST_ASSERT_TRUE(b.update(false, 0x00000100u));  // held 512 ms
}

int main() {
  UNITY_BEGIN();
  RUN_TEST(test_priority_order);
  RUN_TEST(test_pump_on_is_steady);
  RUN_TEST(test_ok_is_a_short_heartbeat);
  RUN_TEST(test_sensor_fault_flashes_twice);
  RUN_TEST(test_refused_flashes_three_times);
  RUN_TEST(test_short_press_is_a_tap);
  RUN_TEST(test_bounce_is_not_a_tap);
  RUN_TEST(test_setup_hold_is_not_a_tap);
  RUN_TEST(test_tap_across_millis_rollover);
  return UNITY_END();
}
