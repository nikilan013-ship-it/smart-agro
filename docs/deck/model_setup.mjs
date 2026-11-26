// Renders docs/posters/model-setup.html -> Model-Layout.png + Model-Wiring.png
import puppeteer from 'puppeteer-core';
const dir = 'C:/Users/USER/WPS Cloud Files/smart-agro/docs/posters';
const b = await puppeteer.launch({ executablePath: 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', headless: true, args: ['--allow-file-access-from-files'], defaultViewport: { width: 1700, height: 1200, deviceScaleFactor: 2 } });
const pg = await b.newPage();
await pg.goto('file:///C:/Users/USER/WPS%20Cloud%20Files/smart-agro/docs/posters/model-setup.html', { waitUntil: 'networkidle0' });
await pg.evaluate(() => document.fonts.ready);
await (await pg.$('#layout')).screenshot({ path: dir + '/Model-Layout.png' });
await (await pg.$('#wiring')).screenshot({ path: dir + '/Model-Wiring.png' });
console.log('model images ok');
await b.close();
