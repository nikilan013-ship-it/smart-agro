const puppeteer = require('C:/Users/USER/AppData/Local/Temp/claude/2e3f7ebb5528fe02/dcbcdd15-99f6-47e7-b1b8-9df0fdd90f48/scratchpad/media/node_modules/puppeteer-core');
const D = 'file:///C:/Users/USER/WPS%20Cloud%20Files/smart-agro/docs/';
const OUT = __dirname + '/png/';
const MODE = process.argv[2] || 'bw'; // bw = ink saver
// Ink saver: dark backgrounds -> white with a thin black outline, light text -> black, no dot patterns.
const INK = () => {
  const st = document.createElement('style');
  st.textContent = `.kolam::before,.wave{display:none!important} *{text-shadow:none!important;box-shadow:none!important}
    html{filter:grayscale(1)} body{background:#fff!important}`;
  document.head.appendChild(st);
  const rgb = s => { const m = s.match(/[\d.]+/g); return m ? m.map(Number) : null; };
  const lum = c => (0.2126*c[0] + 0.7152*c[1] + 0.0722*c[2]) / 255;
  for (const el of document.querySelectorAll('body *')) {
    const cs = getComputedStyle(el);
    const bg = rgb(cs.backgroundColor);
    const a = bg && bg.length > 3 ? bg[3] : 1;
    if (bg && a > 0.3 && lum(bg) < 0.55) {
      el.style.setProperty('background-color', '#fff', 'important');
      el.style.setProperty('background-image', 'none', 'important');
      const r = el.getBoundingClientRect();
      if (r.width < 0.95 * innerWidth) el.style.setProperty('outline', '2px solid #000', 'important');
    }
    if (bg && a > 0.3 && lum(bg) >= 0.85) el.style.setProperty('background-color', '#fff', 'important');
    if (bg && a <= 0.3 && a > 0) el.style.setProperty('background-color', 'transparent', 'important');
    const c = rgb(cs.color);
    if (c && lum(c) > 0.3) el.style.setProperty('color', lum(c) > 0.6 ? '#000' : '#333', 'important');
    for (const side of ['Top','Right','Bottom','Left']) {
      const b = rgb(cs['border'+side+'Color']);
      if (b && parseFloat(cs['border'+side+'Width']) > 0 && lum(b) > 0.5) el.style.setProperty('border-'+side.toLowerCase()+'-color', '#555', 'important');
    }
    if (el.tagName === 'text' || el.tagName === 'tspan') {
      const tf = rgb(getComputedStyle(el).fill);
      if (tf && lum(tf) > 0.5) el.style.setProperty('fill', '#000', 'important');
    }
    if (el.tagName === 'path' || el.tagName === 'circle' || el.tagName === 'rect' || el.tagName === 'line' || el.tagName === 'polyline' || el.tagName === 'svg') {
      const s = el.getAttribute('stroke'); if (s && s !== 'none') el.setAttribute('stroke', '#000');
      const f = el.getAttribute('fill'); if (f && f !== 'none' && !/^#?fff/i.test(f)) {
        const ff = rgb(getComputedStyle(el).fill);
        if (ff && lum(ff) < 0.55 && el.tagName !== 'path') { el.style.setProperty('fill', '#fff', 'important'); el.style.setProperty('stroke', '#000', 'important'); }
        else if (ff && lum(ff) < 0.85 && el.tagName !== 'path') el.style.setProperty('fill', '#fff', 'important');
      }
    }
  }
};
const jobs = [
  ['posters/box.html?p=front', '#front', 'box1'], ['posters/box.html?p=how', '#how', 'box2'],
  ['posters/box.html?p=iks', '#iks', 'box3'], ['posters/box.html?p=ai', '#ai', 'box4'],
  ['posters/box.html?p=board', '#board', 'board'], ['posters/box.html?p=a4', '#a4', 'labels'],
  ['posters/posters.html', '#p1', 'a3_1'], ['posters/posters.html', '#p2', 'a3_2'], ['posters/posters.html', '#p3', 'a3_3'],
  ['posters/labels.html', '#board', 'name'], ['posters/model-setup.html', '#layout', 'layout'], ['posters/model-setup.html', '#wiring', 'wiring'],
];
(async () => {
  const b = await puppeteer.launch({ executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless: true,
    args: ['--allow-file-access-from-files'], defaultViewport: { width: 2400, height: 1800, deviceScaleFactor: 2 } });
  const pg = await b.newPage();
  for (const [url, sel, name] of (process.argv[3]==='guide'?[]:jobs)) {
    await pg.goto(D + url, { waitUntil: 'networkidle0', timeout: 120000 });
    await pg.evaluate(() => document.fonts.ready);
    if (MODE === 'bw') await pg.evaluate(INK);
    await new Promise(r => setTimeout(r, 400));
    const el = await pg.$(sel);
    const bb = await el.boundingBox();
    await el.screenshot({ path: OUT + MODE + '_' + name + '.png' });
    console.log(name, Math.round(bb.width), 'x', Math.round(bb.height), 'css px');
  }
  // Judges' guide: 6 A4 pages as PDF
  await pg.setViewport({ width: 1100, height: 1400, deviceScaleFactor: 2 });
  await pg.goto(D + 'judges-guide/Smart-Agro-Feature-Guide.html', { waitUntil: 'networkidle0', timeout: 120000 });
  await pg.evaluate(() => document.fonts.ready);
  if (MODE === 'bw') await pg.evaluate(INK);
  await pg.pdf({ path: OUT + MODE + '_guide.pdf', format: 'A4', printBackground: true, margin: { top: '10mm', bottom: '10mm', left: '10mm', right: '10mm' } });
  console.log('guide pdf');
  await b.close();
})();
