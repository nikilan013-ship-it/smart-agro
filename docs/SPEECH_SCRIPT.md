# Smart Agro — exhibition speech (version 3, Tamil + English)
## Topic: IKS-based Sustainable Agriculture and Herbal Medicine
**Speakers:** Nikilan (N) speaks **Tamil**, Srikkash (S) speaks **English**, alternating, so every visitor follows. About 3 minutes at a calm pace.
Lines in *italics* are actions. Practise the demos with the real board + phone.
Every fact below comes from our project or our sources (TNAU Agritech, CIMAP). Do not add other numbers on stage.
*Tamil lines need one read-aloud check; change any word so it sounds like you.*

---

### 1. Hook (20 s)
**N:** வணக்கம். துளசி, கற்பூரவல்லி, கற்றாழை, புதினா — இந்த மூலிகைகள் துளசி மாடத்திலும், வீட்டுத் தோட்டத்திலும், மொட்டை மாடியிலும், வயலிலும் வளர்கின்றன. சித்தா மற்றும் ஆயுர்வேதத்தில் இவை பாரம்பரியமாகப் பயன்படுகின்றன.
**S:** This is the Indian Knowledge System, IKS, still living with us. Our question: can technology *protect* this knowledge, instead of replacing it?

### 2. The problem (20 s)
**N:** ஒரு தொட்டியோ ஒரு வயலோ, மூலிகைகளுக்கு சரியான நேரத்தில் பராமரிப்பு தேவை. அதிக தண்ணீர் வேரை அழுக வைக்கும். ஈரமான இரவுகள் பூஞ்சையைக் கொண்டு வரும். இலை மஞ்சளாகும் போது, தாமதமாகிவிடும்.
**S:** And a sick plant gives poor medicine. People often answer with chemicals and extra water. That is not sustainable.

### 3. How our model works (35 s) — point at each part
**N:** *(point, left to right)* இது எங்கள் மாதிரி. **ஒன்று:** செடியின் அருகே சென்சார்கள்: வெப்பநிலை, ஈரப்பதம், மண் ஈரம், மழை. **இரண்டு:** இந்த சிறிய ESP8266 பலகை அவற்றைப் படித்து, சில விநாடிகளுக்கு ஒருமுறை மேகத்துக்கு (Firebase) அனுப்புகிறது. **மூன்று:** இந்த ரிலே மற்றும் சிறிய பம்ப், தனி பாதுகாப்பான மின்சாரத்தில் தண்ணீர் ஊற்றுகிறது.
**S:** *(hold up the phone)* **Four:** our app reads the cloud and turns numbers into simple Tamil. **Five:** our AI assistant, **மூலிகை நண்பன், "herb friend"**, uses Google's Gemini, but only with our real sensor data. And the safety rules live inside the board, not in the app.
**S:** *(tap the plant name at the top)* The app is a herbal garden: tulsi, karpooravalli, aloe vera and mint, at home or on a farm. Tulsi is connected today; each new board makes one more herb live.

### 4. Demo 1: water only when needed (25 s)
*(S shows Home; touch the soil sensor with a wet tissue, then dry)*
**S:** Watch the soil value change live.
**N:** மண் உண்மையிலேயே காய்ந்தால் மட்டும் — தொடர்ந்து மூன்று முறை — பலகை தானாகவே தண்ணீர் ஊற்றும். மழை பெய்தாலோ, சென்சார் பழுதானாலோ ஊற்றாது. பழக்கத்தால் அல்ல, தேவையால் மட்டும். இதுதான் நிலையான விவசாயம்.

### 5. Demo 2: மூலிகை நண்பன் (35 s)
*(N presses the mic in the மூலிகை நண்பன் tab)*
**N:** «செடிக்கு தண்ணீர் தேவையா?»
*(It answers aloud in Tamil from the real soil reading)*
**S:** It does not guess. It reads the live sensors, and the app checks that every number it speaks comes from real data.
**N:** *(More → test call; the phone rings)* முக்கியமான பிரச்சனை — சென்சார் பழுது, பலகை அமைதி, அதிக நோய் அபாயம் — என்றால், மூலிகை நண்பன் எங்களுக்கு போன் செய்து தமிழில் சொல்லும். சிறிய பிரச்சனைகள் தனி ஒலியுடன் எச்சரிக்கையாக வரும்.
**S:** It also calls with a weekly report, and at any time we ask, like «இன்று மாலை 6 மணிக்கு அழை» — call me today at 6 pm.

### 6. Demo 3: leaf health, the organic way (30 s)
*(S photographs a tulsi leaf in the Camera tab)*
**S:** The AI looks at the photo *and* the sensor data together. It says what the problem *may* be, how sure it is, and an **organic** remedy from our checked list.
**N:** வேம்பு போன்ற இயற்கை தீர்வுகள் மட்டும்; ரசாயனம் இல்லை. நோய்கள் பக்கத்தில் துளசியின் 12 பிரச்சனைகளும் இன்றைய அபாயமும் தெரியும். TNAU படி, முதல் அறுவடை 90 நாட்களில், பிறகு 75 நாட்களுக்கு ஒருமுறை.

### 7. Safety and trust (20 s)
**N:** பம்ப் அதிகபட்சம் 20 விநாடி மட்டுமே ஓடும்; பிறகு 10 நிமிடம் ஓய்வு. இந்த விதி பலகைக்குள்ளேயே உள்ளது; எந்த ஆப்பும் AI-யும் மாற்ற முடியாது.
**S:** We give risk alerts, never a medical or plant diagnosis. We tested it with more than seven hundred automated tests, and two hundred Tamil and English questions to the real AI.

### 8. Close (15 s)
**S:** Most of the work is automatic: watering, warnings, calls and weekly reports. If the phone app fails, the same dashboard opens in any browser.
**N:** எங்கள் முன்னோர்கள் இந்த மூலிகைகளை அறிவால் காத்தார்கள். நாங்கள் அறிவோடு தொழில்நுட்பத்தையும் சேர்த்துக் காக்கிறோம்.
**Both:** Smart Agro — பாரம்பரியமும் தொழில்நுட்பமும் சந்திக்கும் இடம். Where tradition meets technology. நன்றி! Thank you!

---

## Quick answers for judges (answer in the judge's language)
- **Where is IKS here? / இதில் IKS எங்கே?** Herbs used in Siddha and Ayurveda; tulsi maadam and kolam in our design; organic remedies like neem; watering by need, now measured by sensors; Tamil-first, so the knowledge stays in our language.
- **What makes it sustainable? / எப்படி நிலையானது?** Water only when the soil is really dry, organic remedies instead of chemicals, early warnings so fewer plants are lost, low-cost parts and free cloud services.
- **How is automatic watering safe? / தானியங்கி நீர் எப்படி பாதுகாப்பானது?** Dry below 30 % three readings in a row, 10 seconds, at least 30 minutes between automatic runs, at most 6 a day, never in rain or with a broken sensor; plus the board's hard limit of 20 s and a 10 minute rest.
- **When does it call? / எப்போது அழைக்கும்?** Important problems (above 60 %) ring like a phone call: two broken sensors, the soil sensor broken, the board silent for 10 minutes, a high disease risk. Smaller ones (rain sensor only, a medium risk) come as an alert with its own sound. It also calls for the weekly report and at times you set. (It rings while the app is open or in recent apps.)
- **Is the AI always right? / AI எப்போதும் சரியா?** No. In our test of 204 questions it answered 198 correctly, and we fixed the rest. It says "possible", shows confidence, uses only sensor data, and suggests an agriculture officer for serious cases.
- **Does tulsi cure diseases? / துளசி நோயைக் குணமாக்குமா?** "These herbs are *traditionally used* in Siddha and Ayurveda. Our project grows healthy medicinal plants; medical advice must come from a doctor." / «இவை சித்தா, ஆயுர்வேதத்தில் பாரம்பரியமாகப் பயன்படுகின்றன. மருத்துவ ஆலோசனை மருத்துவரிடம் மட்டுமே.»
- **What if Wi-Fi fails? / வைஃபை போனால்?** The pump turns OFF automatically, and the assistant falls back to offline Tamil answers.
- **Other plants? / மற்ற செடிகள்?** Four herbs are in the list with basic care facts from TNAU (none yet for karpooravalli); only tulsi has a board today. Each new board makes one more plant live.

## Stage checklist (5 min before)
1. Board powered, phone online, app logged in, volume up.
2. Home shows "updated … ago" (green), not "board silent".
3. மூலிகை நண்பன் tab: tap one suggestion once to warm up.
4. Keep one tulsi leaf + wet tissue ready.
5. Backup: website https://smart-agro-10ae4.web.app on a laptop; offline answers if the internet is down.
