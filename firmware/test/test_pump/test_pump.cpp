// The 9 required pump-safety tests (agro-safety-rules section 6) + extras.
// Run on the PC:  pio test -e native
#include <unity.h>

#include "pump_logic.h"
#include "safety_config.h"

using pump::Command;
using pump::Controller;
using pump::Result;

static const int64_t T0 = 1764000000;  // some real unix time (seconds)

static Command cmd(const char* id, int32_t s, int64_t at = T0) {
  return Command{id, true, s, at};
}

void setUp() {}
void tearDown() {}

// 1. 5 s request -> runs 5 s then OFF.
void test_5s_request_runs_5s() {
  Controller p;
  TEST_ASSERT_EQUAL(Result::Started, p.handle(cmd("a", 5), 1000, T0));
  TEST_ASSERT_TRUE(p.isOn());
  p.tick(5999);
  TEST_ASSERT_TRUE(p.isOn());
  TEST_ASSERT_TRUE(p.tick(6000));
  TEST_ASSERT_FALSE(p.isOn());
}

// 2. 60 s request -> clamped, OFF at exactly 20 s.
void test_60s_clamped_to_20s() {
  Controller p;
  TEST_ASSERT_EQUAL(Result::Clamped, p.handle(cmd("a", 60), 0, T0));
  TEST_ASSERT_EQUAL_UINT32(20000, p.runMs());
  p.tick(19999);
  TEST_ASSERT_TRUE(p.isOn());
  p.tick(20000);
  TEST_ASSERT_FALSE(p.isOn());
}

// 3. Second request 1 min after OFF -> refused:cooldown.
void test_cooldown_refuses_after_1_min() {
  Controller p;
  p.handle(cmd("a", 5), 0, T0);
  p.tick(5000);  // OFF at 5 s
  Result r = p.handle(cmd("b", 5, T0 + 65), 65000, T0 + 65);
  TEST_ASSERT_EQUAL(Result::RefusedCooldown, r);
  TEST_ASSERT_FALSE(p.isOn());
  TEST_ASSERT_EQUAL_UINT32(540000, p.cooldownRemainingMs(65000));
  TEST_ASSERT_EQUAL_STRING("refused:cooldown", pump::resultText(r));
}

// 4. Request exactly 10 min after OFF -> allowed (and 1 ms earlier -> refused).
void test_allowed_at_10_min() {
  Controller p;
  p.handle(cmd("a", 5), 0, T0);
  p.tick(5000);
  const uint32_t ok_ms = 5000 + safety::kMinGapMs;
  TEST_ASSERT_EQUAL(Result::RefusedCooldown, p.handle(cmd("b", 5, T0 + 605), ok_ms - 1, T0 + 605));
  TEST_ASSERT_EQUAL(Result::Started, p.handle(cmd("c", 5, T0 + 605), ok_ms, T0 + 605));
  TEST_ASSERT_TRUE(p.isOn());
}

// 5. Duplicate command id -> ignored (pump does not start again).
void test_duplicate_id_ignored() {
  Controller p;
  p.handle(cmd("same", 5), 0, T0);
  p.tick(5000);
  uint32_t later = 5000 + safety::kMinGapMs + 1;
  TEST_ASSERT_EQUAL(Result::IgnoredDuplicate, p.handle(cmd("same", 5, T0 + 700), later, T0 + 700));
  TEST_ASSERT_FALSE(p.isOn());
}

// 5b. Id remembered across reboot (firmware re-seeds it from Firebase).
void test_remembered_id_after_reboot_ignored() {
  Controller p;
  p.rememberId("old");
  TEST_ASSERT_EQUAL(Result::IgnoredDuplicate, p.handle(cmd("old", 5), 0, T0));
  TEST_ASSERT_FALSE(p.isOn());
}

// 6. Stale command (older than 60 s) -> ignored. Also future + unknown clock.
void test_stale_command_ignored() {
  Controller p;
  TEST_ASSERT_EQUAL(Result::IgnoredStale, p.handle(cmd("old", 5, T0 - 61), 0, T0));
  TEST_ASSERT_EQUAL(Result::IgnoredStale, p.handle(cmd("future", 5, T0 + 30), 0, T0));
  TEST_ASSERT_EQUAL(Result::IgnoredStale, p.handle(cmd("noclock", 5), 0, 0));
  TEST_ASSERT_FALSE(p.isOn());
  // exactly 60 s old is still fresh
  TEST_ASSERT_EQUAL(Result::Started, p.handle(cmd("edge", 5, T0 - 60), 0, T0));
}

// 7. millis() rollover during a run -> still OFF at 20 s.
void test_millis_rollover_during_run() {
  Controller p;
  const uint32_t start = 0xFFFFFFFFu - 4999u;  // 5 s before rollover
  TEST_ASSERT_EQUAL(Result::Clamped, p.handle(cmd("a", 30), start, T0));
  p.tick(start + 19999u);  // wraps around to a small number
  TEST_ASSERT_TRUE(p.isOn());
  p.tick(start + 20000u);
  TEST_ASSERT_FALSE(p.isOn());
  // cooldown also works across the rollover
  TEST_ASSERT_EQUAL(Result::RefusedCooldown, p.handle(cmd("b", 5), start + 80000u, T0 + 1));
}

// 8. Negative / zero / non-number seconds -> refused:invalid, pump stays OFF.
void test_invalid_seconds_refused() {
  Controller p;
  TEST_ASSERT_EQUAL(Result::RefusedInvalid, p.handle(cmd("neg", -5), 0, T0));
  TEST_ASSERT_EQUAL(Result::RefusedInvalid, p.handle(cmd("zero", 0), 0, T0));
  Command text{"text", false, 0, T0};
  TEST_ASSERT_EQUAL(Result::RefusedInvalid, p.handle(text, 0, T0));
  TEST_ASSERT_EQUAL(Result::RefusedInvalid, p.handle(cmd(nullptr, 5), 0, T0));
  TEST_ASSERT_EQUAL(Result::RefusedInvalid, p.handle(cmd("", 5), 0, T0));
  TEST_ASSERT_FALSE(p.isOn());
}

// 9. Boot -> OFF; Wi-Fi drop mid-run -> OFF and cooldown starts.
void test_boot_and_wifi_drop_off() {
  Controller p;
  TEST_ASSERT_FALSE(p.isOn());  // fresh boot
  p.handle(cmd("a", 20), 0, T0);
  TEST_ASSERT_TRUE(p.isOn());
  p.forceOff(3000);  // Wi-Fi dropped
  TEST_ASSERT_FALSE(p.isOn());
  TEST_ASSERT_EQUAL(Result::RefusedCooldown, p.handle(cmd("b", 5), 4000, T0));
}

// Extra: a second command while running is refused, not queued.
void test_busy_refused_not_queued() {
  Controller p;
  p.handle(cmd("a", 10), 0, T0);
  TEST_ASSERT_EQUAL(Result::RefusedBusy, p.handle(cmd("b", 10), 2000, T0));
  p.tick(10000);
  TEST_ASSERT_FALSE(p.isOn());
  TEST_ASSERT_EQUAL_UINT32(10000, p.runMs());  // first run untouched
}

// Extra: huge request cannot overflow the millisecond math.
void test_huge_request_clamped() {
  Controller p;
  TEST_ASSERT_EQUAL(Result::Clamped, p.handle(cmd("a", 2147483647), 0, T0));
  TEST_ASSERT_EQUAL_UINT32(20000, p.runMs());
}

int main(int, char**) {
  UNITY_BEGIN();
  RUN_TEST(test_5s_request_runs_5s);
  RUN_TEST(test_60s_clamped_to_20s);
  RUN_TEST(test_cooldown_refuses_after_1_min);
  RUN_TEST(test_allowed_at_10_min);
  RUN_TEST(test_duplicate_id_ignored);
  RUN_TEST(test_remembered_id_after_reboot_ignored);
  RUN_TEST(test_stale_command_ignored);
  RUN_TEST(test_millis_rollover_during_run);
  RUN_TEST(test_invalid_seconds_refused);
  RUN_TEST(test_boot_and_wifi_drop_off);
  RUN_TEST(test_busy_refused_not_queued);
  RUN_TEST(test_huge_request_clamped);
  return UNITY_END();
}
