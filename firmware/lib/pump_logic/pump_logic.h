// Pure pump state machine. No Arduino headers here, so it runs in PC tests.
// The firmware calls handle() for each command, tick() every loop, and
// forceOff() on boot / Wi-Fi loss / errors. The relay pin simply mirrors isOn().
#pragma once
#include <stdint.h>

namespace pump {

constexpr int kIdMax = 40;  // max command id length we remember

struct Command {
  const char* id;            // unique command id (may be null -> invalid)
  bool seconds_is_int;       // false if JSON "seconds" was missing / text / decimal
  int32_t seconds;           // requested run time
  int64_t requested_at_s;    // unix seconds when the app/Jarvis made the request
};

enum class Result {
  Started,           // runs for the requested time
  Clamped,           // request > 20 s, runs for 20 s
  RefusedCooldown,   // still inside the 10 min gap
  RefusedBusy,       // pump already running
  RefusedInvalid,    // bad id or bad seconds
  IgnoredDuplicate,  // same id as the last command we handled
  IgnoredStale,      // too old, from the future, or device clock not set
};

// Text written back to Firebase.
const char* resultText(Result r);

class Controller {
 public:
  Controller();

  // now_ms = millis(); now_epoch_s = real time (<= 0 if the clock is not set yet).
  Result handle(const Command& cmd, uint32_t now_ms, int64_t now_epoch_s);

  // Call often. Turns the pump OFF when its run time is over. Returns true if
  // the pump turned OFF during this call (the run finished).
  bool tick(uint32_t now_ms);

  // Emergency / boot / Wi-Fi drop: pump OFF now. Starts the cooldown if it was on.
  void forceOff(uint32_t now_ms);

  // Remember an id that was already handled before a reboot.
  void rememberId(const char* id);

  bool isOn() const { return on_; }
  uint32_t runMs() const { return run_ms_; }
  uint32_t cooldownRemainingMs(uint32_t now_ms) const;
  const char* lastId() const { return last_id_; }

 private:
  bool on_;
  bool has_run_;       // false until the first run ends (no cooldown at first boot)
  uint32_t start_ms_;
  uint32_t run_ms_;
  uint32_t off_ms_;
  char last_id_[kIdMax + 1];
};

}  // namespace pump
