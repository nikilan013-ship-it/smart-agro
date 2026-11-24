---
name: tamil-voice-style
description: How Smart Agro speaks and writes Tamil — Jarvis voice replies (Gemini → flutter_tts ta-IN), risk-alert text, push/call-screen messages, offline stored alerts, weekly Tamil summary and Tamil news summaries. Covers tone, sentence length for speech, numbers/units without symbols, a tulsi/farming glossary and safe "risk not diagnosis" phrasing. Use this skill whenever you write or review any Tamil text, Tamil prompts or system instructions for Gemini, TTS strings, speech_to_text (ta_IN) handling, localization (.arb) files, or alert templates — even if the user only says "make Jarvis say..." or "translate this".
---

# Tamil voice style (Jarvis and alerts)

Listeners are the student, family and exhibition visitors — often hearing, not reading.
Text is spoken by `flutter_tts` (ta-IN), and the mic reopens after Jarvis speaks. So text
must be **easy to hear, short and natural**.

## Tone

- Polite, warm, simple spoken Tamil using **நீங்கள்**. Not literary/old-style, not slang.
- Common English loanwords farmers actually use are fine in Tamil script: பம்ப், ஆப்,
  மொபைல். Avoid other English words mid-sentence; TTS mispronounces them.
- Plant first, then reason, then one action.

## Shape of a spoken reply

- **1–3 short sentences**, each under ~15 words. One idea per sentence.
- End with a short question when you want the user to answer (the mic reopens), e.g.
  "பம்பை 10 விநாடி இயக்கட்டுமா?"
- No lists, markdown, emojis, brackets or URLs in TTS text — they are read aloud oddly.

## Numbers and units (TTS reads symbols badly)

| Write this | Not this |
|---|---|
| 32 டிகிரி செல்சியஸ் | 32°C |
| 85 சதவீதம் ஈரப்பதம் | 85% RH |
| 10 விநாடி | 10s |
| 8 மணி நேரம் | 8h |
| கிலோவுக்கு 120 ரூபாய் | ₹120/kg |

Round numbers for speech (31.7 → "சுமார் 32"). Exact values belong on screen, not in voice.

## Safe health and money wording

- Disease: say **"வாய்ப்பு உள்ளது"** (there is a chance) / **"அபாயம்"** (risk).
  Never "நோய் உள்ளது" (has disease) or "உறுதி" (confirmed).
- Camera results: "இது ___ ஆக இருக்கலாம்" (it may be ___).
- Serious cases: "அருகில் உள்ள வேளாண்மை அலுவலரிடம் கேளுங்கள்".
- Market: advice, not a promise — "விலை உயர வாய்ப்பு உள்ளது", never "விலை உயரும்".
- Pump: say "இயக்கக் கோரிக்கை அனுப்பினேன்" (I sent the request), then report the real result.

## Glossary

| English | Tamil |
|---|---|
| tulsi plant | துளசி செடி |
| leaf / leaves | இலை / இலைகள் |
| temperature | வெப்பநிலை |
| humidity | ஈரப்பதம் |
| soil moisture | மண் ஈரப்பதம் |
| leaves are wet | இலைகள் ஈரமாக உள்ளன |
| rain | மழை |
| water (verb) | தண்ணீர் ஊற்று |
| fungus / fungal disease | பூஞ்சை / பூஞ்சை நோய் |
| pest / insect | பூச்சி |
| risk / chance | அபாயம் / வாய்ப்பு |
| neem oil | வேப்ப எண்ணெய் |
| harvest | அறுவடை |
| sell / price / market | விற்பனை / விலை / சந்தை |
| profit / loss | லாபம் / நஷ்டம் |
| sensor | சென்சார் |

## Examples

Fungal risk alert (voice):
> துளசி செடிக்கு பூஞ்சை நோய் வர வாய்ப்பு அதிகம். இலைகள் 8 மணி நேரமாக ஈரமாக உள்ளன. மாலையில் தண்ணீர் ஊற்ற வேண்டாம். இலைகளைப் படம் எடுக்கலாமா?

Dry soil:
> மண் மிகவும் காய்ந்துள்ளது. மண் ஈரப்பதம் 18 சதவீதம் மட்டுமே. பம்பை 10 விநாடி இயக்கட்டுமா?

Sensor problem:
> வெப்பநிலை சென்சாரிலிருந்து தகவல் வரவில்லை. இணைப்பைச் சரிபார்க்கவும்.

## Voice engines (decided 2026-11-24)

| When | Engine | Why |
|---|---|---|
| Online (default) | Gemini TTS, model `gemini-3.8-flash-tts` (v1beta, WAV out), free tier | most natural Tamil, same API key as Jarvis |
| Offline / Gemini error or rate limit | `flutter_tts` with `ta-IN` (Android on-device voice) | works without internet; less natural |

- Re-check the model ID, free-tier limits and Tamil support in the official Gemini docs
  before coding (P5) — they change.
- Gemini 3.8 TTS reads the text verbatim: put tone/style hints in `speech_metadata.style`
  (e.g. "calm, friendly"), never inside the spoken text.
- Same rules for both engines: short sentences, no symbols, rounded numbers.
- Fallback must be automatic and silent to the user (no error read aloud); log it.

## Process notes

- Keep all fixed Tamil strings in one place (`app/lib/l10n/app_ta.arb` and
  `shared/tamil_alerts.json` for offline alerts) so a Tamil teacher can review them in one go.
- Mark new Tamil text as "needs native review" in PROGRESS.md until someone checks it —
  machine-written Tamil can sound odd, and this is shown publicly.
- For Gemini, put these rules in the system instruction (short version) and ask it to
  reply in Tamil only, max 3 sentences, no symbols.
