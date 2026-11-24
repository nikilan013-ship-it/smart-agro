// Pure helpers for the Wi-Fi setup hotspot (no Arduino headers -> PC tests).
#pragma once
#include <stddef.h>
#include <stdint.h>

namespace wificfg {

constexpr size_t kSsidMax = 32;
constexpr size_t kPassMin = 8;   // WPA2 rule; empty password = open network
constexpr size_t kPassMax = 63;

constexpr uint32_t kButtonHoldMs = 3000;          // hold FLASH 3 s -> setup mode
constexpr uint32_t kOfflineOpenMs = 2UL * 60000;  // offline 2 min -> setup mode
constexpr uint32_t kPortalIdleMs = 5UL * 60000;   // setup mode closes after 5 min idle
constexpr uint32_t kTryConnectMs = 20000;         // try a new network for 20 s

enum class Check { Ok, SsidEmpty, SsidTooLong, PassTooShort, PassTooLong };
Check validate(const char* ssid, const char* pass);
const char* checkText(Check c);  // simple English for the web page

// Which network to use: a network saved from the web page wins, else secrets.h.
struct Creds {
  const char* ssid;
  const char* pass;
  bool fromSaved;
};
Creds choose(bool hasSaved, const char* savedSsid, const char* savedPass,
             const char* defSsid, const char* defPass);

// Decides when to open setup mode. Call update() every loop.
class PortalTrigger {
 public:
  PortalTrigger() : btn_since_(0), btn_down_(false), off_since_(0), offline_(false) {}
  // Returns true once when setup mode should open.
  bool update(bool buttonDown, bool wifiConnected, uint32_t now_ms);
  void reset(uint32_t now_ms);  // call when setup mode closes

 private:
  uint32_t btn_since_;
  bool btn_down_;
  uint32_t off_since_;
  bool offline_;
};

// Escape text for HTML (Wi-Fi names come from strangers nearby: never trust them).
// Writes at most outSize-1 chars + '\0'. Returns false if it had to cut the text.
bool htmlEscape(const char* in, char* out, size_t outSize);

}  // namespace wificfg
