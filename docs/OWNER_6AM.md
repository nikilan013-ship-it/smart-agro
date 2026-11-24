# Good morning! — what to do at 6 am (about 20 minutes)

## 1. Install the new app on your phone (5 min)
1. On the PC open `WPS Cloud Files\smart-agro\Smart-Agro.apk` (new, has Jarvis + Camera).
2. Send it to your phone (USB, WhatsApp to yourself, or Drive) and tap it → Install / Update.
3. Open Smart Agro, log in (owner-test email + password from `.env`, lines 28–29).

## 2. Check Home (1 min)
- Top band should say "… புதுப்பிக்கப்பட்டது" (updated) and numbers should change every few seconds.
- If it says "board silent": check the board's USB power and Wi-Fi.

## 3. Try Jarvis (5 min)  — tab "Jarvis"
1. First time: allow the **microphone** permission.
2. Tap a suggestion, e.g. «செடிக்கு தண்ணீர் தேவையா?».
3. Look at the top line of the Jarvis screen:
   - **Green dot "Gemini AI இணைப்பில் உள்ளது"** + an answer **without** "இணையம் இல்லாத பதில்" under it → the AI works. 🎉
   - Answer **with** "இணையம் இல்லாத பதில்" (offline answer) → Gemini is blocked. Most likely App Check
     is not finished: do step 5 below, then close and reopen the app.
4. Press the big mic and ask in Tamil. If the phone has no Tamil voice:
   Phone Settings → search "Text-to-speech" → Preferred engine: Google → Install voice data → Tamil.

## 4. Try the disease finder (3 min) — tab "Camera" (கேமரா)
- Tap "படம் எடு", photograph ONE tulsi leaf close up in good light.
- You get "… ஆக இருக்கலாம்" + confidence % + what to do, spoken in Tamil.
- Blurry photo → it asks you to retake (that is correct behaviour).

## 4b. New features added overnight (2 min each)
- **AI report** — Home tab, top-right button "AI அறிக்கை": a short Tamil report from real data + speak button.
- **Market** tab — type YOUR local tulsi price, yield and cost → profit/loss, what-if price slider,
  and the harvest planner (pick planting date → next harvest day, TNAU 90 / 75 days).
- **Community map** — More tab → சமூகம்: map of Tamil Nadu with SAMPLE growers (clearly marked sample).
- **Jarvis top line** now shows which Gemini model is connected, e.g. "(gemini-3.5-flash-lite)".
  The app picks a working model by itself when it opens; if one is busy it switches.

## 5. Only if Jarvis shows "offline answer": finish App Check (3 min)
1. https://console.firebase.google.com/project/smart-agro-10ae4/appcheck → tab **Apps**.
2. Row **Smart Agro** → **Register** → **Play Integrity** → if it asks for SHA-256, paste:
   `44:A2:D5:32:D1:13:4D:3D:6D:8F:72:CC:17:B8:72:79:F0:CC:B7:FC:81:81:6C:4D:0F:F3:10:E6:7C:90:C9:0E`
   → Save.
3. Same row → **⋮** → **Manage debug tokens** → make sure a token named `exhibition` exists
   (value = last line of `.env`, after `APP_CHECK_DEBUG_TOKEN=`). Add it if missing.
4. Wait 1–2 minutes, close the app fully, open again, ask Jarvis again.

## 6. Tell Claude
Write one line, e.g. "Jarvis online works, camera works" or "Jarvis says offline answer".
Also: read the Tamil in the app and in `docs/SPEECH_SCRIPT.md` and tell me any odd words.

## Practise the speech
`docs/SPEECH_SCRIPT.md` — 2½ minutes, Nikilan + Srikkash, with demo steps and judge answers.

## Note about the video
`docs/Smart-Agro-Video.mp4` (3 min 4 s, narrated) is fixed: slide 4 now says "sends live values to the cloud"
(no "two seconds"), and the style instruction that was wrongly read aloud at the start of every slide is cut out.
Please watch it once before the exhibition.

## New: weekly Tamil summary
Home → "AI அறிக்கை" → at the bottom tap **"இந்த வார சுருக்கம்"** → a 7-day Tamil summary from real data.
(Jarvis can now also answer questions about "this week", up to 7 days back.)
