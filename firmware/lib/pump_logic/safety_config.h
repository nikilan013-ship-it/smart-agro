// Smart Agro — HARD pump safety limits.
// These are compile-time constants on purpose: they are NEVER read from Firebase,
// the app, Jarvis/Gemini or any remote config. Changing them needs a re-flash.
#pragma once
#include <stdint.h>

namespace safety {

// Longest single pump run. Bigger requests are clamped to this.
constexpr uint32_t kMaxRunMs = 20UL * 1000UL;            // 20 s

// Minimum gap between runs, measured from the moment the pump turned OFF.
constexpr uint32_t kMinGapMs = 10UL * 60UL * 1000UL;     // 10 min

// Commands older than this (by their requested_at time) are ignored.
constexpr int64_t kStaleCommandS = 60;                   // 60 s

// Commands stamped this far in the FUTURE are also ignored (clock mismatch).
constexpr int64_t kFutureToleranceS = 5;

// Smallest valid request.
constexpr int32_t kMinRequestS = 1;

}  // namespace safety
