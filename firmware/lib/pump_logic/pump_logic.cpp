// Pump state machine. Limits live in safety_config.h; tests in test/test_pump.
#include "pump_logic.h"

#include <string.h>

#include "safety_config.h"

namespace pump {

const char* resultText(Result r) {
  switch (r) {
    case Result::Started: return "started";
    case Result::Clamped: return "clamped";
    case Result::RefusedCooldown: return "refused:cooldown";
    case Result::RefusedBusy: return "refused:busy";
    case Result::RefusedInvalid: return "refused:invalid";
    case Result::IgnoredDuplicate: return "ignored:duplicate";
    case Result::IgnoredStale: return "ignored:stale";
  }
  return "refused:invalid";
}

Controller::Controller()
    : on_(false), has_run_(false), start_ms_(0), run_ms_(0), off_ms_(0) {
  last_id_[0] = '\0';
}

void Controller::rememberId(const char* id) {
  if (id == nullptr) return;
  strncpy(last_id_, id, kIdMax);
  last_id_[kIdMax] = '\0';
}

static bool idOk(const char* id) {
  if (id == nullptr) return false;
  size_t n = strlen(id);
  return n > 0 && n <= static_cast<size_t>(kIdMax);
}

Result Controller::handle(const Command& cmd, uint32_t now_ms, int64_t now_epoch_s) {
  // Keep the state machine up to date before deciding anything.
  tick(now_ms);

  if (!idOk(cmd.id)) return Result::RefusedInvalid;
  if (strcmp(cmd.id, last_id_) == 0) return Result::IgnoredDuplicate;
  rememberId(cmd.id);  // every new id is handled once, whatever the outcome

  // Freshness: unknown clock, too old, or from the future -> ignore.
  if (now_epoch_s <= 0) return Result::IgnoredStale;
  int64_t age = now_epoch_s - cmd.requested_at_s;
  if (age > safety::kStaleCommandS || age < -safety::kFutureToleranceS) {
    return Result::IgnoredStale;
  }

  if (!cmd.seconds_is_int || cmd.seconds < safety::kMinRequestS) {
    return Result::RefusedInvalid;
  }
  if (on_) return Result::RefusedBusy;
  if (cooldownRemainingMs(now_ms) > 0) return Result::RefusedCooldown;

  // Clamp in milliseconds; compare in seconds first to avoid overflow.
  const uint32_t max_s = safety::kMaxRunMs / 1000UL;
  bool clamped = static_cast<uint32_t>(cmd.seconds) > max_s;
  run_ms_ = clamped ? safety::kMaxRunMs : static_cast<uint32_t>(cmd.seconds) * 1000UL;
  start_ms_ = now_ms;
  on_ = true;
  return clamped ? Result::Clamped : Result::Started;
}

bool Controller::tick(uint32_t now_ms) {
  if (!on_) return false;
  // Unsigned subtraction: correct even when millis() rolls over (~49.7 days).
  uint32_t elapsed = now_ms - start_ms_;
  if (elapsed >= run_ms_ || elapsed >= safety::kMaxRunMs) {
    on_ = false;
    has_run_ = true;
    off_ms_ = now_ms;
    return true;
  }
  return false;
}

void Controller::forceOff(uint32_t now_ms) {
  if (on_) {
    on_ = false;
    has_run_ = true;
    off_ms_ = now_ms;
  }
}

uint32_t Controller::cooldownRemainingMs(uint32_t now_ms) const {
  if (on_) return safety::kMinGapMs;  // gap has not even started
  if (!has_run_) return 0;
  uint32_t since_off = now_ms - off_ms_;
  return since_off >= safety::kMinGapMs ? 0 : safety::kMinGapMs - since_off;
}

}  // namespace pump
