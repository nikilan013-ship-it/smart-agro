// Smart Agro firmware — ESP8266 NodeMCU (ESP32 only for the Wokwi demo).
//
// Every loop:   pump.tick() -> relay pin mirrors pump.isOn()
// Every 2 s:    leaf-wetness sensor -> wet-spell hours
// Every 5 s:    GET pump command from Firebase -> pump.handle() -> PUT result
// Every 2 s:    DHT + soil -> PUT latest (live values for the app)
// Every 60 s:   the same reading is also POSTed to readings history
//               (graphs + disease engine; keeps the free Spark storage small)
//
// SAFETY: the pump limits live in lib/pump_logic (20 s max, 10 min gap).
// Nothing from the network can change them. Wi-Fi loss / errors -> pump OFF.

#include <Arduino.h>
#include <ArduinoJson.h>
#include <DHT.h>
#include <Ticker.h>
#include <time.h>

#ifdef SMART_AGRO_ESP32
#include <HTTPClient.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#else
#include <ESP8266HTTPClient.h>
#include <ESP8266WiFi.h>
#include <WiFiClientSecureBearSSL.h>
#endif

#include "auto_water.h"
#include "board_pins.h"
#include "board_ui.h"
#include "google_roots.h"
#include "pump_logic.h"
#include "safety_config.h"
#include "sensor_logic.h"

#include "setup_portal.h"
#include "wifi_config.h"

// SMART_AGRO_EXAMPLE_SECRETS: build check with fake values (used by Claude/CI).
#if __has_include("secrets.h") && !defined(SMART_AGRO_EXAMPLE_SECRETS)
#include "secrets.h"
#else
// Lets the code build before the owner fills in real values. It will not connect.
#warning "Building with FAKE values from secrets.h.example"
#include "secrets.h.example"
#endif

#ifndef SETUP_AP_PASSWORD
#error "Add this line to firmware/include/secrets.h:  #define SETUP_AP_PASSWORD \"choose-8+-letters\""
#endif
static_assert(sizeof(SETUP_AP_PASSWORD) - 1 >= 8 && sizeof(SETUP_AP_PASSWORD) - 1 <= 63,
              "SETUP_AP_PASSWORD must be 8 to 63 characters");

#ifdef SMART_AGRO_ESP32
// The ESP32 build is only for the Wokwi simulator, which has its own open Wi-Fi.
#undef WIFI_SSID
#undef WIFI_PASSWORD
#define WIFI_SSID "Wokwi-GUEST"
#define WIFI_PASSWORD ""
#endif

// ---------- timing ----------
constexpr uint32_t kWetEveryMs = 2000;
constexpr uint32_t kCmdEveryMs = 5000;
// Live 2 s = the DHT's own minimum read interval (Adafruit DHT caches < 2 s).
// Sending never affects pump safety: the 100 ms Ticker guard switches the
// pump OFF even while an HTTPS request is in progress.
constexpr uint32_t kLiveEveryMs = 2000;
constexpr uint32_t kHistoryEveryMs = 60000;
constexpr uint32_t kTokenRefreshMs = 50UL * 60UL * 1000UL;  // ID token lasts 60 min
constexpr uint32_t kWifiRetryMs = 10000;

// ---------- state ----------
DHT dht(PIN_DHT, SMART_AGRO_DHT_TYPE);  // set in include/board_pins.h
pump::Controller pumpCtl;
autowater::Planner autoPlan;  // automatic watering (soil really dry only)
bool rainHintSoon = false;    // app forecast says rain is likely soon
uint32_t lastRainHintMs = 0;
sensors::WetnessTracker wetness;
boardui::Tap flashTap;              // short press of FLASH = water 5 s
bool sensorFault = false;           // last sensor read had a broken value
uint32_t lastRefusedMs = 0;         // button watering refused (cooldown)
bool refusedShown = false;

String idToken;
String refreshToken;
uint32_t tokenAtMs = 0;
bool loggedIn = false;
bool seededLastId = false;

uint32_t lastWetMs = 0, lastCmdMs = 0, lastLiveMs = 0, lastWifiTryMs = 0;
uint32_t lastHistoryMs = 0;
bool historySent = false;  // first reading after boot always goes to history
uint32_t runStartedMs = 0;
String runningId;

portal::Saved savedNet;           // network saved from the setup page (board flash)
wificfg::Creds wifiCreds;         // network in use (saved one, else secrets.h)
wificfg::PortalTrigger setupTrigger;

// ---------- relay ----------
void writeRelay(bool on) {
  if (RELAY_ACTIVE_LOW && RELAY_OFF_RELEASES_PIN) {
    if (on) {
      digitalWrite(PIN_RELAY, LOW);  // set the level first, then drive it
      pinMode(PIN_RELAY, OUTPUT);
    } else {
      pinMode(PIN_RELAY, INPUT);     // released: relay module pulls IN to its VCC -> OFF
    }
    return;
  }
  bool level = RELAY_ACTIVE_LOW ? !on : on;
  digitalWrite(PIN_RELAY, level ? HIGH : LOW);
}

// ---------- backstop timer ----------
// A slow HTTPS call can block loop() for seconds. This timer runs every 100 ms
// even then, and forces the relay OFF once the run time (max 20 s) is over.
Ticker guardTicker;
volatile bool guardArmed = false;
volatile uint32_t guardStartMs = 0;
volatile uint32_t guardRunMs = 0;

void guardCheck() {
  if (!guardArmed) return;
  uint32_t elapsed = millis() - guardStartMs;
  if (elapsed >= guardRunMs || elapsed >= safety::kMaxRunMs) {
    writeRelay(false);
    guardArmed = false;
  }
}

void relayOnGuarded(uint32_t runMs) {
  guardStartMs = millis();
  guardRunMs = runMs;
  guardArmed = true;
  writeRelay(true);
}

// ---------- time ----------
int64_t epochNow() {
  time_t t = time(nullptr);
  return t > 1700000000 ? static_cast<int64_t>(t) : 0;  // 0 = clock not set yet
}

// ---------- HTTPS helper ----------
// Returns HTTP status (negative = connection error). Body goes into `out`.
// -2 = clock not set yet: certificates can't be checked without the date, so we wait for NTP.
int httpsRequest(const char* method, const String& url, const String& body,
                 const char* contentType, String& out) {
  int64_t clock = epochNow();
  if (clock <= 0) return -2;
#ifdef SMART_AGRO_ESP32
  WiFiClientSecure client;
  client.setCACert(kGoogleRootsPem);  // only servers signed by Google's roots are trusted
#else
  static BearSSL::X509List googleRoots(kGoogleRootsPem);  // parsed once, kept
  BearSSL::WiFiClientSecure client;
  client.setBufferSizes(4096, 1024);  // save RAM on the ESP8266
  client.setTrustAnchors(&googleRoots);  // only servers signed by Google's roots are trusted
  client.setX509Time(static_cast<time_t>(clock));
#endif
  HTTPClient http;
  http.setTimeout(8000);
  if (!http.begin(client, url)) return -1;
  if (contentType) http.addHeader("Content-Type", contentType);
  int code = http.sendRequest(method, body);
  out = code > 0 ? http.getString() : String();
  http.end();
  return code;
}

String dbUrl(const String& path) {
  return String("https://") + FIREBASE_DB_HOST + "/devices/" + DEVICE_ID + path +
         ".json?auth=" + idToken;
}

// ---------- Firebase Auth (REST) ----------
bool signIn() {
  JsonDocument req;
  req["email"] = DEVICE_EMAIL;
  req["password"] = DEVICE_PASSWORD;
  req["returnSecureToken"] = true;
  String body, out;
  serializeJson(req, body);
  int code = httpsRequest(
      "POST",
      String("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=") +
          FIREBASE_API_KEY,
      body, "application/json", out);
  if (code != 200) {
    Serial.printf("[auth] sign-in failed, HTTP %d\n", code);  // never print secrets
    return false;
  }
  JsonDocument res;
  if (deserializeJson(res, out)) return false;
  idToken = res["idToken"].as<String>();
  refreshToken = res["refreshToken"].as<String>();
  tokenAtMs = millis();
  Serial.println("[auth] signed in");
  return idToken.length() > 0;
}

bool refreshIdToken() {
  String out;
  int code = httpsRequest(
      "POST", String("https://securetoken.googleapis.com/v1/token?key=") + FIREBASE_API_KEY,
      "grant_type=refresh_token&refresh_token=" + refreshToken,
      "application/x-www-form-urlencoded", out);
  if (code != 200) {
    Serial.printf("[auth] refresh failed, HTTP %d\n", code);
    return false;
  }
  JsonDocument res;
  if (deserializeJson(res, out)) return false;
  idToken = res["id_token"].as<String>();
  refreshToken = res["refresh_token"].as<String>();
  tokenAtMs = millis();
  Serial.println("[auth] token refreshed");
  return idToken.length() > 0;
}

// ---------- pump result ----------
void putPumpResult(const String& id, const char* result) {
  JsonDocument doc;
  doc["id"] = id;
  doc["result"] = result;
  doc["run_s"] = pumpCtl.runMs() / 1000;
  doc["cooldown_s"] = pumpCtl.cooldownRemainingMs(millis()) / 1000;
  doc["at"][".sv"] = "timestamp";  // Firebase server time (ms)
  String body, out;
  serializeJson(doc, body);
  int code = httpsRequest("PUT", dbUrl("/pump_result"), body, "application/json", out);
  Serial.printf("[pump] result %s for %s (HTTP %d)\n", result, id.c_str(), code);
}

// On boot: remember the last handled command so a reboot never repeats it.
void seedLastId() {
  String out;
  int code = httpsRequest("GET", dbUrl("/pump_result/id"), "", nullptr, out);
  if (code != 200) return;
  JsonDocument doc;
  if (!deserializeJson(doc, out) && doc.is<const char*>()) {
    pumpCtl.rememberId(doc.as<const char*>());
  }
  seededLastId = true;
}

// ---------- pump command ----------
// Command record: { id, seconds, requested_at (server ms), source }
void pollPumpCommand() {
  String out;
  int code = httpsRequest("GET", dbUrl("/pump_cmd"), "", nullptr, out);
  if (code != 200 || out == "null") return;

  JsonDocument doc;
  if (deserializeJson(doc, out) || !doc.is<JsonObject>()) return;  // bad JSON -> nothing

  String id = doc["id"] | "";
  pump::Command cmd;
  cmd.id = id.c_str();
  cmd.seconds_is_int = doc["seconds"].is<int32_t>();
  cmd.seconds = cmd.seconds_is_int ? doc["seconds"].as<int32_t>() : 0;
  cmd.requested_at_s = doc["requested_at"].is<int64_t>()
                           ? doc["requested_at"].as<int64_t>() / 1000  // ms -> s
                           : 0;

  pump::Result r = pumpCtl.handle(cmd, millis(), epochNow());
  if (r == pump::Result::IgnoredDuplicate) return;  // already reported
  if (r == pump::Result::Started || r == pump::Result::Clamped) {
    relayOnGuarded(pumpCtl.runMs());
    runningId = id;
    runStartedMs = millis();
  }
  putPumpResult(id, pump::resultText(r));
}

// ---------- automatic watering ----------
// The board waters by itself when the soil is really dry (lib/auto_water:
// 3 dry readings in a row, never in rain or with a broken sensor, 30 min
// between runs, max 6 a day). The request still goes through pumpCtl, so the
// hard 20 s / 10 min safety limits apply exactly as for the app.
void autoWater() {
  const int64_t e = epochNow();
  if (e <= 0) return;  // clock not set yet: the pump would ignore it as stale
  String id = String("auto-") + String((long)e);
  pump::Command cmd{id.c_str(), true, autowater::kRunS, e};
  pump::Result r = pumpCtl.handle(cmd, millis(), e);
  if (r == pump::Result::Started || r == pump::Result::Clamped) {
    relayOnGuarded(pumpCtl.runMs());
    runningId = id;
    runStartedMs = millis();
    autoPlan.ran(millis());
    Serial.println("[auto] soil dry -> watering");
  }
  putPumpResult(id, pump::resultText(r));
}

// FLASH button short press: one 5 s watering for visitors, through the same
// pump controller, so the hard 20 s / 10 min limits apply. Refused in cooldown.
void buttonWater() {
  const int64_t e = epochNow();
  if (e <= 0) return;
  String id = String("button-") + String((long)e);
  pump::Command cmd{id.c_str(), true, (int)boardui::kTapWaterS, e};
  pump::Result r = pumpCtl.handle(cmd, millis(), e);
  if (r == pump::Result::Started || r == pump::Result::Clamped) {
    relayOnGuarded(pumpCtl.runMs());
    runningId = id;
    runStartedMs = millis();
    Serial.println("[button] FLASH pressed -> watering 5 s");
  } else {
    lastRefusedMs = millis();
    refusedShown = true;
    Serial.printf("[button] refused: %s\n", pump::resultText(r));
  }
  putPumpResult(id, pump::resultText(r));
}

void showLed(uint32_t now, bool setup, bool wifi) {
  if (refusedShown && now - lastRefusedMs >= boardui::kRefusedShowMs) refusedShown = false;
  const boardui::State st = boardui::pick(setup, wifi, loggedIn, pumpCtl.isOn(), refusedShown, sensorFault);
  const bool on = boardui::ledOn(st, now);
  digitalWrite(PIN_LED, (on != LED_ACTIVE_LOW) ? HIGH : LOW);
}

// Rain hint written by the app after each weather forecast (Firebase /rain_hint).
void pollRainHint() {
  String out;
  int code = httpsRequest("GET", dbUrl("/rain_hint"), "", nullptr, out);
  if (code != 200 || out == "null") { rainHintSoon = false; return; }
  JsonDocument doc;
  if (deserializeJson(doc, out)) { rainHintSoon = false; return; }
  const int prob = doc["prob_6h"] | -1;
  const int64_t at = doc["at"] | (int64_t)0;
  const int64_t e = epochNow();
  rainHintSoon = autowater::rainSoon(prob, at, e > 0 ? e * 1000 : 0);
  Serial.printf("[rain] hint %d%% -> %s\n", prob, rainHintSoon ? "skip auto-watering" : "normal");
}

// ---------- sensors ----------
void addOrNull(JsonDocument& doc, const char* key, const sensors::Value& v) {
  if (v.ok) doc[key] = v.v;
  else doc[key] = nullptr;  // missing data is null, never a guess
}

int readSoilRaw() {
#ifdef SMART_AGRO_ESP32
  return analogRead(PIN_SOIL) >> 2;  // 12-bit -> 10-bit
#else
  return analogRead(PIN_SOIL);
#endif
}

// Always PUT latest; POST to readings history only when `withHistory`.
// Returns true if the history POST was made (needs a real clock).
bool sendSensors(bool withHistory) {
  sensors::Value t = sensors::checkTemp(dht.readTemperature());
  sensors::Value h = sensors::checkHumidity(dht.readHumidity());
  int soilRaw = readSoilRaw();
  sensors::Value s = sensors::soilPercent(soilRaw);
  sensorFault = !(t.ok && h.ok && s.ok);
  {
    const uint32_t ms = millis();
    const bool ready = !pumpCtl.isOn() && pumpCtl.cooldownRemainingMs(ms) == 0;
    if (autoPlan.update(s.ok, s.v, wetness.wet() || rainHintSoon, ready, ms)) autoWater();
  }
  if (withHistory) {  // once a minute is enough for calibration on serial
    Serial.printf("[soil] raw %d (for calibration; serial only)\n", soilRaw);
  }

  JsonDocument doc;
  int64_t now = epochNow();
  if (now > 0) doc["t"] = now;
  else doc["t"] = nullptr;
  addOrNull(doc, "temp_c", t);
  addOrNull(doc, "humidity_pct", h);
  addOrNull(doc, "soil_pct", s);
  doc["leaf_wet"] = wetness.wet() ? 1 : 0;
  doc["leaf_wet_hours"] = wetness.hours();
  doc["pump_on"] = pumpCtl.isOn();

  String body, out;
  serializeJson(doc, body);
  if (withHistory) Serial.println("[sensors] " + body);
  httpsRequest("PUT", dbUrl("/latest"), body, "application/json", out);
  if (withHistory && now > 0) {  // history only with a real timestamp (the engine needs it)
    httpsRequest("POST", dbUrl("/readings"), body, "application/json", out);
    return true;
  }
  return false;
}

// ---------- Wi-Fi ----------
void startWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.begin(wifiCreds.ssid, wifiCreds.pass);
  lastWifiTryMs = millis();
}

void chooseWifi() {
  portal::loadSaved(savedNet);
  wifiCreds = wificfg::choose(savedNet.ok, savedNet.ssid, savedNet.pass, WIFI_SSID, WIFI_PASSWORD);
  Serial.printf("[wifi] using %s network: %s\n",
                wifiCreds.fromSaved ? "saved" : "secrets.h", wifiCreds.ssid);  // name only
}

void pumpOffNow(uint32_t now, const char* why) {
  if (pumpCtl.isOn()) {
    pumpCtl.forceOff(now);
    Serial.printf("[pump] OFF: %s\n", why);
  }
  guardArmed = false;
  writeRelay(false);
}

// ---------- setup / loop ----------
void setup() {
  // Relay OFF before the pin even becomes an output.
  writeRelay(false);
  if (!(RELAY_ACTIVE_LOW && RELAY_OFF_RELEASES_PIN)) {  // release mode: pin stays an input
    pinMode(PIN_RELAY, OUTPUT);
    writeRelay(false);
  }

  Serial.begin(115200);
  Serial.println("\n[boot] Smart Agro firmware, pump OFF");
  pinMode(PIN_RAIN, INPUT);
  pinMode(PIN_SETUP_BTN, INPUT_PULLUP);
  pinMode(PIN_LED, OUTPUT);
  digitalWrite(PIN_LED, LED_ACTIVE_LOW ? HIGH : LOW);  // LED off
  dht.begin();
  guardTicker.attach_ms(100, guardCheck);
  configTime(0, 0, "pool.ntp.org", "time.google.com");  // UTC
  WiFi.persistent(false);  // we store Wi-Fi ourselves (setup page), not the SDK
  portal::beginStorage();
  chooseWifi();
  startWifi();
}

void loop() {
  const uint32_t now = millis();

  // 1. Pump timing first, every loop.
  if (pumpCtl.tick(now)) {
    guardArmed = false;
    writeRelay(false);
    Serial.printf("[pump] OFF after %lu ms\n", (unsigned long)(now - runStartedMs));
    if (WiFi.status() == WL_CONNECTED && loggedIn) putPumpResult(runningId, "done");
  }
  // Keep the pin in sync; the guard may already have switched it OFF.
  writeRelay(pumpCtl.isOn() && guardArmed);

  showLed(now, portal::active(), WiFi.status() == WL_CONNECTED);

  // 2. Wi-Fi setup hotspot: pump OFF, no commands, nothing else runs.
  if (portal::active()) {
    pumpOffNow(now, "setup mode");
    portal::loop();
    if (!portal::active()) {  // closed after 5 min idle -> try Wi-Fi again
      setupTrigger.reset(millis());
      chooseWifi();
      startWifi();
    }
    delay(2);
    return;
  }
  bool wifiUp = WiFi.status() == WL_CONNECTED;
  if (setupTrigger.update(digitalRead(PIN_SETUP_BTN) == LOW, wifiUp, now)) {
    pumpOffNow(now, "setup mode");
    loggedIn = false;
    portal::begin(wifiCreds.ssid, SETUP_AP_PASSWORD);
    return;
  }

  // 3. Wi-Fi lost -> pump OFF immediately, retry connection.
  if (!wifiUp) {
    pumpOffNow(now, "Wi-Fi lost");
    loggedIn = false;
    if (now - lastWifiTryMs >= kWifiRetryMs) startWifi();
    delay(10);
    return;
  }

  // 3. Leaf wetness (local, fast).
  if (now - lastWetMs >= kWetEveryMs) {
    lastWetMs = now;
    wetness.update(sensors::leafIsWet(digitalRead(PIN_RAIN)), now);
  }

  // 4. Login / token refresh.
  if (!loggedIn) {
    loggedIn = signIn();
    if (!loggedIn) { delay(2000); return; }
  } else if (now - tokenAtMs >= kTokenRefreshMs) {
    if (!refreshIdToken()) loggedIn = false;
  }
  if (!seededLastId) seedLastId();

  // 4b. FLASH button short press -> one safe 5 s watering.
  if (flashTap.update(digitalRead(PIN_SETUP_BTN) == LOW, now) && seededLastId) buttonWater();

  // 5. Pump command (only after we know the last handled id, so a reboot
  //    can never repeat a command).
  if (seededLastId && now - lastCmdMs >= kCmdEveryMs) {
    lastCmdMs = now;
    pollPumpCommand();
  }

  // 5b. Rain hint from the app's forecast, every 10 min.
  if (lastRainHintMs == 0 || now - lastRainHintMs >= autowater::kRainHintEveryMs) {
    lastRainHintMs = now;
    pollRainHint();
  }

  // 6. Sensors: live every 2 s, history every 60 s (rollover-safe millis math).
  if (lastLiveMs == 0 || now - lastLiveMs >= kLiveEveryMs) {
    lastLiveMs = now;
    const bool history = !historySent || now - lastHistoryMs >= kHistoryEveryMs;
    if (sendSensors(history)) {  // only counts once it really reached history
      historySent = true;
      lastHistoryMs = now;
    }
  }
  delay(10);
}
