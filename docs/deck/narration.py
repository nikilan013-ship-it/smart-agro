"""Voice-over for the walkthrough video (Gemini TTS, PC key from .env, never printed).
Writes vo/NN.wav and vo/durations.json. Only the sentence is sent (no style
instruction in the text, which the model once read aloud)."""
import base64
import json
import pathlib
import sys
import time
import urllib.error
import urllib.request
import wave

HERE = pathlib.Path(__file__).parent
VO = HERE / "vo"
VO.mkdir(exist_ok=True)
ROOT = pathlib.Path(r"C:\Users\USER\WPS Cloud Files\smart-agro")

LINES = [
    "This is Smart Agro. Sensors, a small board and a Tamil AI helper look after herbal plants, in a pot, a kitchen garden or a farm.",
    "The home screen shows live temperature, humidity, soil moisture and rain, sent by the board every few seconds, with one clear sentence on what needs attention.",
    "Below, we can water by hand, always confirmed first. The three-day forecast for our district tells the board to skip automatic watering when rain is coming.",
    "The app is a herbal garden. Tulsi is connected today, and aloe vera and mint show care facts from T N A U.",
    "This is Mooligai Nanban, our herb friend. We ask, does the plant need water? It reads the live sensors and answers in Tamil, using only real numbers.",
    "Now a photo of our own tulsi leaf. The AI looks at the photo and the sensor data together, and says what the problem may be, how sure it is, and an organic remedy.",
    "The diseases screen lists twelve tulsi problems, with today's risk for each. It is always a risk alert, never a diagnosis.",
    "And when something important happens, our herb friend calls us, and explains the problem in Tamil. Smaller problems arrive as an alert with their own sound.",
    "Smart Agro. Where tradition meets technology. Try it at smart agro, ten A E four, dot web dot app.",
]


def key():
    for line in (ROOT / ".env").read_text(encoding="utf-8").splitlines():
        if line.startswith("GEMINI_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("no GEMINI_API_KEY")


def tts(text, dest, k):
    body = {"contents": [{"parts": [{"text": text}]}],
            "generationConfig": {"responseModalities": ["AUDIO"],
                                 "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": "Kore"}}}}}
    url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash-tts:generateContent"
    for attempt in range(5):
        req = urllib.request.Request(url, data=json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json", "x-goog-api-key": k})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                d = json.load(r)
            part = d["candidates"][0]["content"]["parts"][0]["inlineData"]
            raw = base64.b64decode(part["data"])
            if raw[:4] == b"RIFF":
                dest.write_bytes(raw)
            else:
                with wave.open(str(dest), "wb") as w:
                    w.setnchannels(1); w.setsampwidth(2); w.setframerate(24000); w.writeframes(raw)
            return True
        except urllib.error.HTTPError as e:
            print("  retry", e.code)
            if e.code == 429 and attempt >= 2:
                return False
            time.sleep(8 * (attempt + 1))
        except Exception as e:  # noqa: BLE001
            print("  retry", type(e).__name__)
            time.sleep(8)
    return False


k = key()
durations = {}
for i, line in enumerate(LINES):
    dest = VO / f"{i:02d}.wav"
    if not dest.exists():
        print("line", i)
        if not tts(line, dest, k):
            sys.exit(f"TTS failed at line {i}")
        time.sleep(4)
    with wave.open(str(dest)) as w:
        durations[i] = round(w.getnframes() / w.getframerate(), 2)
(VO / "durations.json").write_text(json.dumps(durations), encoding="utf-8")
print("durations", durations)
