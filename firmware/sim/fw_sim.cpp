// Smart Agro "fake board" simulator. Runs the REAL pump + sensor logic from
// lib/ on the PC with scripted scenarios (Wokwi cannot simulate the ESP8266).
// Build + run:  scripts/sim-firmware.ps1   (or see the command inside it)
//
// Prints one line per event: the JSON the firmware would send, and pump results.
#include <math.h>
#include <stdio.h>
#include <string.h>

#include "pump_logic.h"
#include "sensor_logic.h"

static const long long T0 = 1764000000;  // unix seconds at sim start

struct Ctx {
  pump::Controller pump;
  sensors::WetnessTracker wet;
  bool relay = false;
  int fails = 0;
};

static void check(Ctx& c, bool ok, const char* what) {
  printf("  CHECK %-46s %s\n", what, ok ? "OK" : "FAIL");
  if (!ok) c.fails++;
}

static void printReading(uint32_t ms, float t, float h, int soil_raw, bool wet, Ctx& c) {
  sensors::Value tv = sensors::checkTemp(t), hv = sensors::checkHumidity(h),
                 sv = sensors::soilPercent(soil_raw);
  c.wet.update(wet, ms);
  char tb[16], hb[16], sb[16];
  if (tv.ok) snprintf(tb, sizeof tb, "%.1f", tv.v); else strcpy(tb, "null");
  if (hv.ok) snprintf(hb, sizeof hb, "%.1f", hv.v); else strcpy(hb, "null");
  if (sv.ok) snprintf(sb, sizeof sb, "%.1f", sv.v); else strcpy(sb, "null");
  printf("  t=%6.1fs reading {\"t\":%lld,\"temp_c\":%s,\"humidity_pct\":%s,\"soil_pct\":%s,"
         "\"leaf_wet\":%d,\"leaf_wet_hours\":%.2f}\n",
         ms / 1000.0, T0 + ms / 1000, tb, hb, sb, wet ? 1 : 0, c.wet.hours());
}

static pump::Result send(Ctx& c, uint32_t ms, const char* id, int secs) {
  long long now_s = T0 + ms / 1000;
  pump::Command cmd{id, true, secs, now_s};
  pump::Result r = c.pump.handle(cmd, ms, now_s);
  c.relay = c.pump.isOn();
  printf("  t=%6.1fs cmd %-6s %3ds -> %-17s cooldown_left=%us\n", ms / 1000.0, id, secs,
         pump::resultText(r), c.pump.cooldownRemainingMs(ms) / 1000);
  return r;
}

// Advance time in 100 ms steps, like loop(); report when the relay switches OFF.
static void runUntil(Ctx& c, uint32_t& ms, uint32_t until) {
  for (; ms < until; ms += 100) {
    if (c.pump.tick(ms)) printf("  t=%6.1fs pump OFF (ran %us)\n", ms / 1000.0, c.pump.runMs() / 1000);
    c.relay = c.pump.isOn();
  }
}

static void healthy(Ctx& c) {
  uint32_t ms = 0;
  for (int i = 0; i < 3; i++, ms += 60000) printReading(ms, 29.5f + i * 0.2f, 68, 450, false, c);
  check(c, !c.relay, "no command -> pump stays OFF");
}

static void drought(Ctx& c) {
  uint32_t ms = 0;
  printReading(ms, 36.0f, 35, 600, false, c);  // dry soil
  check(c, send(c, ms, "j1", 60) == pump::Result::Clamped, "60 s request clamped");
  runUntil(c, ms, 25000);
  check(c, !c.relay, "OFF at 20 s");
  check(c, send(c, ms = 85000, "j2", 10) == pump::Result::RefusedCooldown, "1 min later refused (cooldown)");
  check(c, send(c, ms, "j2", 10) == pump::Result::IgnoredDuplicate, "same id again ignored");
  runUntil(c, ms, 20000 + 600000);
  check(c, send(c, ms, "j3", 10) == pump::Result::Started, "10 min after OFF allowed");
  runUntil(c, ms, ms + 10100);
  printReading(ms, 35.0f, 38, 470, false, c);
  check(c, !c.relay, "OFF after 10 s");
}

static void sensorFault(Ctx& c) {
  printReading(0, NAN, NAN, 0, false, c);      // DHT unplugged, soil wire loose
  printReading(60000, 30.0f, 70, 1023, false, c);
  check(c, !sensors::checkTemp(NAN).ok && !sensors::soilPercent(1023).ok, "bad values sent as null");
  check(c, send(c, 60000, "bad", -5) == pump::Result::RefusedInvalid, "negative seconds refused");
  check(c, !c.relay, "pump stays OFF");
}

static void wifiDrop(Ctx& c) {
  uint32_t ms = 0;
  send(c, ms, "w1", 20);
  runUntil(c, ms, 4000);
  c.pump.forceOff(ms);
  c.relay = c.pump.isOn();
  printf("  t=%6.1fs Wi-Fi lost -> pump OFF\n", ms / 1000.0);
  check(c, !c.relay, "Wi-Fi drop mid-run -> OFF");
}

static void fungal(Ctx& c) {
  uint32_t ms = 0;
  for (int i = 0; i <= 6; i++, ms += 1800000) printReading(ms, 24.0f, 95, 380, true, c);
  check(c, c.wet.hours() >= 2.9f, "leaf wet 3 h counted");
}

int main(int argc, char** argv) {
  struct { const char* name; void (*fn)(Ctx&); } scenarios[] = {
      {"healthy", healthy}, {"drought", drought}, {"fungal_risk", fungal},
      {"sensor_fault", sensorFault}, {"wifi_drop", wifiDrop}};
  int fails = 0;
  for (auto& s : scenarios) {
    if (argc > 1 && strcmp(argv[1], s.name) != 0) continue;
    printf("== scenario: %s ==\n", s.name);
    Ctx c;
    s.fn(c);
    fails += c.fails;
  }
  printf("== %s (%d failed checks) ==\n", fails ? "SIM FAILED" : "SIM OK", fails);
  return fails ? 1 : 0;
}
