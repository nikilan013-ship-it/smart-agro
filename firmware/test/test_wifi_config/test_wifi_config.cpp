// Wi-Fi setup helper tests. Run on the PC:  pio test -e native
#include <string.h>
#include <unity.h>

#include "wifi_config.h"

using namespace wificfg;

void setUp() {}
void tearDown() {}

void test_validate_rules() {
  TEST_ASSERT_EQUAL(Check::Ok, validate("Home", "12345678"));
  TEST_ASSERT_EQUAL(Check::Ok, validate("OpenCafe", ""));  // open network
  TEST_ASSERT_EQUAL(Check::SsidEmpty, validate("", "12345678"));
  TEST_ASSERT_EQUAL(Check::SsidEmpty, validate(nullptr, "12345678"));
  TEST_ASSERT_EQUAL(Check::SsidTooLong, validate("123456789012345678901234567890123", ""));
  TEST_ASSERT_EQUAL(Check::Ok, validate("12345678901234567890123456789012", ""));  // 32 ok
  TEST_ASSERT_EQUAL(Check::PassTooShort, validate("Home", "1234567"));
  char p64[65];
  memset(p64, 'a', 64);
  p64[64] = '\0';
  TEST_ASSERT_EQUAL(Check::PassTooLong, validate("Home", p64));
  p64[63] = '\0';
  TEST_ASSERT_EQUAL(Check::Ok, validate("Home", p64));  // 63 ok
}

void test_choose_saved_or_default() {
  Creds c = choose(true, "NewNet", "newpass12", "OldNet", "oldpass12");
  TEST_ASSERT_TRUE(c.fromSaved);
  TEST_ASSERT_EQUAL_STRING("NewNet", c.ssid);
  c = choose(false, "", "", "OldNet", "oldpass12");
  TEST_ASSERT_FALSE(c.fromSaved);
  TEST_ASSERT_EQUAL_STRING("OldNet", c.ssid);
  c = choose(true, "", "x", "OldNet", "oldpass12");  // corrupt saved data
  TEST_ASSERT_FALSE(c.fromSaved);
  TEST_ASSERT_EQUAL_STRING("OldNet", c.ssid);
}

void test_button_hold_3s_opens() {
  PortalTrigger t;
  TEST_ASSERT_FALSE(t.update(true, true, 0));
  TEST_ASSERT_FALSE(t.update(true, true, 2999));
  TEST_ASSERT_TRUE(t.update(true, true, 3000));
}

void test_short_press_does_not_open() {
  PortalTrigger t;
  t.update(true, true, 0);
  t.update(false, true, 1000);  // released after 1 s
  TEST_ASSERT_FALSE(t.update(true, true, 3500));  // new press starts again
  TEST_ASSERT_FALSE(t.update(true, true, 6000));
  TEST_ASSERT_TRUE(t.update(true, true, 6500));
}

void test_offline_2_min_opens() {
  PortalTrigger t;
  TEST_ASSERT_FALSE(t.update(false, false, 0));
  TEST_ASSERT_FALSE(t.update(false, false, kOfflineOpenMs - 1));
  TEST_ASSERT_TRUE(t.update(false, false, kOfflineOpenMs));
  // after opening, the 2 min wait starts again
  TEST_ASSERT_FALSE(t.update(false, false, kOfflineOpenMs + 1000));
}

void test_reconnect_resets_offline_timer() {
  PortalTrigger t;
  t.update(false, false, 0);
  t.update(false, true, 60000);  // Wi-Fi came back
  TEST_ASSERT_FALSE(t.update(false, false, 100000));
  TEST_ASSERT_FALSE(t.update(false, false, 100000 + kOfflineOpenMs - 1));
  TEST_ASSERT_TRUE(t.update(false, false, 100000 + kOfflineOpenMs));
}

void test_html_escape_blocks_tags() {
  char out[64];
  TEST_ASSERT_TRUE(htmlEscape("<script>\"x\"&'", out, sizeof out));
  TEST_ASSERT_EQUAL_STRING("&lt;script&gt;&quot;x&quot;&amp;&#39;", out);
  TEST_ASSERT_TRUE(htmlEscape("Home WiFi", out, sizeof out));
  TEST_ASSERT_EQUAL_STRING("Home WiFi", out);
}

void test_html_escape_never_overflows() {
  char out[6];
  TEST_ASSERT_FALSE(htmlEscape("<<<<", out, sizeof out));  // "&lt;" fits once
  TEST_ASSERT_EQUAL_STRING("&lt;", out);
  TEST_ASSERT_TRUE(strlen(out) < sizeof out);
}

int main(int, char**) {
  UNITY_BEGIN();
  RUN_TEST(test_validate_rules);
  RUN_TEST(test_choose_saved_or_default);
  RUN_TEST(test_button_hold_3s_opens);
  RUN_TEST(test_short_press_does_not_open);
  RUN_TEST(test_offline_2_min_opens);
  RUN_TEST(test_reconnect_resets_offline_timer);
  RUN_TEST(test_html_escape_blocks_tags);
  RUN_TEST(test_html_escape_never_overflows);
  return UNITY_END();
}
