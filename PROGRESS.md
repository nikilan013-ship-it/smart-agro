# Smart Agro — Progress

## Setup Gate
- [x] S1 Environment check — DONE 2026-11-24 (`flutter doctor`: No issues found)
  - OK: Git 2.56.0, Node v26.6.0 / npm 11.18.0, Python 3.14.3, Java 17 (Temurin)
  - OK, added to user PATH (end): Android SDK platform-tools (adb 1.0.41), PlatformIO Core 6.1.19 (penv\Scripts appended last so system Python 3.14 stays default)
  - Flutter 3.50.1 stable (Dart 3.14.0) installed at C:\Users\USER\develop\flutter (sha256 verified)
  - Flutter bin added to top of user PATH (verified)
  - Android toolchain OK: SDK 36.0.0, platform android-37.0, all licenses accepted (new Android CLI replaces sdkmanager)
- [x] S2 Folder + git — DONE 2026-11-24 (git init -b main; .gitignore covers secrets, Flutter, PlatformIO, Python, Node; verified with git check-ignore). Nothing committed yet.
- [x] S3 Skills install — DONE 2026-11-24. Built-in anthropic-skills:* available AND plugins installed (project scope, recorded in .claude/settings.json): marketplace anthropic-agent-skills (anthropics/skills) -> example-skills (has skill-creator) + document-skills (docx/pptx/pdf/xlsx), both enabled, version e4bb5d960d87. Docs read (code.claude.com/docs/en/skills, github.com/anthropics/skills, Apache-2.0). skill-creator = example-skills plugin; docx/pptx/pdf/xlsx = document-skills plugin (marketplace anthropic-agent-skills). These are already available in this desktop session as built-in `anthropic-skills:*`. .claude/skills/ created (with .gitkeep).
  - 2026-11-24 user widened skill rule: vetted 3rd-party plugins allowed (ask first each time). Installed (project scope):
    dart-flutter@dart-flutter 1.0.7 (flutter/agent-plugins, BSD-3; MCP: `dart mcp-server`),
    gemini-skills@gemini-skills 2.8.0 (google-gemini/gemini-skills, Apache-2.0; skills only),
    firebase@firebase 1.1.0 (firebase/agent-skills, Apache-2.0/MIT; MCP: `npx -y firebase-tools@15.32.1 mcp`),
    ui-ux-pro-max@ui-ux-pro-max-skill 2.15.0 (MIT; no hooks).
  - 2026-11-24 owner asked for emilkowalski/skills (MIT, 20 text-only skills, no hooks/scripts). Copied only the 2 that fit a Flutter app into .claude/skills (with LICENSE): break-ui (+CATALOG.md, worst-case data stress test) and emil-design-eng (UI polish). Rest are React web / Expo / Swift / Sonner → not installed. taste-skill (Leonxlnx, MIT) NOT installed: websites only + always-on Stop hook running node.
  - Skipped: wokwi skills (ESP32/ESP-IDF only, needs token), caveman + ponytail (always-on hooks that change answer style), unvetted community Flutter/Arduino skills.
- [x] S4 Skills visibility test — SKILLS OK 2026-11-24: all plugin skills visible in session (example-skills, document-skills, dart-flutter, gemini-skills, firebase, ui-ux-pro-max).
  - MCP servers failed at load: dart-mcp-server (app started before Flutter was on PATH -> restart Claude app), firebase (first-run npx timeout; firebase-tools 15.32.1 now cached). Re-check after app restart.
- [x] S5 Custom skills — DONE 2026-11-24 via skill-creator: .claude/skills/tulsi-disease-engine (+ references/conditions.md, thresholds UNVERIFIED until P1 sources), agro-safety-rules, tamil-voice-style. quick_validate: all "Skill is valid!". Visible in session immediately (SKILLS OK). Tamil text needs native-speaker review. Formal skill evals (with/without-skill runs) not done — optional, costly.
  - 2026-11-24: disease thresholds researched -> docs/SOURCES.md (H/M/L confidence) + conditions.md updated. Note: TNAU says harvest at full bloom (90 d, then every 75 d) vs spec "pre-flowering".
  - Skill evals (slim, sonnet, 1 run each): with skills 18/18, without 12/18. Biggest win: pump safety (baseline allowed 300 s runs, no duplicate/stale command checks).
  - Voice research: best free natural Tamil = Gemini 3.8 Flash TTS (free tier, Tamil supported, model id gemini-3.8-flash-tts, v1beta, WAV out); offline fallback = flutter_tts (Android on-device); optional open-source = AI4Bharat IndicF5 / Indic Parler-TTS (heavy, PC-only, for pre-made clips). Test needs Gemini key (S7).
  - AI4Bharat try (user chose): PC = i5-8250U, 16 GB RAM, no GPU, only 5.5 GB free on C:. Both models gated on Hugging Face (user must sign up, accept terms, run `hf auth login` themselves). IndicF5: MIT, 0.4B (~1.6 GB), needs reference clip + Python 3.10. Indic Parler-TTS: Apache-2.0, 0.9B (~3.6 GB), speaker "Jaya" for Tamil. -> DROPPED by user 2026-11-24.
  - DECISION (voice): Gemini TTS (`gemini-3.8-flash-tts`, free tier) for online Jarvis voice; flutter_tts (Android on-device ta-IN) as offline fallback. Verify model ID + free limits again in P5. First sample test after S7 (Gemini key).
- [x] S6 Project memory — DONE 2026-11-24: CLAUDE.md (incl. Jarvis-must-converse rule, ESP8266-first), .claude/commands verify/handoff/phase, docs/SOURCES.md. Hooks DEFERRED: add `pio test` hook in P2 (when firmware/ exists) and `flutter analyze` hook in P4 (when app/ exists) — check hooks docs then.
  - MCP recheck after restart: firebase OK; dart-mcp-server timed out on first start (recheck in P4).
- [x] S7 Accounts checklist + .example files — DONE 2026-11-24: docs/ACCOUNTS.md (Firebase, Gemini, data.gov.in, Telegram), .env.example, firmware/include/secrets.h.example; git check-ignore confirms real files ignored. Decision: app uses Firebase AI Logic (no Gemini key in app).
  - OWNER TODO (at home): create accounts, fill .env + secrets.h, say "keys added". Needed before P3 live tests (P1/P2 can run without keys).
  - Unverified (data.gov.in blocked to fetch): Agmarknet resource ID + whether tulsi is listed → check in P7.
- [x] S8 Setup report + P1 plan — DONE 2026-11-24. P1 plan shown; WAITING FOR GO.
  - P1 deps checked: pytest 9.2.0 (MIT, py>=3.10), jsonschema 4.26.0 (MIT), dart test 1.33.0 (BSD-3, dart.dev, sdk ^3.11), lints 6.1.0. Tooling: uv 0.13.5, Python 3.12.10, Dart 3.14.0.
  - Python venv will live OUTSIDE the synced folder (UV_PROJECT_ENVIRONMENT under %LOCALAPPDATA%\smart-agro).

## Open items (carry forward)
- DONE 2026-11-24: device user created in Firebase Auth from file credentials (signUp), device login test OK; random SETUP_AP_PASSWORD (tulsi-xxxx-xxxx) added to secrets.h by Claude (owner reads it there); real-secrets build SUCCESS. Keys ready for P3.
- Still OWNER: Gemini/data.gov.in/Telegram keys only when P5/P7/P8 need them (Firebase done).
- OWNER: Tamil text review — owner is a native Tamil speaker and will review it.
- DONE: old Flutter zip deleted (C: 9.1 GB free).
- Hooks: flutter analyze hook in P4 (pio test hook DONE in P2).
- dart-mcp-server + firebase MCP both connected 2026-11-24 (P2 session) → recheck in P4.
- DONE P3: firmware HTTPS now checks Google root CAs; rules match device paths (tested).
- P4: app reads readings with orderBy t + startAt (never whole history); app owner user must be added to members (firebase-setup style).
- MCP `21st` is user-scope (all projects, https://21st.dev/api/mcp) → kept (may serve other projects), NOT used in Smart Agro (owner OK'd Claude's choice).
- firebase MCP server timed out at start (2026-11-24); CLI via npx works.
- HARDWARE 2026-11-24: NodeMCU 1.0 (ESP-12E, CH340 on COM8) flashed; Wi-Fi changed via setup hotspot (worked); signs in over verified HTTPS; DHT11 on D4 (owner's sensor; setting SMART_AGRO_DHT_TYPE in board_pins.h) → readings reach Firebase latest + history (checked). DHT11 caps ~90 % RH → fungal alerts may not fire; DHT22 recommended for exhibition.
- DONE 2026-11-24: soil calibration on owner's capacitive sensor (3.3 V): dry 803 / wet 313 (kDefaultSoilCal); firmware logs `[soil] raw N` to serial only. DONE 2026-11-24: relay active-LOW confirmed (no click at boot); real-board pump safety: 5 s run → OFF after 5297 ms, 2nd cmd → refused:cooldown 553 s (twin/tools/send_test_pump.py).
- HARDWARE 2026-11-24 relay: board's VIN gives no USB 5 V (CH340 board) → relay VCC on the **VV** pin (USB 5 V). LOW-trigger 5 V relay stayed ON with 3.3 V HIGH → firmware RELAY_OFF_RELEASES_PIN (OFF = pin released/input, ON = drive LOW); boot/reset/loose wire = OFF. Verified: SW LED off at boot, 5 s test on then off. NOTE (open): cooldown resets on reboot (RAM only) — persist last-run time in P9 (each run still max 20 s; Firebase allows 1 cmd/30 s).
- OWNER 2026-11-24: rain sensor (D5) is for "is it raining or not" → app/Jarvis show it as Rain yes/no (field stays leaf_wet for now; rename only with owner OK).
- Harvest timing conflict (TNAU full bloom vs spec pre-flowering) → show both in P7.
- Holy-basil susceptibility to downy mildew unconfirmed → say so in app.
- data.gov.in resource ID + tulsi availability unverified → P7.

- 2026-11-25 owner: live data faster. Firmware now PUTs `latest` every **2 s** (DHT minimum) and still POSTs history every 60 s (branch fw-live-2s). Pump code untouched; 100 ms Ticker guard keeps pump OFF timing independent of HTTPS. pio 28/28, build RAM 43.6 % / Flash 45.9 %, SIM OK, full /verify green. Real-board 2 s timing UNTESTED until owner re-uploads (each BearSSL request ~1–2 s, so real rate may be ~2–4 s).
**Next item (paused 2026-11-25 ~16:30, resume 8-9 pm; exhibition 2026-11-27): media — (1) owner puts a real leaf photo at Downloads/tulsi-leaf.jpg; (2) capture screens: serve scratchpad/showcase (build: flutter build web --profile --dart-define=FIXTURE=showcase) and run scratchpad/media/capture.mjs (puppeteer-core + Edge); (3) posters (HTML -> PNG/PDF); (4) PPT update (pptx skill, new names/features); (5) judges' feature guide file; (6) website walkthrough video with UI sounds (+ narration). Also: upload firmware (rain hint) when the board is plugged in (COM8). Market prices need the owner's data.gov.in key in .env (Google News RSS not allowed for apps).**

Done 2026-11-25 (afternoon): assistant renamed மூலிகை நண்பன் (app stays Smart Agro); plant dropdown, 4 herbs with TNAU care facts (none for karpooravalli); Diseases screen; one dark colour kInk; important (> 60 %) = call, smaller = notification with own chime (flutter_local_notifications 23.0.4, compileSdk 37); camera shrinks photo, retries, shows error detail; weather forecast (Open-Meteo) + district setting + get_forecast; rain_hint rule (deployed) + firmware skips auto-watering when rain >= 70 % (NOT yet uploaded); automatic watering firmware uploaded earlier; unslop polish; speech (English, docs/SPEECH_SCRIPT.md); showcase dev mode (lib/src/dev/showcase_app.dart). Tests: app 522, firmware 38, rules 65, twin 128.
- OWNER TODO before/while P4b: (1) Firebase console → AI Logic → Get started → Gemini Developer API; (2) phone with USB debugging for the App Check debug token (AI Logic enforces App Check since 2026-11-02 → 403 without it); (3) upload fw-live-2s firmware: `pio run -e nodemcuv2 -t upload --upload-port COM8`, check app updates every ~2–4 s; (4) install Smart-Agro.apk and log in (owner-test account in .env).
- Later owner keys: Telegram bot token + chat id (P8), data.gov.in key (P7). Real push "call" alerts need a sender; Spark has no Cloud Functions → design choice in P5.
- Tool notes: NDK 28.2 installed via `android sdk install` (sdkmanager.bat breaks on ';'); release APK: `flutter build apk --release` → copy to Smart-Agro.apk (gitignored). Dev data toggle: `flutter run --dart-define=FIXTURE=worst`.

## Phases
- [x] P1 Disease JSON + rule engine + tests — DONE 2026-11-24 (branch p1-disease-engine)
  - shared/: ENGINE_SPEC.md, disease_rules.json (12 rules + built-in sensor_fault), schema, test vectors (44 evaluate + 6 scenario cases).
  - twin/: Python engine, deterministic scenarios, 100 pytest tests PASS. Venv: %LOCALAPPDATA%\smart-agro\twin-venv (uv, Python 3.12.10).
  - packages/agro_engine: Dart port, dart analyze clean, 57 tests PASS incl. Python↔Dart parity. Mutation check (>= → >) caught by 22 tests.
  - scripts/test-twin.ps1, scripts/test-engine-dart.ps1; /verify updated.
  - Rule tweak during P1: spider mites need dry air (medium 3) so warm weather alone gives no alert.
- [x] P2 Firmware + safety tests + simulator files — DONE 2026-11-24 (branch p2-firmware)
  - Deps (PlatformIO registry): espressif8266 4.2.1 (Apache-2.0), native 1.2.1 (Apache-2.0), DHT sensor library 1.4.7 (MIT), Adafruit Unified Sensor 1.1.15 (Apache-2.0), ArduinoJson 7.4.3 (MIT), Unity 2.6.1 (MIT). Optional esp32 8.0.0 (not downloaded).
  - Installed WinLibs GCC 16.2.0 (winget BrechtSanders.WinLibs.POSIX.UCRT, hash verified) for PC tests; on user PATH after app restart.
  - firmware/: lib/pump_logic (+ safety_config.h: 20 s / 10 min / 60 s stale), lib/sensor_logic (NaN-safe, soil %, wet-spell hours), src/main.cpp (Auth REST sign-in + refresh, RTDB REST, 100 ms Ticker backstop, Wi-Fi loss → OFF, last-id seed before commands).
  - `pio test -e native`: 20/20 PASS (12 pump incl. all 9 required + 8 sensor). Mutation check: breaking >= limits → 6 tests fail.
  - `pio run -e nodemcuv2`: SUCCESS, RAM 37.1 %, Flash 38.9 % (built with fake secrets).
  - Wokwi does NOT support ESP8266 → PC simulator scripts/sim-firmware.ps1 (healthy, drought, fungal_risk, sensor_fault, wifi_drop): SIM OK. Optional ESP32 Wokwi files in firmware/sim/wokwi (untested, needs ~1.5 GB toolchain + free Wokwi account).
  - Build dirs moved out of synced folder (%LOCALAPPDATA%\smart-agro\pio).
  - Hook added: PostToolUse Edit|Write on firmware lib/src/test → scripts/hook-pio-test.sh runs `pio test -e native` (verified it fires).
  - docs/HARDWARE.md: wiring, Firebase device paths, commands, gaps.
- [x] P2b Wi-Fi setup hotspot (owner request) — DONE 2026-11-24 (branch p2b-wifi-setup)
  - Hold FLASH 3 s or 2 min offline → AP "SmartAgro-Setup" (password SETUP_AP_PASSWORD in secrets.h) → http://192.168.4.1 → try new Wi-Fi 20 s → save to LittleFS + restart, else keep old. Forget button. Pump OFF while open; closes after 5 min idle.
  - No new libraries (ESP8266 core WebServer/DNSServer/LittleFS). Flash layout pinned: eagle.flash.4m1m.ld.
  - lib/wifi_config: validation, saved-vs-default choice, trigger timing, HTML escaping (Wi-Fi names are untrusted) — 8 tests. Total native: 28/28 PASS.
  - Build (fake secrets): RAM 40.2 %, Flash 45.1 %. Portal itself untested until real board (checklist in docs/HARDWARE.md).
  - Keys check 2026-11-24: .env + secrets.h filled; Gemini key works (HTTP 200, new "AQ." key style); Firebase key/URL consistent; DEVICE_EMAIL still example → device login INVALID_LOGIN_CREDENTIALS (owner fixing).
- [x] P3 Digital twin + Firebase layout + security rules — DONE 2026-11-24 (branch p3-twin-firebase, merged)
  - shared/FIREBASE_LAYOUT.md (tree, who-can-write table, record shapes, Spark budget), database.rules.json, firebase.json (emulators auth 9099 / database 9000).
  - Roles via devices/{id}/members/{uid} = "device"|"owner" (only CLI/console can set). Device: latest/readings (append-only)/pump_result. Owner: pump_cmd (1–20 whole s, server-time stamp, by = own uid, max 1 per 30 s). users/{uid} private. Everything else closed.
  - twin: smart_agro/rtdb_rest.py (stdlib only, no new deps), smart_agro/virtual_device.py (virtual board; pump logic copy of firmware, constants cross-checked by test), tools/firebase_live.py.
  - Tests: offline 128 pass (incl. 27 new: pump twin + layout/firmware agreement); emulator rules 54/54 pass (scripts/test-rules.ps1, pretend project demo-smart-agro). Mutation check: allowing 300 s → 2 tests fail.
  - Found: firebase-tools 15.37.0 (MIT) needs **Java 21** (docs page still says 11) → portable Temurin 21.0.13.1 JRE (GPLv2+CE, SHA-256 verified) in %LOCALAPPDATA%\smart-agro\jre21, used only by test-rules.ps1. Java 17 unchanged for Flutter.
  - Emulator gotcha: rules load for namespace `<project>-default-rtdb`, not `<project>`.
  - Firmware TLS: setInsecure() removed → Google GTS Root R1 + R4 (pki.goog, fingerprints checked, valid to 2036); all 3 hosts verified with openssl (code 0). HTTPS waits for NTP clock. Build RAM 43.5 %, Flash 45.9 %; native 28/28 PASS. Real-board HTTPS untested until hardware.
  - docs/HARDWARE_START.md: owner's step-by-step hardware list (upload, each sensor, relay, pump).
  - LIVE: owner did `firebase login`; scripts/firebase-setup.ps1 → test owner user (pw in .env), members set, rules deployed to smart-agro-10ae4-default-rtdb, live checks 8/8 PASS (exit 0).
  - Fixes during live run: device email @example.test is the REAL device login (check now only flags `your-` placeholders); Node 26 crashes on exit after a successful deploy (libuv async.c assertion) → script trusts the "Deploy complete!" line.
- [x] HW Real-board bring-up (owner, guided) — DONE 2026-11-24 (branches hw-*, merged). Checklist docs/OWNER_TODO.md B1–B7 all ticked.
  - Board: NodeMCU 1.0 ESP-12E, CH340, COM8. Upload: `pio run -e nodemcuv2 -t upload --upload-port COM8`.
  - DHT11 (owner's sensor) on D4 via SMART_AGRO_DHT_TYPE; soil cal dry 803 / wet 313; rain DO on D5; relay VCC on **VV** (VIN gives no 5 V), OFF = pin released.
  - Proven live: readings in Firebase latest + history; pump 5 s with water → done; 2nd cmd → refused:cooldown; Wi-Fi setup hotspot works (B7 pass).
  - Tools: twin/tools/send_test_pump.py N (one test command as test owner).
- [ ] P4 (P4a done, P4b open) App shell + dashboard + history graphs + AI "quick report" (owner 2026-11-24: Gemini analyses 24 h/7 d data + risks → short Tamil report, numbers from data only). Split by owner: P4a then P4b.
  - [x] P4a App shell + dashboard + graphs — 2026-11-24 (branch p4a-app-shell). Pump button NOT added (owner chose GO P4a; pump control waits for Jarvis P5).
    - app/ (Flutter 3.50.1, Android only, org com.smartagro, package com.smartagro.smart_agro). Deps: firebase_core 5.2.0, firebase_auth 7.1.0, firebase_database 13.1.0 (BSD-3), fl_chart 1.3.1 (MIT), material_ui (flutter.dev, BSD-3; Flutter 3.50 template — has its own GlobalMaterialLocalizations incl. Tamil, so no flutter_localizations), agro_engine (path).
    - Firebase Android app registered in owner's project by scripts/app_firebase_config.py → writes app/lib/firebase_options.dart (gitignored; rerun on fresh checkout). No google-services plugin needed.
    - Screens: login (owner email/password), bottom tabs Home/Jarvis/Camera/Market/More (others "coming soon Pn"), More = language switch (Tamil default) + sign out.
    - Dashboard: live latest (temp, humidity, soil, Rain yes/no, pump on/off + last pump_result), "Live · N min ago" / "Board not sending" (>180 s), risk alerts from shared rules (asset copy; test checks identical) with "risk alert, not diagnosis", 24 h (15-min avg) / 7 d (hourly avg) graphs with gaps, min/avg/max + rain hours. Reads readings only by time range (72 h at start, 7 d only when picked).
    - Tests: flutter test 19/19 PASS (data/stats/NaN-safe/6 engine scenarios = P1 results; 4 widget tests with fake repo). Mutation (stale > → >=) caught. flutter analyze clean.
    - Hook: PostToolUse → scripts/hook-flutter-analyze.sh (dart analyze on app/lib|test edits), tested by hand.
    - UI redesign (owner asked "/taste" → not installed; used ui-ux-pro-max design system "Organic Biophilic"): theme tokens in app/lib/src/ui/theme.dart (green #15803D, gold #A16207, bg #F0FDF4, 20 px cards, light + dark follow phone). Font = Android system (Roboto + Noto Sans Tamil; Fira from the skill has no Tamil). Hero header (plant, live pill, risk summary), tinted stat tiles, pump chip, risk cards with level text chip (not colour only), curved gradient chart + tooltips, polished login + "coming soon" pages + More/settings.
    - Small-phone test (360 dp, Tamil, dark) caught 2 text overflows → fixed. flutter test 20/20 PASS, analyze clean. Analyze hook fired live during edits (works).
    - Android: label "Smart Agro", INTERNET permission added (release manifest lacked it), adaptive leaf icon (vector, Material "eco" Apache-2.0; old Android <8 keeps Flutter PNG). NDK 28.2.13676358 installed via `android sdk install` (sdkmanager.bat breaks on ';'); C: ~6.5 GB free after.
    - Design review with frontend-design (Anthropic) 2026-11-24: removed "AI-made" tells (identical rounded card kit, gradient hero, Tailwind stock greens, middle-dot meta text, repeated "no risk"). New: subject palette (leaf #2E6B3F, band #1E4A2B, paper #F2F5F0, turmeric #B8860B, soil, sky), one bold element = flat leaf band with a pulli-kolam lattice (KolamPainter) + plain Tamil plant sentence; readings + pump in one divided instrument panel; light tabular numbers; quiet risk line. Login uses the same band. Tests 20/20, analyze clean. taste-skill checked and NOT installed (websites only, always-on Stop hook).
    - break-ui audit (2026-11-24): fixtures in app/lib/src/dev/fixtures.dart (demo/worst/empty/one/week, enter via SensorRepo), dev-only toggle `flutter run --dart-define=FIXTURE=worst` (ignored in release), regression test test/break_ui_test.dart (5 fixtures x 320dp/200%/ta/dark + en + 412dp, shell tabs, login). Fixed: pump row + risk title overflow at 200% Tamil, stale board showed pump ON (now "last known", dimmed, pump unknown), "4320 min" -> "3 days", raw pump codes -> words, "sensor problem" before first data -> "waiting", single reading invisible on chart -> dot, risk engine re-ran on every rebuild -> cached. Decision kept: advice is Tamil-only in English mode (rules have no advice_en; add in P5).
    - unslop (heydamir, CC-BY-4.0; text files only copied to .claude/skills/unslop, scripts not installed) polish mode: 4 px spacing grid, icons muted + one outlined set, no 700 weights, status pills -> dot + text, muted tabular chart axes, no trailing periods on one-line labels, login error now says no-internet / too-many-tries instead of always "check password". Tests 41/41, analyze clean.
    - Release APK signed with the DEBUG key (Flutter template) — fine for side-loading at the exhibition; real signing key only if Play Store later.
    - NOT yet tested on the owner's phone (needs USB debugging). AI report = P4b (needs App Check debug token + AI Logic enabled in console).
- [~] P5+P6 EXHIBITION CUT — 2026-11-25 night (branch p5-jarvis-camera). Owner said GO for "Jarvis + disease finder, exhibition cut"; skipped: call screen/FCM, Gemini TTS voice, market, map, Telegram.
  - Shared brain: shared/jarvis/system_prompt.md + tools.json (app assets are copies; test checks identical). Tools: get_sensor_data, get_disease_risks, get_disease_info (Tamil stem matching), get_history, get_market_advice/get_forecast (honest "not connected"), start_pump (only asks for confirmation).
  - app/lib/src/ai: llm.dart (Firebase AI Logic, models gemini-3.8-flash -> gemini-3.5-flash-lite fallback; 3.8 gave 503 busy once), jarvis.dart (own tool loop, multi-turn, number guard re-asks once, digits-only rule, any error -> offline answer), offline_jarvis.dart (fixed Tamil/English answers from data), disease_finder.dart (Laplacian blur check, Gemini vision JSON, issue must be in rules list, cure text from rules, sensor fusion +0.1/+0.15 capped 0.95), voice.dart (speech_to_text ta_IN, flutter_tts ta-IN; mic off while speaking, reopens after).
  - Screens: Jarvis tab (suggestions, mic, typing, auto-listen, pump confirm dialog -> pump_cmd {id uuid, seconds, server ts, source jarvis, by uid} -> speaks board result), Camera tab (photo/gallery, result card, spoken Tamil).
  - Deps (pub.dev, checked 2026-11-25): firebase_ai 5.2.0 (Apache-2.0), firebase_app_check 0.5.2 (BSD-3), speech_to_text 7.5.0 (BSD-3), flutter_tts 4.2.5 (MIT), image_picker 1.2.4 (Apache/BSD), image 4.13.1 (MIT), uuid 4.6.0 (MIT). Manifest: RECORD_AUDIO + queries (RecognitionService, TTS_SERVICE, IMAGE_CAPTURE).
  - App Check: AndroidDebugProvider with FIXED token from .env APP_CHECK_DEBUG_TOKEN -> generated gitignored app/lib/app_check_token.dart (scripts/app_check_token.py). Owner enabled AI Logic (Gemini Developer API) 2026-11-25; App Check registration/debug token: owner to confirm at 6 am (docs/OWNER_6AM.md). Debug SHA-256 of signing key in OWNER_6AM.md.
  - Tests: app 73/73 (23 AI unit + 8 AI screen incl. break-ui 320dp/200%/ta/dark), analyze clean. break-ui found + fixed: Jarvis bottom panel overflow on small phones (now capped 45 % + scroll, info rows scroll with chat).
  - REAL Gemini Tamil Q&A (twin/tools/jarvis_qa.py, 16 cases, shared/jarvis/qa_set.json): run 1 = 13/16 (all right tools, 0 invented numbers; 3 "fails" were correct answers with numbers written as Tamil WORDS) -> prompt now requires digits + app guard hasNumberWords() re-asks. Run 2 in progress at commit time.
  - NOT verified on a real phone yet (mic, Tamil TTS voice, camera, live Gemini via App Check).
  - Tamil text (Jarvis offline answers, camera, strings) NEEDS native review.
- Exhibition kit 2026-11-25: docs/SPEECH_SCRIPT.md (IKS topic, Nikilan + Srikkash, ~2.5 min), docs/Smart-Agro-Exhibition.pptx (12 slides, validated + rendered QA), docs/circuit/Smart-Agro-Circuit.png/.svg (real wiring, make_circuit.py), video docs/Smart-Agro-Video.mp4 (3:04, Gemini TTS narration; spoken style-instruction trimmed from all 12 clips, slide 4 'every two seconds' spliced out, each cut checked by Gemini transcription).
- Gemini reliability (owner asked about OpenRouter 2026-11-25; declined: a key in the APK is extractable + project rule). Instead: models gemini-3.5-flash-lite (proven on Q&A) -> gemini-3.8-flash -> gemini-4-hydrogen (all "billing not required"), ModelRotation skips a failed model for 5 min, all fail -> offline answers. English questions tagged "[Reply in English]" (Gemini once answered Tamil). Real-Gemini Q&A: run 2 = 14/16, both fixed, re-run of the 4 affected = 4/4.
- MEASURED on the real board 2026-11-25 02:15 (Firebase latest read 6x as test owner): live updates every 6-10 s (gaps 10, 7, 6 s), not the 2 s setting (each BearSSL request ~1-3 s + pump poll). Speech, deck and video changed to "every few seconds". Possible later fix: TLS session reuse (firmware). Temp read 34 C at 2 am -> DHT11 likely warmed by board/PC: move sensor away before the demo.
- Auto-connect (owner 2026-11-25): app start + every resume -> warmUp() pings models in order (no tools, 4 tokens, 10 s timeout); first answer = preferred model, used first afterwards ("stick with what works"); chat timeout 20 s, vision 40 s -> next model; Jarvis header shows "Gemini AI connected (model)". Tests 88/88.
- [x] P4b AI quick report (2026-11-25 night): "AI அறிக்கை" button on Home → fresh Jarvis, same tools/number guard/offline fallback, speak button. Tests added.
- [~] P7 exhibition cut (2026-11-25 night): Market tab = owner-entered local price (no made-up prices), profit/loss + break-even + what-if slider (-50..+50 %), TNAU harvest planner (90 d, then every 75 d; full-bloom vs pre-flowering note). lib/src/market/market_calc.dart pure + 8 tests; screen tests incl. break-ui (fixed money overflow at 200 %). Live mandi prices/news still TODO (data.gov.in key).
- [~] P8 exhibition cut (2026-11-25 night): Community map (More → Community) with flutter_map 8.3.2 (BSD-3) + latlong2 0.10.1 (Apache-2.0), OpenStreetMap tiles (userAgent com.smartagro.smart_agro, attribution label), 5 SAMPLE growers clearly labelled. break-ui fixed attribution overflow. Weekly Tamil summary DONE 2026-11-25 (AI report sheet → 'இந்த வார சுருக்கம்'; get_history now 1-168 h, hub caches 7 days, risk rules still use last 72 h; widget test added, app 91/91). Telegram bot (needs owner token) still TODO.
- [ ] P5 rest: call screen + push alerts (needs a sender; Spark has no Functions), Gemini TTS voice in app, Tamil Q&A set extension (must answer owner's free questions correctly from tool data; multi-turn; Tamil Q&A test set)
- [ ] P6 Camera detection + sensor fusion
- [ ] P7 Market + news + profit/loss
- [ ] P8 Community map + Telegram + weekly summary
- [ ] P9 Hardware checklist + calibration + demo + poster/slides/report
