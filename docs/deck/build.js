// Smart Agro exhibition deck v2 (pptxgenjs). Output: docs/Smart-Agro-Exhibition.pptx
// Real app screenshots (docs/media/screens), the assistant's new name, new features.
const path = require("path");
const fs = require("fs");
const pptxgen = require("pptxgenjs");
const sharp = require("sharp");
const React = require("react");
const ReactDOMServer = require("react-dom/server");
const md = require("react-icons/md");
const { applyTheme } = require(process.env.PPTX_SKILL + "/scripts/apply_theme.js");

const PROJECT = process.env.PROJECT;
const OUT = path.resolve(PROJECT, "docs", "Smart-Agro-Exhibition.pptx");
const SHOTS = path.resolve(PROJECT, "docs", "media", "screens");

const THEME = {
  name: "Smart Agro Herbs",
  headFontFace: "Cambria",
  bodyFontFace: "Calibri",
  colors: {
    dk1: "1C2620", lt1: "FFFFFF", dk2: "141B17", lt2: "F2F5F0",
    accent1: "2E6B3F", accent2: "B8860B", accent3: "C0392B", accent4: "2F6F8F",
    accent5: "5BD27A", accent6: "5B6B60", hlink: "2E6B3F", folHlink: "141B17",
  },
};
const HEX = THEME.colors;

async function iconPng(Icon, color, size = 256) {
  const svg = ReactDOMServer.renderToStaticMarkup(React.createElement(Icon, { color: "#" + color, size }));
  const buf = await sharp(Buffer.from(svg)).png().toBuffer();
  return "image/png;base64," + buf.toString("base64");
}

async function kolamPng(w, h, color, alpha) {
  const gap = 36, r = gap / 2;
  let s = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}">`;
  for (let y = 0; y <= h + gap; y += gap) {
    for (let x = 0; x <= w + gap; x += gap) {
      s += `<circle cx="${x}" cy="${y}" r="2.4" fill="#${color}" fill-opacity="${alpha}"/>`;
      if (((x / gap) + (y / gap)) % 2 === 0) {
        s += `<path d="M${x} ${y - r} L${x + r} ${y} L${x} ${y + r} L${x - r} ${y} Z" fill="none" stroke="#${color}" stroke-opacity="${alpha * 0.7}" stroke-width="1.4"/>`;
      }
    }
  }
  s += "</svg>";
  const buf = await sharp(Buffer.from(s)).png().toBuffer();
  return "image/png;base64," + buf.toString("base64");
}

// A screenshot inside a dark phone frame with rounded corners (PNG with alpha).
const phoneCache = {};
async function phonePng(file, cropTop = 0, cropH = null) {
  const key = file + cropTop + cropH;
  if (phoneCache[key]) return phoneCache[key];
  const src = sharp(path.join(SHOTS, file));
  const meta = await src.metadata();
  const h = cropH ?? meta.height - cropTop;
  const shot = await sharp(path.join(SHOTS, file)).extract({ left: 0, top: cropTop, width: meta.width, height: h }).toBuffer();
  const pad = 36, rOuter = 110, rInner = 78;
  const W = meta.width + pad * 2, H = h + pad * 2;
  const innerMask = Buffer.from(`<svg width="${meta.width}" height="${h}"><rect width="${meta.width}" height="${h}" rx="${rInner}" ry="${rInner}"/></svg>`);
  const rounded = await sharp(shot).composite([{ input: innerMask, blend: "dest-in" }]).png().toBuffer();
  const frame = Buffer.from(`<svg width="${W}" height="${H}"><rect width="${W}" height="${H}" rx="${rOuter}" ry="${rOuter}" fill="#0E1310"/></svg>`);
  const buf = await sharp(frame).composite([{ input: rounded, left: pad, top: pad }]).png().toBuffer();
  const out = { data: "image/png;base64," + buf.toString("base64"), ratio: H / W };
  phoneCache[key] = out;
  return out;
}

(async () => {
  const pres = new pptxgen();
  pres.layout = "LAYOUT_WIDE"; // 13.333 x 7.5
  pres.title = "Smart Agro";
  pres.author = "Nikilan and Srikaash";
  pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
  const C = pres.SchemeColor;

  const kolamDark = await kolamPng(1600, 900, "F2F5F0", 0.12);
  const kolamCorner = await kolamPng(520, 380, "2E6B3F", 0.18);

  pres.defineSlideMaster({
    title: "Band",
    background: { color: HEX.dk2 },
    objects: [{ image: { data: kolamDark, x: 0, y: 0, w: 13.333, h: 7.5 } }],
    slideNumber: { x: 12.4, y: 6.95, w: 0.6, h: 0.3, color: "A9B8AD", fontSize: 10 },
  });
  pres.defineSlideMaster({
    title: "Content",
    background: { color: HEX.lt2 },
    objects: [
      { image: { data: kolamCorner, x: 10.73, y: 0, w: 2.6, h: 1.9 } },
      { text: { text: "Smart Agro", options: { x: 0.6, y: 6.95, w: 4, h: 0.3, fontSize: 10, color: HEX.accent6, margin: 0 } } },
    ],
    slideNumber: { x: 12.4, y: 6.95, w: 0.6, h: 0.3, color: HEX.accent6, fontSize: 10 },
  });

  const title = (slide, t, sub) => {
    slide.addText(t, { x: 0.6, y: 0.45, w: 10, h: 0.8, fontFace: "Cambria", fontSize: 34, bold: true, color: C.text2, margin: 0, isTextBox: true, objectName: "Title" });
    if (sub) slide.addText(sub, { x: 0.6, y: 1.22, w: 10.2, h: 0.5, fontSize: 17, color: C.accent6, margin: 0, isTextBox: true, objectName: "Subtitle" });
  };
  const iconCircle = async (slide, Icon, x, y, d = 0.75, fill = HEX.accent1) => {
    slide.addShape(pres.shapes.OVAL, { x, y, w: d, h: d, fill: { color: fill }, line: { color: fill }, objectName: "Icon circle" });
    slide.addImage({ data: await iconPng(Icon, "FFFFFF"), x: x + d * 0.22, y: y + d * 0.22, w: d * 0.56, h: d * 0.56, objectName: "Icon" });
  };
  const card = (slide, x, y, w, h, name, fill = "FFFFFF") =>
    slide.addShape(pres.shapes.ROUNDED_RECTANGLE, {
      x, y, w, h, rectRadius: 0.12, fill: { color: fill }, line: { color: "D6DED3", width: 1 }, objectName: name,
    });
  // Phone screenshot of width w (inches) at x, y; returns its height.
  const phone = async (slide, file, x, y, w, name, cropTop = 0, cropH = null) => {
    const p = await phonePng(file, cropTop, cropH);
    slide.addImage({ data: p.data, x, y, w, h: w * p.ratio, objectName: name, altText: name });
    return w * p.ratio;
  };
  const bullets = (slide, items, x, y, w, h, size = 15) =>
    slide.addText(items.map((t, i) => ({ text: t, options: { bullet: true, breakLine: i < items.length - 1 } })),
      { x, y, w, h, fontSize: size, color: HEX.dk1, paraSpaceAfter: 8, valign: "top", margin: 0, isTextBox: true });

  // ---- 1. Title ----
  pres.addSection({ title: "Opening" });
  let s = pres.addSlide({ masterName: "Band", sectionTitle: "Opening" });
  s.addText("IKS-based Sustainable Agriculture and Herbal Medicine", { x: 0.9, y: 1.2, w: 8, h: 0.5, fontSize: 18, color: "E0B23A", margin: 0, isTextBox: true });
  s.addText("Smart Agro", { x: 0.9, y: 1.75, w: 8, h: 1.4, fontFace: "Cambria", fontSize: 72, bold: true, color: "F2F5F0", margin: 0, isTextBox: true });
  s.addText("மூலிகைகளை அறிவும் தொழில்நுட்பமும் சேர்ந்து காக்கின்றன", { x: 0.9, y: 3.25, w: 7.6, h: 1.0, fontSize: 24, color: "F2F5F0", margin: 0, isTextBox: true });
  s.addText("Sensors, a small board and a Tamil AI helper look after herbal plants in a pot, a kitchen garden or a farm", { x: 0.9, y: 4.35, w: 7.4, h: 0.8, fontSize: 16, color: "A9B8AD", margin: 0, isTextBox: true });
  s.addText("Team: Nikilan and Srikaash", { x: 0.9, y: 5.85, w: 7, h: 0.45, fontSize: 18, bold: true, color: "E0B23A", margin: 0, isTextBox: true });
  await phone(s, "01-home.png", 9.35, 0.6, 2.9, "Home screen");
  s.addNotes("N: Tulsi, karpooravalli, kattralai, pudhina: these herbs grow in a tulsi maadam, a kitchen garden, a terrace or a farm. Siddha and Ayurveda traditionally use them. S: That is the Indian Knowledge System, IKS, living with us. Our question: can technology protect this knowledge, instead of replacing it?");

  // ---- 2. IKS ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Opening" });
  title(s, "Rooted in Indian Knowledge Systems", "Herbs cared for in Tamil homes and farms for generations");
  const iks = [
    [md.MdOutlineLocalFlorist, "Herbal medicine", "Tulsi, karpooravalli, aloe vera and mint are traditionally used in Siddha and Ayurveda. A healthy plant gives better herb."],
    [md.MdOutlineHome, "Tulsi maadam and kolam", "Daily care at the centre of the home. The kolam dot pattern is the design motif of our app, posters and slides."],
    [md.MdOutlineEco, "Organic remedies", "Neem-based sprays, airflow, watering at the root: low-chemical care from TNAU guidance."],
    [md.MdOutlineTranslate, "Knowledge in Tamil", "Our assistant மூலிகை நண்பன் speaks Tamil, so the knowledge stays in our own language."],
  ];
  for (let i = 0; i < iks.length; i++) {
    const x = 0.6 + (i % 2) * 6.15, y = 2.05 + Math.floor(i / 2) * 2.2;
    card(s, x, y, 5.95, 1.95, "IKS card " + (i + 1));
    await iconCircle(s, iks[i][0], x + 0.3, y + 0.3, 0.8, i === 2 ? HEX.accent2 : HEX.accent1);
    s.addText(iks[i][1], { x: x + 1.35, y: y + 0.25, w: 4.4, h: 0.45, fontSize: 18, bold: true, color: C.text1, margin: 0, isTextBox: true });
    s.addText(iks[i][2], { x: x + 1.35, y: y + 0.72, w: 4.4, h: 1.05, fontSize: 14, color: C.accent6, margin: 0, isTextBox: true });
  }
  s.addNotes("Explain IKS: herbs traditionally used in Siddha and Ayurveda (no medical claims), tulsi maadam and kolam, organic remedies, Tamil language. Our project protects this knowledge with technology.");

  // ---- 3. Problem ----
  pres.addSection({ title: "Problem and solution" });
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Problem and solution" });
  title(s, "The problem", "One pot or a whole farm: herbal plants need care at the right time");
  const probs = [
    [md.MdOutlineWaterDrop, "Too much or too little water", "Watering by habit wastes water and rots roots (TNAU: tulsi and aloe do not tolerate waterlogging)."],
    [md.MdOutlineNightsStay, "Fungus on humid nights", "Wet leaves and high humidity overnight let mildew spread while everyone sleeps."],
    [md.MdOutlineVisibility, "Late signs, chemical fixes", "Yellow leaves appear late; quick chemical sprays are not sustainable."],
  ];
  for (let i = 0; i < probs.length; i++) {
    const y = 2.2 + i * 1.45;
    await iconCircle(s, probs[i][0], 0.6, y, 0.8, i === 1 ? HEX.accent4 : HEX.accent1);
    s.addText(probs[i][1], { x: 1.65, y: y - 0.02, w: 6.6, h: 0.45, fontSize: 20, bold: true, color: C.text1, margin: 0, isTextBox: true });
    s.addText(probs[i][2], { x: 1.65, y: y + 0.43, w: 6.6, h: 0.6, fontSize: 15, color: C.accent6, margin: 0, isTextBox: true });
  }
  card(s, 8.8, 2.2, 3.9, 3.7, "Quote card");
  s.addText([
    { text: "A sick plant gives poor medicine.", options: { breakLine: true } },
    { text: "Nobody can watch it all day.", options: { breakLine: true } },
    { text: " ", options: { breakLine: true } },
    { text: "Smart Agro can.", options: { bold: true, color: HEX.accent1 } },
  ], { x: 9.15, y: 2.5, w: 3.3, h: 3.1, fontFace: "Cambria", fontSize: 22, color: HEX.dk1, valign: "middle", margin: 0, isTextBox: true });
  s.addNotes("S: Whether it is one pot or a whole farm, herbal plants need care at the right time. Too much water rots the roots. Humid nights bring fungus. By the time leaves turn yellow, it is late, and a sick plant gives poor medicine. N: And people often answer with chemicals and extra water. That is not sustainable.");

  // ---- 4. How our model works ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Problem and solution" });
  title(s, "How our model works", "Point at each part of the working model");
  const flow = [
    [md.MdOutlineSensors, "1  Sensors", "Temperature, humidity, soil moisture and rain at the plant"],
    [md.MdOutlineMemory, "2  ESP8266 board", "Reads them and sends live values every few seconds"],
    [md.MdOutlineCloud, "3  Firebase cloud", "Stores live values and history securely"],
    [md.MdOutlinePhoneAndroid, "4  App + மூலிகை நண்பன்", "Tamil dashboard; Gemini answers only from the data"],
    [md.MdOutlineWaterDrop, "5  Safe pump", "Relay and a small pump on their own low-voltage supply"],
  ];
  const fw = 2.15, gap = 0.36, fx0 = 0.6, fy = 2.4;
  for (let i = 0; i < flow.length; i++) {
    const x = fx0 + i * (fw + gap);
    card(s, x, fy, fw, 2.75, "Flow step " + (i + 1));
    await iconCircle(s, flow[i][0], x + fw / 2 - 0.4, fy + 0.3, 0.8, i === 3 ? HEX.accent2 : HEX.accent1);
    s.addText(flow[i][1], { x: x + 0.12, y: fy + 1.25, w: fw - 0.24, h: 0.55, fontSize: 15, bold: true, color: C.text1, align: "center", margin: 0, isTextBox: true });
    s.addText(flow[i][2], { x: x + 0.15, y: fy + 1.8, w: fw - 0.3, h: 0.8, fontSize: 12.5, color: C.accent6, align: "center", margin: 0, isTextBox: true });
    if (i < flow.length - 1) {
      s.addShape(pres.shapes.CHEVRON, { x: x + fw + 0.07, y: fy + 1.18, w: 0.22, h: 0.36, fill: { color: HEX.accent2 }, line: { color: HEX.accent2 }, objectName: "Arrow" });
    }
  }
  s.addText("Safety rules live inside the board itself: no app, cloud or AI can override them.", { x: 0.6, y: 5.6, w: 12, h: 0.5, fontSize: 16, color: C.text2, margin: 0, isTextBox: true });
  s.addNotes("N (point left to right): This is our working model. One: sensors at the plant: temperature and humidity, soil moisture, and rain. Two: this small ESP8266 board reads them and sends live values to the cloud, Firebase, every few seconds. Three: this relay and small pump water the plant, on their own safe low-voltage supply. S: Four: our app reads the cloud and turns numbers into simple Tamil. Five: our AI assistant, மூலிகை நண்பன், uses Google's Gemini, but only with our real sensor data.");

  // ---- 5. Hardware ----
  pres.addSection({ title: "Build" });
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Build" });
  title(s, "The hardware", "Low-cost parts, wired and tested on the real board");
  const circuit = fs.readFileSync(path.join(PROJECT, "docs", "circuit", "Smart-Agro-Circuit.png"));
  s.addImage({ data: "image/png;base64," + circuit.toString("base64"), x: 0.6, y: 1.9, w: 7.6, h: 4.75, objectName: "Circuit diagram", altText: "Circuit diagram" });
  bullets(s, [
    "ESP8266 NodeMCU: reads sensors, talks to Firebase over HTTPS",
    "DHT11 on D4: air temperature and humidity",
    "Capacitive soil sensor v2 on A0: soil moisture",
    "Rain-drop sensor on D5: is it raining?",
    "Relay on D1 + DC pump on its own battery: never mains power",
  ], 8.55, 2.0, 4.2, 4.0, 14);
  s.addText("Wi-Fi can be changed on site from a phone, using the board's own setup hotspot.", { x: 8.55, y: 6.0, w: 4.2, h: 0.6, fontSize: 12, color: C.accent6, margin: 0, isTextBox: true });
  s.addNotes("Point to the real board on the table while explaining each part. Pins as wired on our prototype.");

  // ---- 6. Live dashboard ----
  pres.addSection({ title: "Features" });
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "Live dashboard", "Numbers become early warnings, in Tamil");
  await phone(s, "01-home.png", 0.9, 1.85, 2.15, "Home screen");
  await phone(s, "03-home-risks-history.png", 3.45, 1.85, 2.15, "Risks and history");
  const stats = [["Live", "values every few seconds"], ["12", "tulsi disease and stress rules"], ["7 days", "of history graphs, plus 24 hours"]];
  for (let i = 0; i < stats.length; i++) {
    const y = 1.95 + i * 1.45;
    card(s, 6.4, y, 6.3, 1.25, "Stat " + (i + 1));
    s.addText(stats[i][0], { x: 6.65, y: y + 0.12, w: 2.3, h: 1.0, fontFace: "Cambria", fontSize: 40, bold: true, color: i === 1 ? HEX.accent2 : HEX.accent1, valign: "middle", margin: 0, isTextBox: true });
    s.addText(stats[i][1], { x: 9.0, y: y + 0.12, w: 3.5, h: 1.0, fontSize: 16, color: C.accent6, valign: "middle", margin: 0, isTextBox: true });
  }
  s.addText("A risk alert, never a diagnosis. If the board stops sending, the app says so and marks values as old.", { x: 6.4, y: 6.3, w: 6.3, h: 0.5, fontSize: 13, color: C.text1, margin: 0, isTextBox: true });
  s.addNotes("S (phone up, wet tissue on the soil sensor): Watch the soil value change live. The app checks twelve tulsi disease and stress rules and warns early. It is a risk alert, not a diagnosis.");

  // ---- 7. Water only when needed + weather ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "Water only when it is needed", "Automatic, weather-aware, and always inside the safety limits");
  await phone(s, "02-home-pump-forecast.png", 0.9, 1.85, 2.15, "Pump control and forecast");
  const rules = [
    ["< 30 %", "Soil counts as dry below 30 %, read 3 times in a row"],
    ["10 s", "One short drink per automatic run"],
    ["30 min", "At least 30 minutes between automatic runs; at most 6 a day"],
    ["Rain", "Never while it rains, or when the forecast gives 70 % or more in the next 6 hours"],
    ["Sensor", "A missing or broken soil reading never waters"],
    ["Manual", "Water now from Home: 5, 10 or 20 s, always confirmed on a sentence screen"],
  ];
  for (let i = 0; i < rules.length; i++) {
    const y = 1.95 + i * 0.75;
    s.addText(rules[i][0], { x: 3.9, y, w: 1.4, h: 0.6, fontSize: 17, bold: true, color: HEX.accent1, valign: "middle", margin: 0, isTextBox: true });
    s.addText(rules[i][1], { x: 5.35, y, w: 4.3, h: 0.6, fontSize: 14, color: HEX.dk1, valign: "middle", margin: 0, isTextBox: true });
  }
  card(s, 9.95, 1.95, 2.8, 4.4, "Harvest card");
  s.addText("Harvest (TNAU)", { x: 10.2, y: 2.15, w: 2.4, h: 0.4, fontSize: 15, bold: true, color: HEX.dk2, margin: 0, isTextBox: true });
  s.addText("90", { x: 10.2, y: 2.6, w: 2.4, h: 0.8, fontFace: "Cambria", fontSize: 44, bold: true, color: HEX.accent2, margin: 0, isTextBox: true });
  s.addText("days to the first tulsi harvest", { x: 10.2, y: 3.4, w: 2.4, h: 0.55, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true });
  s.addText("75", { x: 10.2, y: 4.05, w: 2.4, h: 0.8, fontFace: "Cambria", fontSize: 44, bold: true, color: HEX.accent1, margin: 0, isTextBox: true });
  s.addText("days between later harvests", { x: 10.2, y: 4.85, w: 2.4, h: 0.55, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true });
  s.addText("Weather: Open-Meteo forecast for your district (CC BY 4.0)", { x: 3.9, y: 6.45, w: 8.8, h: 0.35, fontSize: 11, color: C.accent6, margin: 0, isTextBox: true });
  s.addNotes("S: Watch the soil value change live. The board waters by itself only when the soil is really dry three times in a row, never when it is raining, and never if a sensor reading is broken. It even pauses when the forecast says rain is coming. N: No watering by habit, only by need. That saves water: sustainable agriculture.");

  // ---- 8. Mooligai Nanban ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "மூலிகை நண்பன்: our herb friend", "A two-way Tamil voice assistant that answers from real data");
  await phone(s, "08-assistant-answer.png", 0.9, 1.85, 2.15, "Assistant answer");
  const jp = [
    [md.MdOutlineFactCheck, "Facts only from live data", "Tools for sensors, risks, history, forecast and care guides; the app checks every number it speaks."],
    [md.MdOutlineForum, "Real conversation", "Remembers the last topic: \"How do I fix it?\" just works."],
    [md.MdOutlineTranslate, "Always Tamil in a Tamil app", "Even when speech recognition writes Tamil in English letters."],
    [md.MdOutlineWifiOff, "Works offline too", "No internet? Basic Tamil answers from the same data."],
    [md.MdOutlineVerifiedUser, "Asks before watering", "Pump requests always need a tap to confirm."],
  ];
  for (let i = 0; i < jp.length; i++) {
    const y = 1.95 + i * 0.95;
    await iconCircle(s, jp[i][0], 3.9, y, 0.6);
    s.addText(jp[i][1], { x: 4.7, y: y - 0.05, w: 8, h: 0.38, fontSize: 16, bold: true, color: C.text1, margin: 0, isTextBox: true });
    s.addText(jp[i][2], { x: 4.7, y: y + 0.32, w: 8, h: 0.5, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true });
  }
  s.addNotes("N presses the mic: «செடிக்கு தண்ணீர் தேவையா?» It answers aloud in Tamil from the real soil reading. N: We named our AI assistant மூலிகை நண்பன், herb friend. It does not guess. It reads the live sensors, and the app checks that every number it speaks comes from real data.");

  // ---- 9. It calls you ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "It calls you", "Important problems ring like a phone call; smaller ones come as an alert sound");
  await phone(s, "15-call-ringing.png", 0.9, 1.85, 2.15, "Incoming call");
  await phone(s, "16-call-talking.png", 3.25, 1.85, 2.15, "Hands-free call");
  const tiers = [
    ["Call  (> 60 %)", "Two sensors or the soil sensor broken · board silent 10 min · high risk · the 24-hour AI check finds something urgent", HEX.accent3],
    ["Alert sound  (≤ 60 %)", "Only the rain sensor unclear · one stuck sensor · a medium risk", HEX.accent2],
    ["Calls you ask for", "Weekly report, Sunday 6 pm · «இன்று மாலை 6 மணிக்கு அழை»: any time you set", HEX.accent1],
  ];
  for (let i = 0; i < tiers.length; i++) {
    const y = 1.95 + i * 1.5;
    card(s, 5.85, y, 6.85, 1.3, "Tier " + (i + 1));
    s.addShape(pres.shapes.RECTANGLE, { x: 5.85, y: y + 0.15, w: 0.08, h: 1.0, fill: { color: tiers[i][2] }, line: { color: tiers[i][2] }, objectName: "Tier mark" });
    s.addText(tiers[i][0], { x: 6.15, y: y + 0.12, w: 6.4, h: 0.4, fontSize: 17, bold: true, color: tiers[i][2], margin: 0, isTextBox: true });
    s.addText(tiers[i][1], { x: 6.15, y: y + 0.52, w: 6.4, h: 0.7, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true });
  }
  s.addText("400 call situations tested: 200 must reach the owner, 200 must never ring as a call.", { x: 5.85, y: 6.45, w: 6.85, h: 0.35, fontSize: 12, color: C.text1, margin: 0, isTextBox: true });
  s.addNotes("S (More, then test call; the phone rings): For important problems, like a broken sensor, a silent board or a high disease risk, our herb friend phones us and explains in Tamil. Smaller problems come as an alert with its own sound, so it does not disturb us for nothing. It also gives a weekly report, and calls at any time we ask, like «இன்று மாலை 6 மணிக்கு அழை».");

  // ---- 10. Leaf health ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "Herbal plant health check", "Our own leaf photo + live sensors → possible problem + organic remedy");
  await phone(s, "10-camera-result.png", 0.9, 1.85, 2.15, "Camera result");
  await phone(s, "11-camera-result-advice.png", 3.5, 1.85, 2.15, "Remedy");
  const steps = [
    ["Take a photo", "One leaf, close up; a blurry photo asks for a retake"],
    ["Gemini looks", "Photo + live sensors + our list of 12 tulsi problems"],
    ["Possible issue", "Our leaf: possible spider mites / thrips, 75 %"],
    ["Organic remedy", "Spray water under the leaves; check for small insects; neem with an adult's help"],
  ];
  for (let i = 0; i < steps.length; i++) {
    const y = 1.95 + i * 1.08;
    s.addText(String(i + 1), { x: 6.4, y, w: 0.5, h: 0.5, fontFace: "Cambria", fontSize: 24, bold: true, color: HEX.accent2, margin: 0, isTextBox: true });
    s.addText(steps[i][0], { x: 7.0, y: y - 0.02, w: 5.7, h: 0.4, fontSize: 17, bold: true, color: C.text1, margin: 0, isTextBox: true });
    s.addText(steps[i][1], { x: 7.0, y: y + 0.38, w: 5.7, h: 0.6, fontSize: 13, color: C.accent6, margin: 0, isTextBox: true });
  }
  s.addText("Always \"may be\", never \"confirmed\". The remedy comes from our checked rules, not invented by the AI.", { x: 6.4, y: 6.3, w: 6.3, h: 0.5, fontSize: 13, color: C.text1, margin: 0, isTextBox: true });
  s.addNotes("S photographs a tulsi leaf: The AI looks at the photo and the sensor data together. It says what the problem may be, how sure it is, and an organic remedy from our checked list. N: The Diseases screen shows twelve tulsi problems with today's risk. And harvest follows TNAU: first harvest at ninety days, then every seventy-five days.");

  // ---- 11. Herb garden ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Features" });
  title(s, "A herbal garden, not just one plant", "Pick a herb at the top of Home; each new board makes one more herb live");
  await phone(s, "04-plant-dropdown.png", 0.9, 1.85, 2.15, "Plant list");
  await phone(s, "05-plant-aloe.png", 3.25, 1.85, 2.15, "Aloe vera care");
  await phone(s, "14-diseases.png", 5.6, 1.85, 2.15, "Diseases");
  bullets(s, [
    "Tulsi: connected today, with live data, risks and automatic watering",
    "Aloe vera and mint: basic care facts from TNAU Agritech pages",
    "Karpooravalli: listed honestly with \"no checked facts yet\" (TNAU has no page)",
    "Diseases screen: 12 tulsi problems with today's sensor risk and Tamil advice",
    "For a pot, a kitchen garden, a terrace or a farm",
  ], 8.2, 2.0, 4.5, 4.4, 14);
  s.addNotes("S: The app is a herbal garden: tulsi, karpooravalli, aloe vera and mint, at home or on a farm. Tulsi is connected today; each new board makes one more herb live.");

  // ---- 12. Safety ----
  pres.addSection({ title: "Trust" });
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Trust" });
  title(s, "Safe by design", "The board has the final word");
  const safe = [["20 s", "maximum pump run"], ["10 min", "rest between runs"], ["OFF", "on reboot, Wi-Fi loss or error"]];
  for (let i = 0; i < safe.length; i++) {
    const x = 0.6 + i * 4.1;
    card(s, x, 2.1, 3.8, 2.1, "Safety " + (i + 1));
    s.addText(safe[i][0], { x: x + 0.3, y: 2.3, w: 3.2, h: 1.0, fontFace: "Cambria", fontSize: 52, bold: true, color: HEX.accent1, margin: 0, isTextBox: true });
    s.addText(safe[i][1], { x: x + 0.3, y: 3.35, w: 3.2, h: 0.6, fontSize: 16, color: C.accent6, margin: 0, isTextBox: true });
  }
  const trust = [
    [md.MdOutlineLock, "Secure cloud rules: only our board writes readings; only the owner can request the pump or send the rain hint."],
    [md.MdOutlineKey, "No AI key inside the app: Gemini is reached through Firebase AI Logic + App Check."],
    [md.MdOutlineHealthAndSafety, "A risk alert, never a medical or plant diagnosis; serious cases go to the local agriculture officer."],
  ];
  for (let i = 0; i < trust.length; i++) {
    const y = 4.55 + i * 0.72;
    await iconCircle(s, trust[i][0], 0.6, y, 0.52, HEX.accent6);
    s.addText(trust[i][1], { x: 1.3, y, w: 11.4, h: 0.52, fontSize: 15, color: C.text1, valign: "middle", margin: 0, isTextBox: true });
  }
  s.addNotes("N: The pump can run at most twenty seconds, then must rest ten minutes. That rule lives inside the board; no app or AI can override it. S: We give risk alerts, never a medical or plant diagnosis.");

  // ---- 13. Tests ----
  s = pres.addSlide({ masterName: "Content", sectionTitle: "Trust" });
  title(s, "810 automated tests", "Every part is checked before it reaches the plant");
  s.addChart(pres.charts.BAR, [{
    name: "Tests",
    labels: ["Android app", "Digital twin (Python)", "Firebase rules", "Disease engine (Dart)", "Firmware safety"],
    values: [522, 128, 65, 57, 38],
  }], {
    x: 0.6, y: 1.9, w: 7.6, h: 4.8, barDir: "bar",
    chartColors: [HEX.accent1], showValue: true, dataLabelPosition: "outEnd", dataLabelColor: HEX.dk1, dataLabelFontSize: 13,
    dataLabelFontFace: "+mn-lt", catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
    catAxisLabelColor: HEX.dk1, catAxisLabelFontSize: 13, valAxisHidden: true,
    valGridLine: { style: "none" }, catGridLine: { style: "none" }, showLegend: false, showTitle: false,
    catAxisOrientation: "maxMin", objectName: "Tests chart",
  });
  card(s, 8.7, 1.95, 4.0, 4.6, "Examples card");
  s.addText([
    { text: "What the tests prove", options: { bold: true, fontSize: 17, color: HEX.dk2, breakLine: true } },
    { text: "A 60-second pump request stops at exactly 20 seconds", options: { bullet: true, breakLine: true } },
    { text: "Automatic watering never runs in rain or with a broken sensor", options: { bullet: true, breakLine: true } },
    { text: "The assistant is caught if it invents a number", options: { bullet: true, breakLine: true } },
    { text: "400 call situations: important ring, small ones only notify", options: { bullet: true, breakLine: true } },
    { text: "Real Gemini: 198 of 204 Tamil and English questions correct", options: { bullet: true } },
  ], { x: 8.95, y: 2.15, w: 3.55, h: 4.25, fontSize: 13.5, color: HEX.dk1, paraSpaceAfter: 7, valign: "top", margin: 0, isTextBox: true });
  s.addNotes("S: We tested it with more than seven hundred automated tests, and two hundred Tamil and English questions to the real AI.");

  // ---- 14. Close ----
  pres.addSection({ title: "Close" });
  s = pres.addSlide({ masterName: "Band", sectionTitle: "Close" });
  s.addText("Most of the work is automatic", { x: 0.9, y: 0.8, w: 8, h: 0.7, fontFace: "Cambria", fontSize: 34, bold: true, color: "F2F5F0", margin: 0, isTextBox: true });
  s.addText("Watering, warnings, calls and weekly reports. If the phone app fails, the same dashboard opens in any browser: smart-agro-10ae4.web.app", { x: 0.9, y: 1.55, w: 7.6, h: 0.9, fontSize: 16, color: "A9B8AD", margin: 0, isTextBox: true });
  const next = [
    [md.MdOutlineSensors, "A board for every herb and every farm"],
    [md.MdOutlineStorefront, "Live market prices for herbs"],
    [md.MdOutlineGroups, "A community of growers sharing what works"],
  ];
  for (let i = 0; i < next.length; i++) {
    const y = 2.75 + i * 0.8;
    await iconCircle(s, next[i][0], 0.9, y, 0.58, HEX.accent2);
    s.addText(next[i][1], { x: 1.7, y, w: 7, h: 0.58, fontSize: 19, color: "F2F5F0", valign: "middle", margin: 0, isTextBox: true });
  }
  s.addText("Our ancestors protected these herbs with knowledge. We protect them with knowledge and technology.", { x: 0.9, y: 5.25, w: 8.4, h: 0.9, fontFace: "Cambria", fontSize: 22, color: "E0B23A", margin: 0, isTextBox: true });
  s.addText("Smart Agro: where tradition meets technology  ·  Thank you  ·  Nikilan and Srikaash", { x: 0.9, y: 6.2, w: 9, h: 0.5, fontSize: 17, bold: true, color: "F2F5F0", margin: 0, isTextBox: true });
  const qr = fs.readFileSync(path.join(PROJECT, "docs", "posters", "qr-website.png"));
  s.addImage({ data: "image/png;base64," + qr.toString("base64"), x: 10.3, y: 2.6, w: 2.3, h: 2.3, objectName: "Website QR code", altText: "QR code to smart-agro-10ae4.web.app" });
  s.addText("Scan to try the website", { x: 10.0, y: 5.0, w: 2.9, h: 0.4, fontSize: 13, color: "A9B8AD", align: "center", margin: 0, isTextBox: true });
  s.addNotes("S: Most of the work is automatic: watering, warnings, calls and weekly reports. If the phone app fails, the same dashboard opens in any browser. Next: boards for every herb and every farm, market prices and a farmer community. N: Our ancestors protected these herbs with knowledge. We protect them with knowledge and technology. Both: Smart Agro, where tradition meets technology. Thank you!");

  await pres.writeFile({ fileName: OUT });
  await applyTheme(OUT, THEME);
  console.log("wrote", OUT);
})().catch((e) => { console.error(e); process.exit(1); });
