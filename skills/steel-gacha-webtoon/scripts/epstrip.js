const { chromium } = require('playwright');
(async () => {
  const o = process.argv[2];
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => { try{ localStorage.setItem('sgg_weekly_intro','1'); }catch(e){} });
  await p.goto('http://localhost:8765/?v=' + Date.now(), { waitUntil: 'networkidle' }); await p.waitForTimeout(2000);
  await p.evaluate(() => { document.querySelectorAll('.modal.show').forEach(m => m.classList.remove('show')); });
  await p.click('#btnToon'); await p.waitForTimeout(400);
  await p.click('.toon .ep[data-i="' + (process.argv[3]||'6') + '"]'); await p.waitForTimeout(800);
  const H = await p.evaluate(() => document.getElementById('toonScroll').scrollHeight);
  for (let y = 0, k = 0; y < H; y += 1600, k++) {
    await p.evaluate(y => document.getElementById('toonScroll').scrollTop = y, y); await p.waitForTimeout(700);
  }
  const n = await p.evaluate(() => [...document.querySelectorAll('#toonScroll img')].map(i => i.complete && i.naturalWidth > 0 ? i.getAttribute('src') : 'X:' + i.getAttribute('src')));
  console.log(JSON.stringify(n), 'errors:', JSON.stringify(errs));
  await b.close();
})();
