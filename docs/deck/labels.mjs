import puppeteer from 'puppeteer-core';
const dir = 'C:/Users/USER/WPS Cloud Files/smart-agro/docs/posters';
const b = await puppeteer.launch({ executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless: true, args: ['--allow-file-access-from-files'], defaultViewport: { width: 700, height: 1000, deviceScaleFactor: 4 } });
const pg = await b.newPage();
await pg.goto('file:///C:/Users/USER/WPS%20Cloud%20Files/smart-agro/docs/posters/labels.html', { waitUntil: 'networkidle0' });
await pg.evaluate(() => document.fonts.ready);
await (await pg.$('#board')).screenshot({ path: dir + '/Name-Board-A6.png', omitBackground: true });
await (await pg.$('#tags')).screenshot({ path: dir + '/Part-Labels.png' });
// Print sheet: A4 with the board + tags at true size
await pg.addStyleTag({ content: 'body{background:#fff;padding:12mm} #board{margin-bottom:10mm}' });
await pg.pdf({ path: dir + '/Labels-print-A4.pdf', format: 'A4', printBackground: true });
console.log('labels ok');
await b.close();
