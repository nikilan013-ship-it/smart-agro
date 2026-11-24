// Wi-Fi setup hotspot ("SmartAgro-Setup" -> http://192.168.4.1).
// While it is open the main loop keeps the pump OFF and ignores pump commands.
#pragma once
#include <Arduino.h>

namespace portal {

struct Saved {
  bool ok;
  char ssid[33];
  char pass[64];
};

void beginStorage();          // call once in setup()
bool loadSaved(Saved& out);   // network saved from the web page (if any)

void begin(const char* currentSsid, const char* apPassword);
void loop();                  // call every main-loop pass while active()
bool active();

}  // namespace portal
