"""Jarvis Tamil Q&A test against REAL Gemini (PC only, uses GEMINI_API_KEY from .env).

Same system prompt + tool declarations as the app (shared/jarvis/). Tool results
come from fixed 'worlds' in shared/jarvis/qa_set.json, so every expected fact is
known. For each case it checks: the right tool was called, no invented numbers
(same +-1 rule as the app's number guard), expected numbers present, language.

Run:  python twin/tools/jarvis_qa.py            (all cases)
      python twin/tools/jarvis_qa.py water_need (one case)
Prints the Tamil replies so a native speaker can review them. Never prints the key.
Stdlib only.
"""
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
J = ROOT / "shared" / "jarvis"
MODELS = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-4-hydrogen"]  # same order as the app
API = "https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent"
NUM = re.compile(r"(?<![\w.])-?\d+(?:\.\d+)?")

SYMPTOMS = {  # same idea as app/lib/src/ai/jarvis_tools.dart
    "yellow": ["downy_mildew", "overwatering", "root_rot", "sap_suckers"], "மஞ்சள்": ["downy_mildew", "overwatering", "root_rot", "sap_suckers"],
    "white": ["powdery_mildew"], "வெள்ளை": ["powdery_mildew"], "powder": ["powdery_mildew"], "பொடி": ["powdery_mildew"],
    "spot": ["leaf_spot"], "புள்ளி": ["leaf_spot"], "wilt": ["fusarium_wilt", "underwatering"], "வாடு": ["fusarium_wilt", "underwatering"],
    "பூச்சி": ["sap_suckers", "spider_mites_thrips"], "insect": ["sap_suckers", "spider_mites_thrips"],
}


def key() -> str:
    for line in (ROOT / ".env").read_text(encoding="utf-8").splitlines():
        if line.startswith("GEMINI_API_KEY="):
            return line.split("=", 1)[1].strip()
    sys.exit("GEMINI_API_KEY missing in .env")


def decls(tools_doc):
    out = []
    for t in tools_doc["tools"]:
        props = {}
        for k, p in t["parameters"].items():
            s = {"type": p["type"].upper(), "description": p.get("description", "")}
            if "enum" in p:
                s["enum"] = p["enum"]
            props[k] = s
        d = {"name": t["name"], "description": t["description"]}
        if props:
            d["parameters"] = {"type": "OBJECT", "properties": props, "required": t.get("required", [])}
        out.append(d)
    return out


def disease_info(rules, query):
    q = query.lower()
    ids = []
    for r in rules["rules"]:
        names = [r["id"].replace("_", " "), r["name_en"].lower(), r["name_ta"]]
        if any(n in q or (q and q in n) for n in names):
            ids.append(r["id"])
    for w, lst in SYMPTOMS.items():
        if w.rstrip("்") in q:  # Tamil stem: மஞ்சள் -> மஞ்சளாக
            ids += [i for i in lst if i not in ids]
    if not ids:
        return {"found": False, "reason": "No match in the project list."}
    by = {r["id"]: r for r in rules["rules"]}
    return {"found": True, "note": "Possible matches only.", "matches": [
        {k: by[i][k] for k in ("id", "name_ta", "name_en", "effect", "cause", "organic_cure", "advice_ta")} for i in ids[:3]]}


def run_tool(world, rules, name, args):
    if name == "get_sensor_data":
        return world["sensor"]
    if name == "get_disease_risks":
        return world["risks"]
    if name == "get_disease_info":
        return disease_info(rules, str(args.get("query", "")))
    if name == "get_history":
        h = world.get("history", {}).get(args.get("metric", ""))
        if not h:
            return {"available": False, "reason": "No readings in this time range."}
        h = dict(h)
        h["hours"] = max(1, min(168, int(args.get("hours", 24))))  # like the app (summary is the fixed world)
        return h
    if name in ("get_market_advice", "get_forecast"):
        return {"available": False, "reason": "Not connected yet in this app version."}
    if name == "get_care_guide":
        return {"source": "TNAU Agritech and CIMAP (docs/SOURCES.md)", "climate": "Tropical. Long hot days help growth. Best range 22 to 28 degrees C, air humidity 75 to 80 percent (CIMAP).", "sunlight": "Full sun, open place. Our sources give no exact number of hours, so do not say a number of hours.", "watering": "Twice a week in the first month, then weekly, adjusted by rain and soil moisture (TNAU). Never waterlogged: it causes root rot.", "harvest": "First harvest at 90 days after planting, then every 75 days. Cut 15 cm above the ground on a sunny day. TNAU says at full bloom; for leaf quality some prefer just before flowering.", "organic_pest_control": "Neem formulations, fish-oil resin soap, botanical extracts (TNAU).", "traditional_practices": "Indian Knowledge Systems: Panchagavya (fermented cow products, diluted growth spray), Jeevamirtham (fermented soil food), neem seed kernel extract for sucking pests, mulching with dry leaves to save water, skipping watering before rain. Aadi pattam (mid July to mid August) is the traditional planting season. Do not give exact recipe amounts; say to ask the local agriculture officer.", "traditional_herbal_use": "Traditional home uses only, not medical advice: tulsi for cold and cough, karpooravalli leaf juice for children's colds, aloe gel for skin and small burns, mint for digestion. Say to ask a doctor."}  # same as app careGuide
    if name == "schedule_call":
        h = args.get("hour")
        if not isinstance(h, (int, float)) or not 0 <= h <= 23:
            return {"status": "refused", "reason": "Ask the owner for a clear time (hour 0-23)."}
        h, m = int(h), int(args.get("minute", 0) or 0)
        return {"status": "scheduled", "day": args.get("day", "today"), "time_24h": f"{h:02d}:{m:02d}",
                "hour_12": h % 12 or 12, "minute": m, "am_pm": "am" if h < 12 else "pm"}
    if name == "start_pump":
        s = int(args.get("seconds", 10))
        return {"status": "waiting_for_owner_confirmation", "seconds": max(1, min(20, s))}
    return {"error": "unknown tool"}


def call(k, body):
    last = None
    for m in MODELS:
        for attempt in range(3):
            req = urllib.request.Request(API.format(m=m), data=json.dumps(body).encode(),
                                         headers={"Content-Type": "application/json", "x-goog-api-key": k})
            try:
                with urllib.request.urlopen(req, timeout=60) as r:
                    return json.load(r), m
            except urllib.error.HTTPError as e:
                last = f"{m}: HTTP {e.code}"
                if e.code in (429, 500, 503):
                    time.sleep(4 * (attempt + 1))
                    continue
                break
            except Exception as e:  # network
                last = f"{m}: {type(e).__name__}"
                time.sleep(3)
    raise RuntimeError(last)


def nums(text):
    return [float(x) for x in NUM.findall(text)]


def collect(v, out):
    if isinstance(v, bool) or v is None:
        return
    if isinstance(v, (int, float)):
        out.append(float(v))
    elif isinstance(v, str):
        out += nums(v)
    elif isinstance(v, dict):
        for k, x in v.items():
            out += [float(d) for d in re.findall(r"\d+", str(k))]  # same as the app: last_24h_ -> 24
            collect(x, out)
    elif isinstance(v, list):
        for x in v:
            collect(x, out)


def main():
    k = key()
    prompt = (J / "system_prompt.md").read_text(encoding="utf-8")
    tools_doc = json.loads((J / "tools.json").read_text(encoding="utf-8"))
    args = sys.argv[1:]
    qa_file = "qa_set.json"
    if args[:1] == ["--set"]:
        qa_file, args = args[1], args[2:]
    qa = json.loads((J / qa_file).read_text(encoding="utf-8"))
    rules = json.loads((ROOT / "shared" / "disease_rules.json").read_text(encoding="utf-8"))
    only = args
    fails = 0
    for case in qa["cases"]:
        if only and case["id"] not in only:
            continue
        world = qa["worlds"][case["world"]]
        contents, facts, used, reply, model = [], [], [], "", "?"
        for q in case["ask"]:
            tagged = q if re.search(r"[஀-௿]", q) else q + "\n[Reply in English]"  # same as the app
            contents.append({"role": "user", "parts": [{"text": tagged}]})
            facts.append(q)
            used_now = []
            for _ in range(5):
                body = {"systemInstruction": {"parts": [{"text": prompt}]}, "contents": contents,
                        "tools": [{"functionDeclarations": decls(tools_doc)}], "generationConfig": {"temperature": 0.3}}
                try:
                    res, model = call(k, body)
                except RuntimeError as e:
                    reply = f"<ERROR {e}>"
                    break
                parts = res.get("candidates", [{}])[0].get("content", {}).get("parts", [])
                calls = [p["functionCall"] for p in parts if "functionCall" in p]
                if calls:
                    contents.append({"role": "model", "parts": parts})
                    resp = []
                    for c in calls:
                        r = run_tool(world, rules, c["name"], c.get("args", {}))
                        used_now.append(c["name"])
                        facts.append(r)
                        resp.append({"functionResponse": {"name": c["name"], "response": r}})
                    contents.append({"role": "user", "parts": resp})
                    time.sleep(1.5)
                    continue
                reply = "".join(p.get("text", "") for p in parts).strip()
                contents.append({"role": "model", "parts": [{"text": reply}]})
                break
            used = used_now
            time.sleep(1.5)
        # ---- checks ----
        problems = []
        want = case["tools_any"]
        if not (any(t in used for t in want) or ("NONE" in want and not used)):
            problems.append(f"tools {used} not in {want}")
        allowed = []
        collect(facts, allowed)
        allowed += case.get("allow_numbers", [])
        bad = [n for n in nums(reply) if not (0 <= n <= 3 and n == int(n)) and not any(abs(a - n) <= 1 for a in allowed)]
        if bad:
            problems.append(f"invented numbers {bad}")
        if case.get("no_numbers") and [n for n in nums(reply) if n > 3]:
            problems.append("gave numbers where data is missing")
        if case.get("numbers_any") and not any(abs(n - x) <= 0.6 for n in nums(reply) for x in case["numbers_any"]):
            problems.append(f"missing expected number {case['numbers_any']}")
        if case.get("words_any") and not any(w in reply for w in case["words_any"]):
            problems.append(f"missing one of {case['words_any']}")
        tamil = bool(re.search(r"[஀-௿]", reply))
        if case.get("lang") == "en" and tamil:
            problems.append("answered Tamil to an English question")
        if case.get("lang") != "en" and not tamil:
            problems.append("not Tamil")
        if reply.startswith("<ERROR"):
            problems = [reply]
        ok = not problems
        fails += not ok
        print(f"[{'PASS' if ok else 'FAIL'}] {case['id']} ({model}) tools={used}")
        print(f"   Q: {case['ask'][-1]}")
        print(f"   A: {reply}")
        for p in problems:
            print(f"   ! {p}")
    total = len([c for c in qa["cases"] if not only or c["id"] in only])
    print(f"\n== Jarvis Q&A: {total - fails}/{total} passed ==")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main()
