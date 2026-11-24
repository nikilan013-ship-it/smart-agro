# Smart Agro — project memory

School-exhibition prototype. Name is just **"Smart Agro"** (no brand anywhere). Owner is a
school student and beginner on a Claude Pro plan: be token-efficient, explain in simple
English, go step by step, and show the command + output before claiming anything works.

## Goal
IoT + AI system that protects ONE tulsi (holy basil) plant, helps harvest and sell it, and
**talks two-way in Tamil** (Jarvis).

## Hardware (prototype)
ESP8266 NodeMCU · DHT22 on D4 (10k pull-up) · capacitive soil moisture v2 on A0 · rain
sensor as leaf-wetness on D5 · relay on D1 → pump on a separate low-voltage supply.
**Owner's board is ESP8266 NodeMCU** — design, pin choices and tests target it first
(only 1 analog pin A0, 3.3 V logic, ~80 KB RAM). ESP32 is only an optional build flag.
Owner wants to reach real hardware soon: keep setup lean.
No tank sensor, multi-plant or solar (future slide only).

## Features
1. **Firmware**: sensors → Firebase RTDB (REST); poll pump command; HARD safety in firmware
   (max 20 s run, 10 min gap) nothing can override; leaf-wetness hours; NaN-safe reads.
2. **Disease-risk engine**: JSON rules + pure functions; output is a "risk alert", never a
   diagnosis. Thresholds sourced in `docs/SOURCES.md`.
3. **Flutter Android app**: Dashboard, Jarvis, Diseases, Camera, Market, Community,
   Settings; 24 h / 7 d graphs; weekly Tamil summary.
4. **Jarvis** (see rules below): speech_to_text ta_IN → Gemini (live sensors + history +
   function calling) → voice → mic reopens (mic OFF while speaking). FCM +
   flutter_callkit_incoming call screen on high risk. Offline fallback with stored alerts.
5. **Camera**: leaf photo → Gemini vision + disease DB + sensor fusion → "possible" issue,
   confidence, cure, spoken Tamil; retake if blurry. Optional TFLite later.
6. **Market**: data.gov.in Agmarknet (manual local-rate fallback), Google News RSS → Tamil
   summary, harvest advice, sell advice (today vs 30-day avg), profit/loss + what-if slider.
7. **Community map**: flutter_map + OpenStreetMap, sample data labelled "sample".
8. **Telegram bot** for backup alerts.

## Jarvis must CONVERSE (owner requirement)
Jarvis is a real two-way assistant, not just an alert reader. The owner asks free questions
in Tamil ("செடிக்கு தண்ணீர் தேவையா?", "இன்று விலை என்ன?", "இலை ஏன் மஞ்சளாக உள்ளது?") and
Jarvis must answer **correctly**:
- Answer from **real data via tools** (get_sensor_data, get_forecast, get_disease_info,
  get_market_advice), never from memory or guesses. Numbers spoken must match the data.
- Keep multi-turn context (follow-ups like "அதை எப்படி சரி செய்வது?" refer to the last topic).
- If data is missing/stale or the question is outside its knowledge: say so honestly and
  suggest what to check. Never invent values.
- Ask a short clarifying question when unclear. Confirm before start_pump.
- Off-topic chat: answer briefly and politely, steer back to the plant.
- Must be tested: a Tamil Q&A test set (question → expected tool call + correct facts) in P5.

## Decisions so far
- Voice: Gemini TTS (`gemini-3.8-flash-tts`, free tier) online; `flutter_tts` ta-IN offline
  fallback. Re-verify model IDs/limits in official docs before coding.
- App → Gemini via **Firebase AI Logic** (`firebase_ai` + App Check, Gemini Developer API):
  no Gemini key inside the app (Google warns app keys can be extracted). `GEMINI_API_KEY`
  in `.env` is for PC-side tests only.
- Firebase: Spark plan, RTDB in asia-southeast1, device logs in with its own Email/Password
  user via Auth REST (`accounts:signInWithPassword`, refresh via securetoken). See docs/ACCOUNTS.md.
- Firmware: PlatformIO (Core 6.1.19). Pump logic is a pure, host-testable module.
- Harvest: TNAU says first cut at 90 days at full bloom, then every 75 days; spec said
  "pre-flowering" — show both.
- Skills: anthropics/skills + vetted third-party plugins (dart-flutter, gemini-skills,
  firebase, ui-ux-pro-max) at project scope. Ask before adding any new plugin/MCP/repo.

## Project skills (read when relevant)
`tulsi-disease-engine` · `agro-safety-rules` · `tamil-voice-style` in `.claude/skills/`.

## Global rules
- Everything free-tier. Before choosing any model name, package version, endpoint, install
  command or free limit: CHECK current official docs. Never rely on memory.
- NEVER hardcode secrets. Real values in `.env` / `firmware/include/secrets.h` (gitignored);
  commit only `*.example` with fake values. Never ask the owner to paste secrets in chat.
- SIMULATION FIRST: simulator-runnable firmware (check Wokwi board support, don't assume),
  Python digital twin scenarios: healthy, fungal_risk, drought, heatwave, waterlogging,
  sensor_fault. Unit tests for disease engine, pump safety, profit/loss.
- Do not claim anything works until a test/run proves it: show command and output.
- Dependencies: verify each exists, is maintained and its license is OK; tell the owner.
- Datasets: licensed only; record source + license in `docs/SOURCES.md`.
- Tamil text needs native-speaker review before the exhibition.

## Layout (planned)
`firmware/` PlatformIO · `twin/` Python twin + tests · `shared/` rules JSON, test vectors,
Tamil alerts · `app/` Flutter · `bot/` Telegram · `docs/` sources, hardware, demo.
Machine: Windows 11, Flutter at `C:\Users\USER\develop\flutter`, project in WPS Cloud Files
(synced — keep build/venv folders gitignored). C: has little free space (~5 GB).

## Keywords (obey exactly)
STATUS = phase, done items, blockers, next step · GO = approve plan, start · NEXT = next
item/phase · VERIFY = run all tests/checks, show output (`/verify`) · FIX = fix last error,
explain simply, re-verify · SIMPLE = re-explain very simply · HANDOFF = update PROGRESS.md,
commit, print CONTINUE PROMPT (`/handoff`) · SAVE-TOKENS = short answers until told otherwise.

## Workflow
Setup gate S1–S8, then phases P1–P9 **one at a time**: show plan (plan mode), wait for GO,
build, VERIFY, fix, update PROGRESS.md, commit, then tell owner to /clear and give the
CONTINUE PROMPT. State lives in `PROGRESS.md`.

P1 disease JSON + engine + tests · P2 firmware + safety tests + simulator · P3 twin +
Firebase layout + rules · P4 app shell + dashboard + graphs · P5 Jarvis Tamil conversation
+ tools + call screen · P6 camera + fusion · P7 market + news + profit/loss · P8 community
map + Telegram + weekly summary · P9 hardware checklist, calibration, demo, poster/slides.

CONTINUE PROMPT template:
"Continue Smart Agro. Read CLAUDE.md and PROGRESS.md first. Last completed item: <item>.
Next item: <item>. Re-run the skills visibility test, then continue the checklist. Follow
the keyword rules (STATUS/GO/NEXT/VERIFY/FIX/SIMPLE/HANDOFF)."
