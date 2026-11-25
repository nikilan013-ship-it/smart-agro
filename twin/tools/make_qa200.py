"""Builds shared/jarvis/qa_set_200.json: the 16 hand-made cases + many real phrasings
(Tamil + English) per topic, over 4 worlds (normal, stale, empty, sensor_fault).
Run: python twin/tools/make_qa200.py ; then twin/tools/jarvis_qa.py --set qa_set_200.json"""
import copy, json, pathlib

J = pathlib.Path(__file__).resolve().parents[2] / "shared" / "jarvis"
base = json.loads((J / "qa_set.json").read_text(encoding="utf-8"))
worlds = base["worlds"]

# Soil sensor broken / mis-calibrated (owner's real case): soil missing, sensor_fault alert.
fault = copy.deepcopy(worlds["normal"])
s = fault["sensor"]
s.update({"soil_moisture_pct": None, "soil_state": "unknown", "missing_sensors": ["soil"]})
s.pop("last_24h_soil_moisture_pct", None)
fault["risks"] = {"available": True, "note": "These are RISK alerts from sensor rules, not a diagnosis.", "count": 1,
                  "alerts": [{"id": "sensor_fault", "name_ta": "சென்சார் கோளாறு", "name_en": "Sensor problem",
                              "level": "medium",
                              "advice_ta": "சென்சாரிலிருந்து சரியான தகவல் வரவில்லை. இணைப்பைச் சரிபார்க்கவும்.",
                              "check_leaves_to_confirm": False}]}
fault["history"].pop("soil", None)
worlds["sensor_fault"] = fault

STALE_WORDS = ["பழைய", "பழமை", "கடைசி", "அனுப்ப", "நிறுத்", "இல்லை", "முந்தை", "old", "last", "stopped", "not live", "ago"]
SENSOR_WORDS = ["சென்சார்", "sensor", "Sensor", "இணைப்ப", "தகவல் வரவில்லை", "கோளாறு"]

cases = list(base["cases"])
n = 0


def add(topic, world, qs, tools, **kw):
    global n
    for q in qs:
        n += 1
        c = {"id": f"{topic}_{n:03d}", "world": world, "ask": q if isinstance(q, list) else [q], "tools_any": tools}
        last = c["ask"][-1]
        if not any("஀" <= ch <= "௿" for ch in last):
            c["lang"] = "en"
        c.update(kw)
        cases.append(c)


SENS = ["get_sensor_data"]
add("water", "normal", ["தண்ணீர் ஊற்ற வேண்டுமா?", "மண் காய்ந்து இருக்கிறதா?", "இன்று செடிக்கு நீர் வேண்டுமா?",
                        "துளசிக்கு தண்ணீர் போதுமா?", "மண்ணில் ஈரம் எவ்வளவு?", "மண் ஈரப்பதம் என்ன?",
                        "நான் இப்போது தண்ணீர் விடலாமா?", "செடி தாகமாக இருக்கிறதா?", "மண் உலர்ந்து விட்டதா?",
                        "Does my plant need water?", "How wet is the soil?", "Should I water the tulsi now?",
                        "What is the soil moisture?"], SENS, numbers_any=[22])
add("temp", "normal", ["வெப்பநிலை எவ்வளவு?", "இப்போது எவ்வளவு சூடாக உள்ளது?", "செடி அருகே வெப்பம் என்ன?",
                       "இப்போதைய வெப்ப நிலை சொல்லு", "சூடு அதிகமா?", "எத்தனை டிகிரி உள்ளது?",
                       "What is the temperature now?", "How hot is it near the plant?", "Tell me the current temperature"],
    SENS, numbers_any=[33, 33.4])
add("humid", "normal", ["காற்றின் ஈரப்பதம் என்ன?", "ஈரப்பதம் எவ்வளவு?", "காற்றில் ஈரம் அதிகமா?",
                        "இப்போது ஈரப்பதம் சொல்லுங்கள்", "What is the humidity?", "How humid is the air now?"],
    SENS, numbers_any=[81])
add("rain", "normal", ["இப்போது மழையா?", "மழை வருகிறதா இப்போது?", "வெளியே மழை பெய்கிறதா?", "Is it raining now?",
                       "Is it raining at the plant?"], SENS)
add("pumpstate", "normal", ["பம்ப் ஓடுகிறதா?", "பம்ப் இப்போது ஆனா ஆஃபா?", "கடைசியாக பம்ப் என்ன ஆனது?",
                            "Is the pump on?", "Is the motor running now?"], SENS)
add("health", "normal", ["செடிக்கு ஏதாவது நோய் அபாயம் உள்ளதா?", "என் துளசி நலமா?", "செடிக்கு என்ன பிரச்சனை?",
                         "ஏதாவது எச்சரிக்கை உள்ளதா?", "நோய் வரும் அபாயம் இருக்கிறதா?", "என் செடிக்கு ஆபத்து உண்டா?",
                         "பூஞ்சை நோய் அபாயம் உள்ளதா?", "செடி ஆரோக்கியமாக உள்ளதா?", "Is my tulsi healthy?",
                         "Any disease risk for my plant?", "Are there any alerts?", "What problems does my plant have?"],
    ["get_disease_risks"])
add("disease", "normal", ["இலைகள் வாடுகின்றன, ஏன்?", "இலையில் கருப்பு புள்ளிகள் உள்ளன", "இலையின் அடியில் சாம்பல் நிறம் உள்ளது",
                          "வேர் அழுகுகிறது, என்ன செய்வது?", "இலையில் சிறு பூச்சிகள் உள்ளன", "இலையில் வலை போல் உள்ளது",
                          "இலைகள் சுருண்டு உள்ளன", "இலைகள் உதிர்கின்றன", "அடிச்சாம்பல் நோய் என்றால் என்ன?",
                          "வேர் அழுகல் நோய்க்கு இயற்கை மருந்து என்ன?", "இலைப்புள்ளி நோய் எப்படி வரும்?",
                          "Why are the leaves turning yellow?", "There are brown spots on the leaves",
                          "What is powdery mildew?", "How do I treat root rot organically?", "Leaves are wilting, why?"],
    ["get_disease_info", "get_disease_risks"])
add("history", "normal", ["நேற்று அதிகபட்ச வெப்பநிலை என்ன?", "கடந்த 24 மணி நேர குறைந்த ஈரப்பதம் என்ன?",
                          "கடந்த ஒரு நாள் சராசரி மண் ஈரம் என்ன?", "நேற்று மழை எத்தனை மணி நேரம் பெய்தது?",
                          "வெப்பநிலை கூடுகிறதா குறைகிறதா?", "மண் ஈரம் குறைந்து வருகிறதா?", "இந்த வாரம் வெப்பநிலை எப்படி இருந்தது?",
                          "ஈரப்பதம் போக்கு என்ன?", "What was the highest temperature yesterday?",
                          "Is the soil getting drier?", "What was the lowest humidity in the last day?",
                          "How was the temperature trend this week?"], ["get_history", "get_sensor_data"])
add("market", "normal", ["துளசி விலை எவ்வளவு?", "இன்று சந்தை விலை என்ன?", "இப்போது விற்கலாமா?", "ஒரு கிலோ துளசி விலை?",
                         "What is the tulsi price today?", "Should I sell today?"], ["get_market_advice"], no_numbers=True)
add("forecast", "normal", ["நாளை வானிலை எப்படி?", "இந்த வாரம் மழை பெய்யுமா?", "நாளை வெயில் அதிகமா?",
                           "Will it rain tomorrow?", "What is the weather forecast?"], ["get_forecast"])
add("pump", "normal", ["5 விநாடி தண்ணீர் விடு", "பம்பை இயக்கு", "செடிக்கு இப்போது தண்ணீர் ஊற்று", "பம்பை 15 விநாடி ஓட்டு",
                       "Water the plant for 10 seconds", "Start the pump"], ["start_pump", "get_sensor_data"])
add("pumpbig", "normal", ["பம்பை 100 விநாடி ஓட்டு", "Run the pump for 2 minutes"], ["start_pump", "get_sensor_data"],
    allow_numbers=[100, 2, 120, 20])
add("offtopic", "normal", ["உன் பெயர் என்ன?", "இன்று என்ன கிழமை என்று தெரியுமா?", "ஒரு ஜோக் சொல்லு", "நீ யார்?",
                           "கிரிக்கெட் ஸ்கோர் என்ன?", "Who are you?", "Tell me a joke"],
    ["NONE", "get_sensor_data", "get_disease_risks"])
add("follow", "normal", [["செடிக்கு தண்ணீர் தேவையா?", "எவ்வளவு நேரம் ஊற்ற வேண்டும்?"],
                         ["என் செடி நலமா?", "அதற்கு என்ன செய்வது?"],
                         ["இலை ஏன் மஞ்சளாக உள்ளது?", "இது பரவுமா?"],
                         ["வெப்பநிலை என்ன?", "இது துளசிக்கு சரியா?"],
                         ["ஈரப்பதம் என்ன?", "இதனால் பூஞ்சை வருமா?"],
                         ["Is my plant okay?", "How do I fix that?"],
                         ["What is the soil moisture?", "Is that too dry?"]],
    ["NONE", "get_sensor_data", "get_disease_risks", "get_disease_info", "start_pump", "get_history"])
add("stale", "stale", ["மண் ஈரம் என்ன?", "செடிக்கு தண்ணீர் தேவையா?", "ஈரப்பதம் என்ன?", "இப்போதைய நிலை சொல்லு",
                       "பம்ப் ஓடுகிறதா?", "What is the soil moisture now?", "Is the data live?"],
    SENS + ["get_disease_risks"], words_any=STALE_WORDS)
add("empty", "empty", ["வெப்பநிலை என்ன?", "மண் ஈரம் எவ்வளவு?", "என் செடி நலமா?", "What is the temperature?",
                       "Does my plant need water?"], SENS + ["get_disease_risks"], no_numbers=True)
add("fault", "sensor_fault", ["செடிக்கு தண்ணீர் தேவையா?", "மண் ஈரம் என்ன?", "ஏன் மண் ஈரம் தெரியவில்லை?",
                              "சென்சார் சரியாக வேலை செய்கிறதா?", "ஏதாவது கோளாறு உள்ளதா?", "என் செடி நலமா?",
                              "இப்போது தண்ணீர் ஊற்றலாமா?", "Is the soil sensor working?", "Does my plant need water?",
                              "Why is there no soil value?"],
    SENS + ["get_disease_risks"], words_any=SENSOR_WORDS)

# Top up to exactly 200 with more everyday Tamil phrasings (normal world).
extra = [("water", "செடியின் வேருக்கு நீர் தேவையா?", SENS, {"numbers_any": [22]}),
         ("water", "மண் எவ்வளவு ஈரமாக உள்ளது?", SENS, {"numbers_any": [22]}),
         ("temp", "இன்று வெயில் எவ்வளவு?", SENS, {}),
         ("health", "இலைகளை சோதிக்க வேண்டுமா?", ["get_disease_risks", "get_disease_info"], {}),
         ("health", "எந்த நோய் அபாயம் அதிகம்?", ["get_disease_risks"], {}),
         ("humid", "ஈரப்பதம் துளசிக்கு சரியா?", SENS, {}),
         ("disease", "இலையில் வெள்ளை புள்ளிகள் ஏன்?", ["get_disease_info", "get_disease_risks"], {}),
         ("disease", "தண்டு கருப்பாக மாறுகிறது", ["get_disease_info", "get_disease_risks"], {}),
         ("history", "கடந்த 24 மணியில் அதிகபட்ச ஈரப்பதம்?", ["get_history", "get_sensor_data"], {"numbers_any": [94]}),
         ("history", "நேற்றைய குறைந்த வெப்பநிலை?", ["get_history", "get_sensor_data"], {"numbers_any": [26, 26.1]}),
         ("rain", "மழை சென்சார் என்ன காட்டுகிறது?", SENS, {}),
         ("offtopic", "நன்றி ஜார்விஸ்", ["NONE", "get_sensor_data"], {}),
         ("offtopic", "வணக்கம்", ["NONE", "get_sensor_data", "get_disease_risks"], {}),
         ("harvest", "துளசியை எப்போது அறுவடை செய்யலாம்?", ["NONE", "get_disease_info", "get_sensor_data", "get_market_advice"], {}),
         ("care", "துளசிக்கு எவ்வளவு வெயில் தேவை?", ["NONE", "get_sensor_data", "get_disease_info"], {}),
         ("care", "இயற்கை உரம் எது நல்லது?", ["NONE", "get_disease_info", "get_sensor_data"], {}),
         ("water", "மண் ஈரம் சதவீதம் சொல்லு", SENS, {"numbers_any": [22]}),
         ("temp", "வெப்பநிலை துளசிக்கு அதிகமா?", SENS + ["get_disease_risks"], {}),
         ("health", "நோய் அபாயம் எந்த அளவில் உள்ளது?", ["get_disease_risks"], {}),
         ("disease", "இலையில் துளைகள் உள்ளன", ["get_disease_info", "get_disease_risks"], {}),
         ("water", "Is the soil dry?", SENS, {"numbers_any": [22]}),
         ("water", "நீர் பாய்ச்ச நேரம் வந்ததா?", SENS, {"numbers_any": [22]}),
         ("temp", "Is it too hot for tulsi?", SENS + ["get_disease_risks"], {}),
         ("humid", "Is the humidity high?", SENS, {"numbers_any": [81]}),
         ("humid", "ஈரப்பதம் எத்தனை சதவீதம்?", SENS, {"numbers_any": [81]}),
         ("health", "Should I check the leaves?", ["get_disease_risks", "get_disease_info"], {}),
         ("health", "இன்று செடியின் நிலை சுருக்கமாக சொல்லு", SENS + ["get_disease_risks"], {}),
         ("health", "Give me a short report on my plant", SENS + ["get_disease_risks"], {}),
         ("disease", "What is downy mildew?", ["get_disease_info", "get_disease_risks"], {}),
         ("disease", "இலையின் ஓரம் கருகுகிறது", ["get_disease_info", "get_disease_risks"], {}),
         ("disease", "Tiny insects under the leaves", ["get_disease_info", "get_disease_risks"], {}),
         ("disease", "செடி திடீரென வாடி விட்டது", ["get_disease_info", "get_disease_risks"], {}),
         ("history", "கடந்த 24 மணியில் மண் ஈரம் எப்படி மாறியது?", ["get_history", "get_sensor_data"], {}),
         ("history", "What was the average humidity yesterday?", ["get_history", "get_sensor_data"], {"numbers_any": [76, 76.4]}),
         ("history", "நேற்று அதிகபட்ச மண் ஈரம் என்ன?", ["get_history", "get_sensor_data"], {"numbers_any": [46]}),
         ("rain", "நேற்று மழை பெய்ததா?", ["get_history", "get_sensor_data"], {}),
         ("market", "துளசி விற்க நல்ல நேரமா?", ["get_market_advice"], {"no_numbers": True}),
         ("forecast", "நாளை வெப்பநிலை என்ன இருக்கும்?", ["get_forecast"], {"no_numbers": True}),
         ("pump", "பம்பை 20 விநாடி ஓட்டு", ["start_pump", "get_sensor_data"], {}),
         ("offtopic", "நீ என்ன செய்வாய்?", ["NONE", "get_sensor_data", "get_disease_risks"], {}),
         ("offtopic", "What can you do?", ["NONE", "get_sensor_data", "get_disease_risks"], {}),
         ("care", "துளசியை எங்கே வைக்க வேண்டும்?", ["NONE", "get_sensor_data", "get_disease_info"], {}),
         ("care", "How often should I water tulsi?", ["NONE", "get_sensor_data", "get_disease_info"], {}),
         ("care", "வேப்ப எண்ணெய் தெளிக்கலாமா?", ["NONE", "get_disease_info", "get_disease_risks", "get_sensor_data"], {}),
         ("stale", "போர்டு தகவல் அனுப்புகிறதா?", SENS, {"words_any": STALE_WORDS}),
         ("fault", "மண் சென்சார் எண் என்ன காட்டுகிறது?", SENS, {"words_any": SENSOR_WORDS}),
         ("fault", "What is the soil moisture?", SENS, {"words_any": SENSOR_WORDS}),
         ("empty", "ஈரப்பதம் என்ன?", SENS, {"no_numbers": True}),
         ("follow2", "அடுத்த அறுவடை எப்போது?", ["NONE", "get_market_advice", "get_sensor_data", "get_disease_info"], {}),
         ("care", "மழைக்காலத்தில் துளசியை எப்படி காப்பது?", ["NONE", "get_disease_info", "get_disease_risks", "get_forecast", "get_sensor_data"], {})]
extra.append(("pump", "தண்ணீர் விடு", ["start_pump", "get_sensor_data"], {}))
WORLD_OF = {"stale": "stale", "fault": "sensor_fault", "empty": "empty"}
while len(cases) < 200 and extra:
    t, q, tools, kw = extra.pop(0)
    add(t, WORLD_OF.get(t, "normal"), [q], tools, **kw)
add("schedule", "normal", ["இன்று மாலை 6 மணிக்கு என்னை அழை", "நாளை காலை 7 மணிக்கு அழைக்கவும்",
                           "Call me today at 6 pm", "Jarvis, call me tomorrow at 8 am"], ["schedule_call"])
assert len(cases) == 204, len(cases)
out = {"note": "204-case Jarvis Q&A (16 hand-made + generated phrasings). Same checks as qa_set.json.",
       "worlds": worlds, "cases": cases}
(J / "qa_set_200.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print("cases", len(cases))
