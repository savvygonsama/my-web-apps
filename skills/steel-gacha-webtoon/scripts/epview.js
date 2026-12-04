const { chromium } = require('playwright');
(async () => {
  const [o, idx] = [process.argv[2], process.argv[3]];
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => { try{ localStorage.setItem('sgg_weekly_intro','1'); }catch(e){} });
  await p.goto('http://localhost:8765/', { waitUntil: 'networkidle' }); await p.waitForTimeout(2500);
  await p.evaluate(() => { document.querySelectorAll('.modal.show').forEach(m => m.classList.remove('show')); document.body.style.overflow=''; });
  await p.click('#btnToon'); await p.waitForTimeout(400);
  await p.screenshot({ path: o + '/e1.png' });
  await p.click('.toon .ep[data-i="' + idx + '"]'); await p.waitForTimeout(1500);
  await p.screenshot({ path: o + '/e2.png' });
  await p.evaluate(() => document.getElementById('toonScroll').scrollTop = 99999); await p.waitForTimeout(1500);
  await p.screenshot({ path: o + '/e3.png' });
  const n = await p.evaluate(() => [...document.querySelectorAll('#toonScroll img')].filter(i=>i.complete && i.naturalWidth>0).length);
  console.log('imgs loaded:', n, 'errors:', JSON.stringify(errs));
  await b.close();
})();
