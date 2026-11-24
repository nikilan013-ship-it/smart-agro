# Accounts checklist (do these at home)

All free. **Never paste a key, token or password into the chat.** Put real values only in
`.env` and `firmware/include/secrets.h` (both are gitignored). When done, tell Claude
"keys added" — it will check the files are filled in without printing any value.

Docs checked 2026-11-24 (links at the bottom).

## 1. Firebase (database + login + app messages)  — needed for P2/P3
1. Go to https://console.firebase.google.com → **Create a project** → name e.g. `smart-agro`.
   Stay on the free **Spark** plan. Google Analytics can be off.
2. **Authentication** → Get started → **Sign-in method** → enable **Email/Password**.
3. Authentication → **Users** → **Add user** twice:
   - the **device** (the ESP8266 logs in as this), e.g. `tulsi-device@smartagro.test` + a long password
   - **you** (the app owner), with your own email + password
4. **Databases & Storage → Realtime Database → Create database**
   - Location: **asia-southeast1 (Singapore)** — closest to India. ⚠️ Cannot be changed later.
   - Security rules: **Locked mode** (we write proper rules in P3).
5. Copy into `.env` and `secrets.h`:
   - **Database URL** (top of the Realtime Database page), looks like
     `https://<name>-default-rtdb.asia-southeast1.firebasedatabase.app`
   - **Project ID** and **Web API key**: ⚙️ Project settings → General.
   - Device email + password.
- Free limits (Spark): 1 GB stored, 10 GB/month download, 100 simultaneous connections.
  Cloud Messaging (push alerts) is free. Plenty for one plant.
- Later (P4/P5, Claude will guide): register the Android app, enable **Firebase AI Logic**
  (Gemini Developer API) and **App Check**.

## 2. Gemini API key  — for PC-side tests only (twin, scripts)
1. Go to https://aistudio.google.com/apikey → **Create API key**.
2. Put it in `.env` as `GEMINI_API_KEY`.
- The **app never contains this key** (Google warns keys in apps can be extracted). The app
  uses Firebase AI Logic instead.
- Free-tier limits differ per model; see https://aistudio.google.com/rate-limit while signed in.

## 3. data.gov.in API key  — for Market prices (P7)
1. Register at https://www.data.gov.in (verify your email).
2. Log in → **My Account** → copy your **API key** → `.env` as `DATA_GOV_IN_API_KEY`.
- Dataset: "Current Daily Price of Various Commodities from Various Markets (Mandi)"
  (Agmarknet). ⚠️ Claude could not open data.gov.in (blocked) — resource ID and whether
  tulsi is listed will be checked in P7. If tulsi is missing we use your manual local rate.

## 4. Telegram bot  — backup alerts (P8)
1. In Telegram, open **@BotFather** → send `/newbot` → name `Smart Agro Alerts` →
   username ending in `bot` (5–32 letters/numbers/_; cannot change later).
2. Copy the **token** → `.env` as `TELEGRAM_BOT_TOKEN`. Treat it like a password.
3. Send any message (e.g. "hi") to your new bot.
4. In your browser open `https://api.telegram.org/bot<TOKEN>/getUpdates` (replace <TOKEN>)
   → find `"chat":{"id": ...}` → that number is `TELEGRAM_CHAT_ID`.
   ⚠️ That address contains your token — don't screenshot or share it.

## 5. Put the values in
```powershell
Copy-Item .env.example .env
```
```powershell
Copy-Item firmware\include\secrets.h.example firmware\include\secrets.h
```
Open both in Notepad, replace the `your-...` placeholders, save. Then say "keys added".

## Sources
- Firebase RTDB start: https://firebase.google.com/docs/database/rest/start
- RTDB locations: https://firebase.google.com/docs/database/locations
- Firebase Auth REST: https://firebase.google.com/docs/reference/rest/auth
- Firebase pricing: https://firebase.google.com/pricing
- Gemini API keys: https://aistudio.google.com/docs/api-key
- Firebase AI Logic (Flutter): https://firebase.google.com/docs/ai-logic/get-started?platform=flutter
- Firebase AI Logic speech: https://firebase.google.com/docs/ai-logic/generate-speech
- Telegram bots: https://core.telegram.org/bots/tutorial , https://core.telegram.org/bots/api
