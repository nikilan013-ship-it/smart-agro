
# 🌱 Smart Agro — Smart Tulsi Monitoring & Jarvis Assistant

<p align="center">
  <strong>An integrated smart-agriculture prototype combining an ESP8266 sensor node, a Flutter app, Firebase, rule-based plant-health monitoring, and a conversational AI assistant.</strong>
</p>

<p align="center">
  <em>Monitor your Tulsi plant. Understand its condition. Get practical guidance in Tamil or English.</em>
</p>

<p align="center">
  <img src="docs/media/readme/01-home.png" width="23%" alt="Home screen with sensor readings">
  <img src="docs/media/readme/08-assistant-answer.png" width="23%" alt="The Jarvis assistant answering a question">
  <img src="docs/media/readme/10-camera-result.png" width="23%" alt="Result of a leaf photo check">
  <img src="docs/media/readme/12-market.png" width="23%" alt="Market price and profit screen">
</p>

---

## Contents

- [Overview](#-overview)
- [Features](#-features)
- [System architecture](#-system-architecture)
- [Hardware](#-hardware)
- [Technology stack](#-technology-stack)
- [Repository structure](#-repository-structure)
- [Prerequisites](#-prerequisites)
- [Configuration](#-configuration)
- [Run the Flutter app](#-run-the-flutter-app)
- [Build and upload firmware](#-build-and-upload-firmware)
- [Run the digital twin and tests](#-run-the-digital-twin-and-tests)
- [Firebase data model](#-firebase-data-model)
- [Safety](#-safety)
- [Current scope and known limitations](#-current-scope-and-known-limitations)
- [Documentation](#-documentation)
- [Questions and problems](#-questions-and-problems)
- [License](#-license)

## 🌿 Overview

Smart Agro is a Tulsi-focused smart agriculture prototype. It combines physical sensors and a controllable low-voltage watering system with a mobile application and a shared plant-health rules engine.

The project is made up of four connected parts:

1. **Embedded device** — an ESP8266 NodeMCU reads environmental and soil-related sensors, reports readings to Firebase Realtime Database, and controls a pump through a relay.
2. **Flutter application** — provides the plant dashboard, sensor history, Jarvis assistant, camera-based disease checking, market/profit tools, and additional plant information screens.
3. **Plant-health engine** — evaluates sensor readings against a shared JSON ruleset. The Python digital twin and Dart package implement matching rule-engine behaviour for repeatable tests.
4. **Firebase backend** — provides email/password authentication, Realtime Database storage, access rules, and Firebase AI Logic integration for the app's Gemini-powered assistant.

This repository snapshot is the `p5-jarvis-camera` development branch. Some screens and supporting modules are implemented as exhibition/prototype features; integrations explicitly marked as pending below should not be assumed to be live.

## ✨ Features

### Mobile application

- **Tamil-first interface:** Tamil is the default language, with an English option.
- **Plant dashboard:** displays the latest available sensor readings, plant status/risk information, pump state, and historical charts.
- **Jarvis assistant:** text and speech input, spoken responses, multi-turn interaction, and tool access to sensor data, disease risks, disease information, and history.
- **Offline Jarvis fallback:** fixed data-grounded responses are available when the online AI service cannot be reached.
- **Camera disease check:** take a photo or select one from the gallery; the app checks the image and returns a structured result with guidance and spoken output. Sensor information can contribute to the result.
- **AI quick report:** generates a short plant-status report from available readings and risk information; a weekly summary flow is also present.
- **Disease information:** presents the Tulsi conditions represented in the shared disease rules and related traditional-care tips.
- **Market and harvest tools:** local-price entry, profit/loss and break-even calculations, what-if price adjustment, and a Tulsi harvest planner. Live mandi-price synchronization is a separate optional integration and is not configured by default.
- **Community map prototype:** includes sample grower locations, labelled as samples.
- **Weather integration:** uses Open-Meteo forecast data; forecast information can be sent to the device as a rain hint.
- **Notifications and scheduled interactions:** notification, call-schedule, and related modules are present; some outbound alert delivery integrations remain pending.

### Device and firmware

- Reads temperature/humidity, soil moisture, and a rain/leaf-wetness signal.
- Publishes a latest sensor record and periodic history records to Firebase.
- Receives authenticated pump commands from the app/Jarvis.
- Supports an on-device Wi-Fi setup access point so network credentials can be changed without reflashing.
- Includes automatic-watering logic and rain-hint handling.
- Uses pump run-time, cooldown, stale-command, and network-loss protections.

### Engineering and verification

- Shared disease rules, JSON schema, and test vectors.
- Python digital twin for repeatable device/plant scenarios.
- Dart implementation of the same disease-risk engine for the Flutter app.
- Native firmware tests for sensor and pump-control logic.
- Flutter widget/unit tests and Python tests.

## 🧩 System architecture

```text
┌─────────────────────────────┐
│  Sensors + relay + pump     │
│  ESP8266 NodeMCU firmware   │
└──────────────┬──────────────┘
               │ HTTPS / Firebase Auth + RTDB
               ▼
┌─────────────────────────────┐
│   Firebase Realtime Database│
│   readings / commands / data│
└──────────────┬──────────────┘
               │
       ┌───────┴────────┐
       ▼                ▼
┌──────────────┐  ┌──────────────────┐
│ Flutter app  │  │ Python digital   │
│ Android/Web  │  │ twin + test tools│
└──────┬───────┘  └──────────────────┘
       │
       ├── Shared Dart disease engine
       ├── Firebase AI Logic / Gemini
       ├── Camera + image analysis
       ├── Speech input / text-to-speech
       └── Weather and market modules
```

The Flutter app uses Firebase AI Logic; the Gemini API key in `.env` is intended for PC-side tools/tests and is not embedded in the mobile application.

## 🔌 Hardware

The documented real-board configuration uses an **ESP8266 NodeMCU v2**.

| Component | NodeMCU connection | Purpose |
|---|---|---|
| DHT sensor (configured as DHT11 in firmware) | D4 / GPIO2 | Temperature and humidity |
| Capacitive soil-moisture sensor | A0 | Soil-moisture reading |
| Rain sensor module digital output | D5 / GPIO14 | Leaf-wetness / wet indication |
| Relay module input | D1 / GPIO5 | Low-voltage pump control |
| Pump | Relay COM/NO | Watering output using a separate low-voltage DC supply |

**Important:** wiring and board variants matter. Read [`docs/HARDWARE.md`](docs/HARDWARE.md) and [`docs/HARDWARE_START.md`](docs/HARDWARE_START.md) before connecting hardware. The pin map and DHT model are defined in `firmware/include/board_pins.h`.

## 🛠 Technology stack

| Area | Technologies / components |
|---|---|
| Mobile application | Flutter, Dart, Material-based UI |
| Authentication and backend | Firebase Authentication, Firebase Realtime Database |
| AI assistant | Firebase AI Logic, Gemini model fallback/rotation logic |
| Camera | Flutter `image_picker`, image processing, Gemini vision analysis |
| Speech | `speech_to_text`, `flutter_tts` |
| Charts and maps | `fl_chart`, `flutter_map`, `latlong2` |
| Embedded firmware | C++, Arduino framework, PlatformIO, ESP8266 Arduino core |
| Device libraries | Adafruit DHT sensor library, Adafruit Unified Sensor, ArduinoJson |
| Shared rules engine | JSON rules, Dart package (`agro_engine`), Python implementation |
| Digital twin and tests | Python 3.12+, pytest, jsonschema |
| Weather | Open-Meteo forecast service |
| Optional market data | data.gov.in / Agmarknet sync script |

Versions pinned in the project include the Flutter dependencies in [`app/pubspec.yaml`](app/pubspec.yaml) and firmware platform/dependencies in [`firmware/platformio.ini`](firmware/platformio.ini).

## 📁 Repository structure

```text
smart-agro/
├── app/                       # Flutter application
│   ├── assets/                # Disease rules and Jarvis prompt/tool definitions
│   ├── lib/
│   │   ├── src/ai/            # Jarvis, LLM, voice, disease finder, alerts
│   │   ├── src/data/          # Sensors, plant data, risk, weather, market
│   │   ├── src/market/        # Market calculations
│   │   └── src/ui/            # App screens and widgets
│   └── test/                  # Flutter tests
├── firmware/                  # ESP8266 firmware and native tests
│   ├── include/               # Pin map, TLS roots, secrets example
│   ├── src/                   # Device firmware and Wi-Fi setup portal
│   └── sim/                   # Firmware simulation assets
├── packages/agro_engine/      # Dart disease-risk engine
├── twin/                      # Python digital twin and test suite
│   ├── smart_agro/             # Engine, scenarios, virtual device, RTDB helpers
│   ├── tests/                  # Python tests
│   └── tools/                  # Live checks and Jarvis QA utilities
├── shared/                    # Shared rules, schemas, vectors, Jarvis definitions
├── docs/                      # Hardware, Firebase, sources, exhibition guides
├── scripts/                   # Setup, tests, market sync, build helpers
├── .env.example               # PC-side configuration template
├── database.rules.json        # Firebase Realtime Database security rules
├── firebase.json              # Firebase emulator/hosting configuration
├── PROGRESS.md                # Development status and phase notes
└── README.md
```

## 💻 Prerequisites

Install the tools relevant to the part you want to work on:

- **Flutter app:** Flutter SDK compatible with `app/pubspec.yaml` (Dart SDK constraint `^3.14.0`), Android SDK for Android builds.
- **Firmware:** PlatformIO Core, a supported C++ toolchain, and an ESP8266 NodeMCU v2 board for hardware flashing.
- **Digital twin:** Python 3.12 or later and `uv` (or a compatible Python environment with the declared development dependencies).
- **Backend:** a Firebase project with Authentication and Realtime Database configured.

A physical board is not required to run the Flutter tests, Python tests, or native firmware logic tests.

## 🔐 Configuration

Never commit API keys, passwords, tokens, private signing files, or generated Firebase configuration.

### 1. Create local configuration files

From the repository root (PowerShell):

```powershell
Copy-Item .env.example .env
Copy-Item firmware\include\secrets.h.example firmware\include\secrets.h
```

Fill the placeholders locally. Both `.env` and `firmware/include/secrets.h` are gitignored.

### 2. Firebase project

Create a Firebase project and enable:

- Email/Password sign-in in Firebase Authentication.
- Realtime Database.
- Firebase AI Logic / Gemini Developer API for online Jarvis and image analysis.
- App Check for the app's AI requests.

Create separate Firebase Authentication users for the device and the app owner. Configure the Realtime Database URL, project ID, API key, and device ID in the local configuration files. The documented setup uses the `asia-southeast1` Realtime Database region, but use the URL belonging to your own project.

Review [`docs/ACCOUNTS.md`](docs/ACCOUNTS.md), [`shared/FIREBASE_LAYOUT.md`](shared/FIREBASE_LAYOUT.md), and [`database.rules.json`](database.rules.json). Then run the project setup helper from an authenticated Firebase CLI session:

```powershell
npx firebase-tools@15.37.0 login
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/firebase-setup.ps1
```

The Flutter app uses generated, gitignored configuration files. Generate them using the repository scripts:

```bash
python scripts/app_firebase_config.py
python scripts/app_check_token.py
```

Follow the prompts/output of those scripts and the account guide. Do not paste secrets into source files or commit generated files. For web builds, configure a public reCAPTCHA v3 site key at build time using `RECAPTCHA_SITE_KEY` if App Check is required for web AI access.

### 3. Device configuration

Set the Wi-Fi network, Firebase credentials, device account, device ID, and setup-hotspot password in `firmware/include/secrets.h`. The ESP8266 supports **2.4 GHz Wi-Fi**, not 5 GHz.

### 4. Optional integrations

- **Market synchronization:** set `DATA_GOV_IN_API_KEY` and the Firebase/owner credentials in `.env` before using `scripts/market_sync.py`.
- **Gemini PC tools:** set `GEMINI_API_KEY` in `.env`; this key is for PC-side tools/tests only.
- **Telegram alerts:** token/chat ID fields are templates for a future/optional integration; Telegram delivery is not a default requirement for the app.

See `.env.example` for the exact variable names. The example values are placeholders, not usable credentials.

## 📱 Run the Flutter app

From the repository root:

```bash
cd app
flutter pub get
flutter analyze
flutter test
```

Run on a connected Android device or emulator:

```bash
flutter run
```

The app requires valid generated Firebase configuration and a configured Firebase backend for normal sign-in and live data. The app's device identifier defaults to `tulsi-01`; override it when needed:

```bash
flutter run --dart-define=DEVICE_ID=your-device-id
```

Development-only UI fixtures are available in non-release builds, for example:

```bash
flutter run --dart-define=FIXTURE=worst
```

Other fixture values are defined in `app/lib/main.dart` and `app/lib/src/dev/fixtures.dart`. Fixture mode is intended for development/testing, not production.

Build an Android APK:

```bash
flutter build apk --release
```

## ⚙️ Build and upload firmware

From the repository root:

```bash
cd firmware
pio run -e nodemcuv2
```

Upload to the connected NodeMCU (select the correct serial port if needed):

```bash
pio run -e nodemcuv2 -t upload
```

For serial output:

```bash
pio device monitor -b 115200
```

> **PlatformIO environment name:** the configured environment is `nodemcuv2` (no space). The standard build/upload commands are therefore `pio run -e nodemcuv2` and `pio run -e nodemcuv2 -t upload`.

The board setup portal can be opened by holding the FLASH button for approximately three seconds, or after the configured Wi-Fi connection fails for the documented timeout. Connect to `SmartAgro-Setup` and open `http://192.168.4.1`. The setup AP password is the local `SETUP_AP_PASSWORD` value. Full steps are in [`docs/HARDWARE.md`](docs/HARDWARE.md).

Run native firmware logic tests on a PC (no board required):

```bash
cd firmware
pio test -e native
```

## 🧪 Run the digital twin and tests

From the repository root:

```bash
cd twin
uv sync --dev
uv run pytest
```

The Python project declares its test dependencies in `twin/pyproject.toml`. Some optional integration tests require Firebase emulators or a configured live Firebase project; see test markers and the scripts in `scripts/`.

Run the Dart disease-engine tests:

```bash
cd packages/agro_engine
dart pub get
dart test
```

The repository also includes Firebase rules/emulator and integration test helpers under `scripts/` and `twin/tests/`.

## 🗄 Firebase data model

The device/app exchange data under `/devices/{DEVICE_ID}`. Important records include:

| Path | Purpose |
|---|---|
| `latest` | Most recent sensor snapshot |
| `readings` | Historical sensor readings for charts and risk analysis |
| `pump_cmd` | App/Jarvis pump request |
| `pump_result` | Device-reported command outcome |
| `rain_hint` | Forecast-derived rain probability hint |
| `market` | Optional market data synchronized by the PC-side script |
| `members` | Authorized user membership/access data |

The detailed field shapes, writer permissions, and rules are documented in [`shared/FIREBASE_LAYOUT.md`](shared/FIREBASE_LAYOUT.md) and enforced by [`database.rules.json`](database.rules.json). Do not loosen database rules for convenience in a deployed project.

## 🛡 Safety

The pump controller is deliberately constrained in firmware. The documented limits are:

- Maximum pump run: **20 seconds per command**.
- Cooldown after a run: **10 minutes**.
- Commands older than **60 seconds** are rejected as stale.
- Loss of Wi-Fi forces the pump OFF.
- A timer-based firmware guard turns the relay OFF even if a network operation blocks the main loop.
- The pump uses a separate **low-voltage DC supply**.

**Never connect this prototype pump/relay circuit to household mains voltage.** Keep electronics and relay modules away from water. Verify the exact board, relay, power supply, and wiring before powering the system. These safeguards do not replace adult/suitably qualified supervision when assembling or testing electrical hardware.

## 🚧 Current scope and known limitations

This is an actively developed prototype, not a certified agricultural or medical diagnostic product. Based on the checked-in project progress notes and source:

- The current branch is an exhibition-oriented Jarvis and camera build; the complete planned roadmap is not all finished.
- Camera analysis depends on Firebase AI Logic/App Check configuration and network/model availability. Offline fallback behaviour is available for Jarvis, but should not be interpreted as full offline image diagnosis.
- Live mandi/Agmarknet data requires the separate PC-side sync script and valid data.gov.in/Firebase credentials. The market screen supports manual local-price entry and calculations without that feed.
- Community map entries currently include sample growers; they are not verified live user locations.
- Telegram alert delivery and some outbound call/push workflows are not fully configured in this snapshot.
- Real-phone verification of camera, microphone, Tamil speech output, and live AI depends on the target device and service configuration. Review `PROGRESS.md` for the recorded test and verification status.
- Plant-health guidance is based on the project's rules and reference material. It is informational and should be checked against local agricultural expertise before acting on a serious crop issue.

## 📚 Documentation

- [`docs/HARDWARE.md`](docs/HARDWARE.md) — pin mapping, pump protections, Wi-Fi setup portal, Firebase device paths.
- [`docs/HARDWARE_START.md`](docs/HARDWARE_START.md) — step-by-step hardware bring-up checklist.
- [`docs/ACCOUNTS.md`](docs/ACCOUNTS.md) — Firebase and optional service account setup.
- [`shared/ENGINE_SPEC.md`](shared/ENGINE_SPEC.md) — shared disease-risk engine specification.
- [`shared/FIREBASE_LAYOUT.md`](shared/FIREBASE_LAYOUT.md) — Firebase data structure and access model.
- [`docs/SOURCES.md`](docs/SOURCES.md) — project research/source notes.
- [`PROGRESS.md`](PROGRESS.md) — development phases, implemented work, pending tasks, and verification notes.
- [`docs/judges-guide/Smart-Agro-Feature-Guide.pdf`](docs/judges-guide/Smart-Agro-Feature-Guide.pdf) — exhibition feature guide.

## 💬 Questions and problems

[Open an issue](https://github.com/nikilan013-ship-it/smart-agro/issues). This project does not take pull requests. Please leave out keys, passwords and personal data.

## 📄 License

Smart Agro is released under the [MIT License](LICENSE). You may use, modify and share it, provided you keep the copyright notice.

Third-party components keep their own licenses, including the bundled files under `.claude/skills/`.

---

<p align="center">
  <strong>Smart Agro — Cultivating smarter, one plant at a time. 🌱</strong>
</p>
