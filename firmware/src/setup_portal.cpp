#include "setup_portal.h"

#include <ArduinoJson.h>
#include <DNSServer.h>
#include <LittleFS.h>

#ifdef SMART_AGRO_ESP32
#include <WebServer.h>
#include <WiFi.h>
using WebServerT = WebServer;
#else
#include <ESP8266WebServer.h>
#include <ESP8266WiFi.h>
using WebServerT = ESP8266WebServer;
#endif

#include "wifi_config.h"

namespace portal {

static const char* kApSsid = "SmartAgro-Setup";
static const char* kFile = "/wifi.json";
constexpr int kMaxNets = 15;

enum class State { Idle, Testing, Success, Failed, Forgotten };

static WebServerT server(80);
static DNSServer dns;
static bool isActive = false;
static State state = State::Idle;
static uint32_t stateAt = 0, lastActivity = 0;
static char current[33] = "";
static char trySsid[33] = "";
static char tryPass[64] = "";
static String nets[kMaxNets];
static int netCount = 0;
static String errorMsg;

// ---------- storage (board flash, NOT secrets.h) ----------
void beginStorage() {
#ifdef SMART_AGRO_ESP32
  LittleFS.begin(true);  // format on first use
#else
  LittleFS.begin();      // ESP8266 core formats on first use by default
#endif
}

bool loadSaved(Saved& out) {
  out.ok = false;
  File f = LittleFS.open(kFile, "r");
  if (!f) return false;
  JsonDocument doc;
  DeserializationError err = deserializeJson(doc, f);
  f.close();
  if (err) return false;
  strlcpy(out.ssid, doc["ssid"] | "", sizeof out.ssid);
  strlcpy(out.pass, doc["pass"] | "", sizeof out.pass);
  out.ok = wificfg::validate(out.ssid, out.pass) == wificfg::Check::Ok;
  return out.ok;
}

static bool saveNetwork(const char* ssid, const char* pass) {
  JsonDocument doc;
  doc["ssid"] = ssid;
  doc["pass"] = pass;
  File f = LittleFS.open(kFile, "w");
  if (!f) return false;
  bool ok = serializeJson(doc, f) > 0;
  f.close();
  return ok;
}

// ---------- page ----------
static String esc(const char* s) {
  char buf[200];
  wificfg::htmlEscape(s, buf, sizeof buf);
  return String(buf);
}

static String statusBox() {
  switch (state) {
    case State::Testing:
      return "<p class=info>Trying <b>" + esc(trySsid) +
             "</b>... (up to 20 s). Your phone may drop this hotspot for a moment; "
             "reconnect to <b>SmartAgro-Setup</b> if needed. This page refreshes itself.</p>";
    case State::Success:
      return "<p class=ok>&#9989; Connected to <b>" + esc(trySsid) +
             "</b> and saved. The board restarts in a few seconds and uses this network.</p>";
    case State::Failed:
      return "<p class=bad>&#10060; Could not connect to <b>" + esc(trySsid) +
             "</b>. Check the name and password. The old network is kept.</p>";
    case State::Forgotten:
      return "<p class=ok>Saved network forgotten. Restarting with the secrets.h network.</p>";
    default:
      return errorMsg.length() ? "<p class=bad>" + esc(errorMsg.c_str()) + "</p>" : String();
  }
}

static void sendPage() {
  String h;
  h.reserve(2600);
  h += F("<!doctype html><html><head><meta charset=utf-8>"
         "<meta name=viewport content='width=device-width,initial-scale=1'>");
  if (state == State::Testing) h += F("<meta http-equiv=refresh content=5>");
  h += F("<title>Smart Agro Wi-Fi</title><style>"
         "body{font-family:sans-serif;max-width:420px;margin:16px auto;padding:0 16px}"
         "input,select,button{width:100%;padding:10px;margin:6px 0;font-size:16px;box-sizing:border-box}"
         "button{background:#2e7d32;color:#fff;border:0;border-radius:6px}"
         ".gray{background:#777}.info{background:#e3f2fd;padding:8px}"
         ".ok{background:#e8f5e9;padding:8px}.bad{background:#ffebee;padding:8px}"
         "</style></head><body><h2>&#127793; Smart Agro Wi-Fi</h2>");
  h += "<p>Now using: <b>" + esc(current) + "</b></p>";
  h += statusBox();
  if (state != State::Testing && state != State::Success && state != State::Forgotten) {
    h += F("<form method=post action=/save><label>Pick a network</label>"
           "<select onchange=\"document.getElementById('s').value=this.value\">"
           "<option value=''>-- nearby networks --</option>");
    for (int i = 0; i < netCount; i++) {
      String e = esc(nets[i].c_str());
      h += "<option value=\"" + e + "\">" + e + "</option>";
    }
    h += F("</select><label>Wi-Fi name</label><input id=s name=ssid maxlength=32 required>"
           "<label>Password</label><input name=pass type=password maxlength=63>"
           "<button>Try &amp; Save</button></form>"
           "<form method=post action=/forget><button class=gray>"
           "Forget saved Wi-Fi (use secrets.h)</button></form>"
           "<p><small>Only 2.4 GHz Wi-Fi works. Pump is OFF while this page is open.</small></p>");
  }
  h += F("</body></html>");
  server.send(200, "text/html", h);
}

static void onRoot() {
  lastActivity = millis();
  sendPage();
}

static void onSave() {
  lastActivity = millis();
  if (state == State::Testing) { sendPage(); return; }
  String s = server.arg("ssid"), p = server.arg("pass");
  wificfg::Check c = wificfg::validate(s.c_str(), p.c_str());
  if (c != wificfg::Check::Ok) {
    state = State::Idle;
    errorMsg = wificfg::checkText(c);
    sendPage();
    return;
  }
  errorMsg = "";
  strlcpy(trySsid, s.c_str(), sizeof trySsid);
  strlcpy(tryPass, p.c_str(), sizeof tryPass);
  state = State::Testing;
  stateAt = millis();
  sendPage();             // answer first: the phone may lose the hotspot briefly
  WiFi.begin(trySsid, tryPass);  // RAM only (WiFi.persistent(false) in main)
}

static void onForget() {
  lastActivity = millis();
  LittleFS.remove(kFile);
  state = State::Forgotten;
  stateAt = millis();
  sendPage();
}

static void onOther() {  // captive portal: any address -> our page
  server.sendHeader("Location", "http://192.168.4.1/", true);
  server.send(302, "text/plain", "");
}

// ---------- control ----------
void begin(const char* currentSsid, const char* apPassword) {
  strlcpy(current, currentSsid ? currentSsid : "", sizeof current);
  state = State::Idle;
  errorMsg = "";
  WiFi.disconnect();
  WiFi.mode(WIFI_AP_STA);
  WiFi.softAP(kApSsid, apPassword);

  netCount = 0;
  int n = WiFi.scanNetworks();
  for (int i = 0; i < n && netCount < kMaxNets; i++) {
    String name = WiFi.SSID(i);
    if (name.length() == 0) continue;
    bool dup = false;
    for (int j = 0; j < netCount; j++) dup = dup || nets[j] == name;
    if (!dup) nets[netCount++] = name;
  }
  WiFi.scanDelete();

  dns.start(53, "*", WiFi.softAPIP());
  server.on("/", HTTP_GET, onRoot);
  server.on("/save", HTTP_POST, onSave);
  server.on("/forget", HTTP_POST, onForget);
  server.onNotFound(onOther);
  server.begin();
  isActive = true;
  lastActivity = millis();
  Serial.println("[setup] hotspot SmartAgro-Setup open: http://192.168.4.1");
}

static void stop() {
  server.stop();
  dns.stop();
  WiFi.softAPdisconnect(true);
  WiFi.mode(WIFI_STA);
  isActive = false;
  state = State::Idle;
  Serial.println("[setup] hotspot closed");
}

void loop() {
  if (!isActive) return;
  dns.processNextRequest();
  server.handleClient();
  const uint32_t now = millis();

  switch (state) {
    case State::Testing:
      if (WiFi.status() == WL_CONNECTED) {
        if (saveNetwork(trySsid, tryPass)) {
          state = State::Success;
          Serial.printf("[setup] connected to %s, saved\n", trySsid);  // name only
        } else {
          state = State::Failed;
          errorMsg = "Could not save to the board memory.";
        }
        stateAt = now;
        memset(tryPass, 0, sizeof tryPass);  // don't keep passwords in RAM
      } else if (now - stateAt >= wificfg::kTryConnectMs) {
        WiFi.disconnect();  // drop the failed attempt; old network stays saved
        state = State::Failed;
        stateAt = now;
        memset(tryPass, 0, sizeof tryPass);
        Serial.printf("[setup] could not connect to %s\n", trySsid);
      }
      break;
    case State::Success:
      if (now - stateAt >= 15000) ESP.restart();  // time to read the page
      break;
    case State::Forgotten:
      if (now - stateAt >= 5000) ESP.restart();
      break;
    default:
      if (now - lastActivity >= wificfg::kPortalIdleMs) stop();
      break;
  }
}

bool active() { return isActive; }

}  // namespace portal
