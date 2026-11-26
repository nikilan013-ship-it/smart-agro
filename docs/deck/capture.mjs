// High-resolution screenshots of every screen from the showcase build.
// Usage: node capture.mjs <url> <outDir> <leafPhoto>
import puppeteer from 'puppeteer-core';
import fs from 'node:fs';
import path from 'node:path';

const url = process.argv[2] ?? 'http://localhost:8767';
const out = process.argv[3] ?? 'shots';
const leaf = process.argv[4];
fs.mkdirSync(out, { recursive: true });

const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const W = 412, H = 915;
const browser = await puppeteer.launch({
  executablePath: EDGE,
  headless: true,
  args: ['--lang=ta-IN'],
  defaultViewport: { width: W, height: H, deviceScaleFactor: 3 },
});
const page = await browser.newPage();
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const shot = async (name) => {
  await page.mouse.move(W - 4, 140); // away from tabs: no tooltips in pictures
  await wait(700);
  await page.screenshot({ path: path.join(out, `${name}.png`) });
  console.log('shot', name);
};

// Click the semantics node whose label/text contains `text` (nth match, from the end if last).
async function clickText(text, { last = false, exact = false } = {}) {
  const box = await page.evaluate(({ text, last, exact }) => {
    const nodes = [...document.querySelectorAll('flt-semantics, [role], [aria-label]')];
    const hits = nodes.filter((n) => {
      const t = (n.getAttribute('aria-label') || n.textContent || '').trim();
      return exact ? t === text : t.includes(text);
    }).filter((n) => { const r = n.getBoundingClientRect(); return r.width > 0 && r.height > 0; });
    if (!hits.length) return null;
    // the smallest matching box is the actual control
    hits.sort((a, b) => a.getBoundingClientRect().width * a.getBoundingClientRect().height
      - b.getBoundingClientRect().width * b.getBoundingClientRect().height);
    const n = last ? hits[hits.length - 1] : hits[0];
    const r = n.getBoundingClientRect();
    return { x: r.x + r.width / 2, y: r.y + r.height / 2 };
  }, { text, last, exact });
  if (!box) { console.log('NOT FOUND', text); return false; }
  await page.mouse.click(box.x, box.y);
  return true;
}

await page.goto(url, { waitUntil: 'networkidle0', timeout: 120000 });
await wait(10000);
await shot('01-home');
await page.mouse.move(W / 2, H / 2);
await page.mouse.wheel({ deltaY: 650 });
await wait(1200);
await shot('02-home-pump-forecast');
await page.mouse.wheel({ deltaY: 800 });
await wait(1200);
await shot('03-home-risks-history');
await page.mouse.wheel({ deltaY: -3000 });
await wait(800);

// Plant dropdown (title at the top-left of Home)
await page.mouse.click(40, 28);
await wait(1500);
await shot('04-plant-dropdown');
await clickText('கற்றாழை');
await wait(1500);
await shot('05-plant-aloe');
await page.mouse.click(40, 28);
await wait(1500);
await clickText('Tulsi', {}) || await page.mouse.click(120, 175);
await wait(2000);

// AI report sheet
await clickText('AI அறிக்கை');
await wait(6000);
await shot('06-ai-report');
await page.keyboard.press('Escape');
await wait(1000);

// Assistant
await clickText('நண்பன்', { exact: true });
await wait(2000);
await shot('07-assistant');
await clickText('செடிக்கு தண்ணீர் தேவையா?');
await wait(7000);
await shot('08-assistant-answer');

// Camera with the owner's own leaf photo
await clickText('கேமரா', { exact: true });
await wait(2000);
await shot('09-camera');
if (leaf) {
  const [chooser] = await Promise.all([
    page.waitForFileChooser({ timeout: 15000 }),
    clickText('படம் எடு'),
  ]);
  await chooser.accept([leaf]);
  await wait(9000);
  await shot('10-camera-result');
  await page.mouse.move(W / 2, H / 2);
  await page.mouse.wheel({ deltaY: 600 });
  await wait(1200);
  await shot('11-camera-result-advice');
}

// Market
await clickText('சந்தை', { exact: true });
await wait(2000);
await shot('12-market');

// More -> Diseases, test call, call times
await clickText('மேலும்', { exact: true });
await wait(2000);
await shot('13-more');
await clickText('நோய்கள்');
await wait(2500);
await shot('14-diseases');
await page.goBack().catch(() => {});
await page.keyboard.press('Escape');
await wait(1500);
await clickText('சோதனை');
await wait(2500);
await shot('15-call-ringing');
await clickText('ஏற்க');
await wait(6000);
await shot('16-call-talking');
await clickText('முடி', { exact: true });
await wait(2000);

fs.writeFileSync(path.join(out, 'done.txt'), new Date().toISOString());
await browser.close();
