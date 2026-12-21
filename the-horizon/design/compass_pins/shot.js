const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 1800 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_flat.html');
  await p.waitForTimeout(500);
  for (const id of ['f1','f2','f3','f4']) await (await p.$('#'+id)).screenshot({ path: 'flat_' + id + '.png' });
  await b.close();
})();
