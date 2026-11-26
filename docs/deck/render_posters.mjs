// Renders docs/posters/posters.html to A3 PNGs (3x) and one PDF.
import puppeteer from 'puppeteer-core';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const dir = process.argv[2];
const html = pathToFileURL(path.join(dir, 'posters.html')).href;
const browser = await puppeteer.launch({
  executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  headless: true,
  args: ['--allow-file-access-from-files'],
  defaultViewport: { width: 1200, height: 1700, deviceScaleFactor: 3 },
});
const page = await browser.newPage();
await page.goto(html, { waitUntil: 'networkidle0', timeout: 120000 });
await page.evaluate(() => document.fonts.ready);
await new Promise((r) => setTimeout(r, 1500));
const names = { p1: 'Poster-1-Smart-Agro', p2: 'Poster-2-How-it-works', p3: 'Poster-3-Mooligai-Nanban' };
for (const [id, name] of Object.entries(names)) {
  const el = await page.$('#' + id);
  await el.screenshot({ path: path.join(dir, name + '.png') });
  console.log('png', name);
}
// PDF: one A3 page per poster, no margins.
await page.addStyleTag({ content: 'body{background:#fff} .poster{margin:0 !important}' });
await page.pdf({ path: path.join(dir, 'Smart-Agro-Posters-A3.pdf'), width: '297mm', height: '420mm', printBackground: true, margin: { top: 0, right: 0, bottom: 0, left: 0 } });
console.log('pdf done');
await browser.close();
