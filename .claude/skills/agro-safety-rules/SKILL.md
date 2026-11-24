---
name: agro-safety-rules
description: Non-negotiable safety rules for Smart Agro — pump/relay limits enforced in ESP8266/ESP32 firmware (max 20 s run, 10 min minimum gap), fail-safe defaults, safe handling of pump commands from the app, Jarvis/Gemini or Firebase, secret handling, electrical safety and "risk alert, not diagnosis" wording. Use this skill whenever you touch firmware, the relay or pump, start_pump or any watering command, Firebase command paths or security rules, AI function calling that can act on hardware, .env/secrets.h, or the hardware checklist — and before reviewing or committing any such change.
---

# Smart Agro safety rules

A student will demo this live, next to water and electricity, and an AI model can
request actions. The design principle: **the firmware is the last line of defence and
trusts nobody** — not the app, not Firebase, not Gemini, not a future version of you.

## 1. Pump limits (hard, firmware-only authority)

| Rule | Value | Where it is enforced |
|---|---|---|
| Max single run | **20 s** | firmware (authoritative); app + AI tool clamp too |
| Min gap between runs | **10 min** measured from pump OFF | firmware |
| Default relay state | **OFF** at boot, reset, Wi-Fi loss, sensor error | firmware |

- Constants live in one firmware header (e.g. `safety_config.h`) as `constexpr`. They are
  NOT read from Firebase, `.env`, or any remote config — remote values could be wrong or
  tampered with.
- A request above 20 s is **clamped to 20 s** (log it); a request inside the gap is
  **refused** (report `refused: cooldown`, remaining seconds). Never queue it for later —
  surprise watering is worse than no watering.
- Time math uses `millis()` differences (`now - start >= limit`) so the 49-day rollover
  is safe. No `delay()` for pump timing; use a non-blocking state machine.
- If anything is uncertain (NaN reading, failed parse, unknown command), choose **pump OFF**.

## 2. Commands from outside

- Firebase command record: `{ id, seconds, requested_at, source }`. The firmware ignores
  commands it has already executed (same `id`) and commands older than ~60 s (stale).
- Firmware writes back a result: `done | clamped | refused:cooldown | refused:invalid`.
- The app and Jarvis's `start_pump(seconds)` tool clamp to 1–20 s *as well*
  (defence in depth), but they must say "requested", and report the firmware's real result
  — never claim the pump ran without the result.
- Jarvis must ask for confirmation before any pump request and must never loop pump calls.
- Firebase security rules: only authenticated users can write commands; the device can
  only write its own sensor/result paths.

## 3. Secrets

- Never hardcode keys, tokens, Wi-Fi passwords or Firebase URLs with auth in code.
- Real values: `.env` (app/twin/scripts) and `firmware/include/secrets.h` — both gitignored.
  Commit only `.env.example` / `secrets.h.example` with fake values.
- Never print secrets in logs, chat, tests, screenshots or error messages.
- Never ask the user to paste a secret into chat.

## 4. Electrical and physical safety

- Pump runs on its **own low-voltage DC supply** through the relay module; the ESP is
  never powered from the pump supply rail without proper regulation. No mains (230 V)
  wiring in this project.
- Common ground only where the relay module requires it; flyback protection if driving a
  bare relay coil.
- Keep electronics above and away from the water container; test with water off first.

## 5. Plant-health wording

Outputs are **risk alerts**, never diagnoses. Cures are organic and school-safe; suggest
asking a local agriculture officer for serious cases. (Details: `tulsi-disease-engine`.)

## 6. Required tests (must pass before any firmware/pump change is "done")

Pump logic is written as a pure, host-testable module (no Arduino headers in the logic) so
these run on the PC with PlatformIO `native` tests:

1. 5 s request → runs 5 s then OFF.
2. 60 s request → clamped, OFF at exactly 20 s.
3. Second request 1 min after OFF → refused:cooldown.
4. Request at 10 min after OFF → allowed.
5. Duplicate command `id` → ignored.
6. Stale command (older than limit) → ignored.
7. `millis()` rollover during a run → still OFF at 20 s.
8. Negative / zero / non-number seconds → refused:invalid, pump stays OFF.
9. Boot / Wi-Fi drop mid-run → pump OFF.

Show the test command and its output before saying a change works.
