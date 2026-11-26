// Films the walkthrough stage (1920x1080): the showcase app in a phone frame
// plus captions. Writes frames/ (jpeg + timestamps) and timeline.json (step
// starts, taps, chimes, ring) for the sound mix. Usage: node record.mjs <url>
import puppeteer from 'puppeteer-core';
import fs from 'node:fs';
import path from 'node:path';

const url = process.argv[2] ?? 'http://localhost:8767/stage.html';
const HERE = path.dirname(new URL(import.meta.url).pathname).replace(/^\/([A-Z]:)/, '$1');
const FR = path.join(HERE, 'frames');
fs.rmSync(FR, { recursive: true, force: true });
fs.mkdirSync(FR);
const vo = JSON.parse(fs.readFileSync(path.join(HERE, 'vo', 'durations.json'), 'utf8'));
const leaf = 'C:/Users/USER/Downloads/tulsi-leaf.jpeg';

const browser = await puppeteer.launch({
  executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  headless: true,
  defaultViewport: { width: 1920, height: 1080, deviceScaleFactor: 1 },
});
const page = await browser.newPage();
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
await page.goto(url, { waitUntil: 'networkidle0', timeout: 120000 });
await page.evaluate(() => document.fonts.ready);
await wait(12000); // the app inside loads behind the intro card

const frame = page.frames().find((f) => f.url().includes('index.html'));
const iframeBox = await (await page.$('#app')).boundingBox();

// --- recording ---
const cdp = await page.createCDPSession();
const frames = [];
let t0 = null;
cdp.on('Page.screencastFrame', async ({ data, metadata, sessionId }) => {
  const ts = metadata.timestamp;
  if (t0 === null) t0 = ts;
  const name = String(frames.length).padStart(5, '0') + '.jpg';
  fs.writeFileSync(path.join(FR, name), Buffer.from(data, 'base64'));
  frames.push({ name, t: ts - t0 });
  await cdp.send('Page.screencastFrameAck', { sessionId }).catch(() => {});
});
await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 90, maxWidth: 1920, maxHeight: 1080, everyNthFrame: 1 });
const start = Date.now();
const now = () => (Date.now() - start) / 1000;
const timeline = { steps: [], taps: [], chimes: [], ring: [] };

async function tapAt(x, y) {
  timeline.taps.push(now());
  await page.mouse.click(iframeBox.x + x, iframeBox.y + y);
}
async function tapText(text, { exact = false } = {}) {
  const box = await frame.evaluate(({ text, exact }) => {
    const nodes = [...document.querySelectorAll('flt-semantics, [role], [aria-label]')];
    const hits = nodes.filter((n) => {
      const t = (n.getAttribute('aria-label') || n.textContent || '').trim();
      return exact ? t === text : t.includes(text);
    }).filter((n) => { const r = n.getBoundingClientRect(); return r.width > 0 && r.height > 0; });
    if (!hits.length) return null;
    hits.sort((a, b) => a.getBoundingClientRect().width * a.getBoundingClientRect().height - b.getBoundingClientRect().width * b.getBoundingClientRect().height);
    const r = hits[0].getBoundingClientRect();
    return { x: r.x + r.width / 2, y: r.y + r.height / 2 };
  }, { text, exact });
  if (!box) { console.log('NOT FOUND', text); return false; }
  await tapAt(box.x, box.y);
  return true;
}
async function scroll(dy) {
  await page.mouse.move(iframeBox.x + 206, iframeBox.y + 500);
  await page.mouse.wheel({ deltaY: dy });
}
// Each step lasts at least its narration + a little air.
async function step(i, actions) {
  const s = now();
  timeline.steps.push({ i, at: s });
  await actions();
  const left = vo[i] + 1.0 - (now() - s);
  if (left > 0) await wait(left * 1000);
}

await step(0, async () => { await wait(1500); });
await page.evaluate(() => window.showIntro(false));
await wait(800);

await step(1, async () => { await page.evaluate(() => window.setStep(1)); });

await step(2, async () => {
  await page.evaluate(() => window.setStep(2));
  await wait(1200); await scroll(560);
  await wait(3500); await scroll(330);
});

await step(3, async () => {
  await page.evaluate(() => window.setStep(3));
  await scroll(-3000); await wait(1200);
  await tapAt(42, 28); await wait(2200);
  await tapText('கற்றாழை'); await wait(1500);
});

await step(4, async () => {
  await page.evaluate(() => window.setStep(4));
  await tapText('நண்பன்', { exact: true }); await wait(2500);
  await tapText('செடிக்கு தண்ணீர் தேவையா?');
  await wait(4200); timeline.chimes.push(now()); // the answer has appeared
});

await step(5, async () => {
  await page.evaluate(() => window.setStep(5));
  await tapText('கேமரா', { exact: true }); await wait(1800);
  const [chooser] = await Promise.all([page.waitForFileChooser({ timeout: 15000 }), tapText('படம் எடு')]);
  await chooser.accept([leaf]);
  await wait(4500); timeline.chimes.push(now());
  await wait(1500); await scroll(420);
});

await step(6, async () => {
  await page.evaluate(() => window.setStep(6));
  await tapText('மேலும்', { exact: true }); await wait(1600);
  await tapText('நோய்கள்'); await wait(2500);
  await scroll(500);
});

await step(7, async () => {
  await page.evaluate(() => window.setStep(7));
  await tapAt(24, 28); await wait(1500); // back from Diseases
  await tapText('சோதனை'); timeline.ring.push(now());
  await wait(4200);
  await tapText('ஏற்க'); timeline.ring.push(now());
  await wait(6500);
});
await tapText('முடி', { exact: true });
await wait(1200);

await page.evaluate(() => window.showOutro(true));
await step(8, async () => { await wait(1000); });
await wait(1500);

await cdp.send('Page.stopScreencast');
await wait(500);
timeline.end = now();
timeline.frames = frames;
fs.writeFileSync(path.join(HERE, 'timeline.json'), JSON.stringify(timeline, null, 1));
console.log('frames', frames.length, 'seconds', timeline.end.toFixed(1), 'steps', timeline.steps.map((s) => s.at.toFixed(1)).join(','));
await browser.close();
