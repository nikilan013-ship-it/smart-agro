# Smart Agro — exhibition speech (version 2)
## Topic: IKS-based Sustainable Agriculture and Herbal Medicine
**Speakers:** Nikilan (N) and Srikaash (S) · about 660 words ≈ 4 min at a calm pace (3 min 40 s without 6c). Sections 6b, 6c and the judge answers marked NEW/UPDATED are new (6c updated 2026-11-27: positive market story, live prices card); every other line is unchanged from the version you memorised.
Lines in *italics* are actions. Practise the demos with the real board + phone.
Every fact below comes from our project or our sources (TNAU Agritech, CIMAP). Do not add other numbers on stage.

---

### 1. Hook: herbs our grandparents knew (20 s)
**N:** Tulsi, karpooravalli, kattralai, pudhina: these herbs grow in a tulsi maadam, a kitchen garden, a terrace or a farm. Siddha and Ayurveda traditionally use them.
**S:** That is Indian Knowledge System, IKS, living with us. Our question: can technology *protect* this knowledge, instead of replacing it?

### 2. The problem (20 s)
**S:** Whether it is one pot or a whole farm, herbal plants need care at the right time. Too much water rots the roots. Humid nights bring fungus. By the time leaves turn yellow, it is late, and a sick plant gives poor medicine.
**N:** And people often answer with chemicals and extra water. That is not sustainable.

### 3. How our model works (35 s) — point at each part
**N:** *(point, left to right)* This is our working model. **One:** sensors at the plant, here our tulsi: temperature and humidity, soil moisture, and rain. **Two:** this small ESP8266 board reads them and sends live values to the cloud, Firebase, every few seconds. **Three:** this relay and small pump water the plant, on their own safe low-voltage supply.
**S:** *(hold up the phone)* **Four:** our app reads the cloud and turns numbers into simple Tamil. **Five:** our AI assistant, மூலிகை நண்பன், uses Google's Gemini to answer and to look at leaf photos, but only from our real sensor data. And the safety rules live inside the board, not in the app.
**S:** *(tap the plant name at the top)* The app is a herbal garden: tulsi, karpooravalli, aloe vera and mint, at home or on a farm. Tulsi is connected today; when we add a board to another herb, it gets the same care. Even our design uses the kolam pattern.

### 4. Demo 1: water only when it is needed (25 s)
*(S shows Home; touch the soil sensor with a wet tissue, then dry)*
**S:** Watch the soil value change live. The board waters by itself only when the soil is really dry three times in a row, never when it is raining, and never if a sensor reading is broken.
**N:** No watering by habit, only by need. That saves water: sustainable agriculture.

### 5. Demo 2: Mooligai Nanban, our herb friend (35 s)
*(N presses the mic in the Mooligai Nanban tab)*
**N:** «செடிக்கு தண்ணீர் தேவையா?»
*(It answers aloud in Tamil from the real soil reading)*
**N:** We named our AI assistant மூலிகை நண்பன், herb friend. It does not guess. It reads the live sensors, and the app checks that every number it speaks comes from real data.
**S:** And it is proactive. *(More → test call; the phone rings)* For important problems, like a broken sensor, a silent board or a high disease risk, our herb friend phones us and explains in Tamil. Smaller problems come as an alert with its own sound, so it does not disturb us for nothing. It also gives a weekly report, and calls at any time we ask, like «இன்று மாலை 6 மணிக்கு அழை».

### 6. Demo 3: herbal plant health, the organic way (30 s)
*(S photographs a tulsi leaf in the Camera tab)*
**S:** Now the leaf. The AI looks at the photo *and* the sensor data together, and tells us what the problem *may* be, how sure it is, and an **organic** remedy, like neem or better airflow, from our checked list.
**N:** The Diseases screen shows twelve tulsi problems with today's risk. And harvest follows TNAU: first harvest at ninety days, then every seventy-five days.

### 6b. NEW — Demo 4: our ancestors' knowledge in the app (35 s)
*(S points at the Home screen card "இன்றைய பாரம்பரிய அறிவுரை")*
**S:** On the Home screen, every day, the app gives one traditional tip that matches the live sensors. If fungus risk rises, it says neem spray and airflow. If the soil is dry, water at dawn and mulch.
*(N opens More → Traditional knowledge (IKS))*
**N:** This screen keeps our ancestors' farming knowledge: Panchagavya, Jeevamirtham, neem spray, mulching, and Aadi pattam, the traditional planting season.
**N:** It also has a Tamil month calendar. Now it is Karthigai, so it says: spray neem on a dry day.
**S:** Under each one, the app shows how our sensors help it. Mulching keeps the soil wet longer, so our pump runs less. And our herb friend answers these questions in Tamil too.
*(S presses the small FLASH button on the board once; the pump runs 5 seconds)*
**S:** And no phone is needed to try it: one press on this button waters the plant for five seconds, with the same safety rules.

### 6c. UPDATED (data.gov.in key works) — Demo 5: market prices (20 s)
*(N opens the Market tab)*
**N:** For selling, we connected to the government's own mandi price data, Agmarknet, on data.gov.in, with our own free key. Every day it gives thousands of prices from Tamil Nadu markets.
**S:** The Market tab shows today's mandi prices for kitchen-garden crops like mint and coriander. *(If the card says "Prices not updated yet", skip this line.)*
**S:** Tulsi is special: it is grown and sold close to home, directly by the grower. So for tulsi we type our own local rate, and the farmer keeps the full price.
**N:** Then the app works out profit or loss, the break-even price, and the TNAU harvest days. Government data and traditional selling, working together.

### 7. Safety and trust (20 s)
**N:** The pump can run at most twenty seconds, then must rest ten minutes. That rule lives inside the board; no app or AI can override it.
**S:** We give risk alerts, never a medical or plant diagnosis. We tested it with more than seven hundred automated tests, and two hundred Tamil and English questions to the real AI.

### 8. Close (15 s)
**N:** Most of the work is automatic: watering, warnings, calls and weekly reports. If the phone app fails, the same dashboard opens in any browser. Next: boards for every herb and every farm, market prices and a farmer community.
**S:** Our ancestors protected these herbs with knowledge. We protect them with knowledge *and* technology.
**Both:** Smart Agro, where tradition meets technology. Thank you!

---

## Quick answers for judges
- **Where is IKS here?** Herbs used in Siddha and Ayurveda, grown in every Tamil home; tulsi maadam and kolam in our design; organic remedies like neem; watering by need (traditional wisdom) now measured by sensors; Tamil-first, so the knowledge stays in our language.
- **What makes it sustainable?** Water only when the soil is really dry, organic remedies instead of chemicals, early warnings so fewer plants are lost, low-cost parts and free cloud services.
- **How does automatic watering stay safe?** Dry below 30 % three readings in a row, 10 seconds, at least 30 minutes between automatic runs, at most 6 a day, never in rain or with a broken sensor; and the board's hard limit of 20 s and a 10 minute rest.
- **Why does the assistant call?** A broken sensor, the board silent for 10 minutes, or a high risk. It also calls for the weekly report and at times you set. (It rings while the app is open or in recent apps.)
- **Is the AI always right?** No. In our test of 204 questions it answered 198 correctly, and we fixed the rest. It says "possible", shows confidence, uses only sensor data, and suggests an agriculture officer for serious cases.
- **Does tulsi cure diseases?** Say: "These herbs are *traditionally used* in Siddha and Ayurveda. Our project grows healthy medicinal plants; medical advice must come from a doctor."
- **What if Wi-Fi fails?** The pump turns OFF automatically, and the assistant falls back to offline Tamil answers.
- **Other plants?** Four herbs are in the list; only tulsi has a board today. Each new board makes one more plant live.

- **NEW: Is the IKS screen proven?** Practices are from TNAU's organic farming pages; we show no recipe amounts and say "ask your agriculture officer". Herbal uses are marked "traditional use, not medical advice". Thirukkural 20: «நீரின்றி அமையாது உலகு» — without water, the world cannot go on.
- **NEW: Why does the website say the AI works only in the phone app?** For safety the AI is locked to our own phone app (Firebase App Check), so nobody can misuse it from a public web page. The website shows live data for emergencies.

- **NEW: Can I try it without the phone?** Yes: press the small FLASH button on the board once. It waters for 5 seconds, through the same safety rules. Press again within 10 minutes and the light flashes 3 times: "resting, refused".
- **NEW: What does the board light mean?** One short blink every 2 s = all good. Double blink = a sensor reading is broken. Steady = pump on. Fast blink = looking for Wi-Fi.
- **NEW: Tamil month calendar?** The IKS screen shows this Tamil month (now Karthigai) and what to do for the herbs, from Chithirai to Panguni.

- **NEW: How is the whole app IKS-based?** Home shows "Today's traditional tip", picked from the live risk (neem for fungus, mulching for dry soil, a cloth cover for cold, drainage like a raised tulsi maadam) or from the Tamil month. Every disease remedy has its traditional tip, each herb page shows its traditional use, and மூலிகை நண்பன் adds the matching traditional practice to its advice.

- **UPDATED: Where do the prices come from?** Agmarknet, the government's daily mandi price data, through data.gov.in with our own free key. We tested it and it works. Tulsi is sold directly by growers, not through mandis, so for tulsi the app uses the grower's own local rate. The key is kept secret on our PC, never inside the app.
- **NEW: Is the mandi price live in the app?** Yes. A small script on our PC fetches the day's Tamil Nadu prices and saves them to our Firebase; the Market tab shows them with the date. The key never goes into the app. If prices are not updated, the app says so honestly and never shows a made-up number.

## Stage checklist (5 min before)
1. Board powered, phone online, app logged in, volume up.
2. Home shows "updated … ago" (green), not "board silent".
3. Mooligai Nanban tab: tap one suggestion once to warm up.
4. Keep one tulsi leaf + wet tissue ready.
4b. Board light: one short blink every 2 s means ready. Do not hold FLASH for 3 s (that opens Wi-Fi setup).
5. Backup: website https://smart-agro-10ae4.web.app on a laptop; offline answers if the internet is down.

*Please read the Tamil lines and the whole speech aloud once, and change any words so they sound like you.*
