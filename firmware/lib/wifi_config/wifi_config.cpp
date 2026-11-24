#include "wifi_config.h"

#include <string.h>

namespace wificfg {

Check validate(const char* ssid, const char* pass) {
  size_t s = ssid ? strlen(ssid) : 0;
  size_t p = pass ? strlen(pass) : 0;
  if (s == 0) return Check::SsidEmpty;
  if (s > kSsidMax) return Check::SsidTooLong;
  if (p > 0 && p < kPassMin) return Check::PassTooShort;
  if (p > kPassMax) return Check::PassTooLong;
  return Check::Ok;
}

const char* checkText(Check c) {
  switch (c) {
    case Check::Ok: return "OK";
    case Check::SsidEmpty: return "Please type the Wi-Fi name.";
    case Check::SsidTooLong: return "Wi-Fi name is too long (max 32 letters).";
    case Check::PassTooShort: return "Password is too short (min 8 letters, or empty for an open network).";
    case Check::PassTooLong: return "Password is too long (max 63 letters).";
  }
  return "Invalid";
}

Creds choose(bool hasSaved, const char* savedSsid, const char* savedPass,
             const char* defSsid, const char* defPass) {
  if (hasSaved && validate(savedSsid, savedPass) == Check::Ok) {
    return {savedSsid, savedPass, true};
  }
  return {defSsid, defPass, false};  // broken or no saved data -> secrets.h
}

bool PortalTrigger::update(bool buttonDown, bool wifiConnected, uint32_t now) {
  bool open = false;

  if (buttonDown) {
    if (!btn_down_) { btn_down_ = true; btn_since_ = now; }
    if (now - btn_since_ >= kButtonHoldMs) {
      open = true;
      btn_since_ = now;  // a long hold does not re-trigger immediately
    }
  } else {
    btn_down_ = false;
  }

  if (!wifiConnected) {
    if (!offline_) { offline_ = true; off_since_ = now; }
    if (now - off_since_ >= kOfflineOpenMs) open = true;
  } else {
    offline_ = false;
  }

  if (open) reset(now);
  return open;
}

void PortalTrigger::reset(uint32_t now) {
  btn_since_ = now;
  off_since_ = now;
}

bool htmlEscape(const char* in, char* out, size_t outSize) {
  if (outSize == 0) return false;
  size_t o = 0;
  for (; in && *in; ++in) {
    const char* rep = nullptr;
    switch (*in) {
      case '&': rep = "&amp;"; break;
      case '<': rep = "&lt;"; break;
      case '>': rep = "&gt;"; break;
      case '"': rep = "&quot;"; break;
      case '\'': rep = "&#39;"; break;
    }
    size_t n = rep ? strlen(rep) : 1;
    if (o + n >= outSize) { out[o] = '\0'; return false; }
    if (rep) { memcpy(out + o, rep, n); } else { out[o] = *in; }
    o += n;
  }
  out[o] = '\0';
  return true;
}

}  // namespace wificfg
