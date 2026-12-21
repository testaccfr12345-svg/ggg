const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 2700 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_ui3.html');
  await p.waitForTimeout(500);
  for (const id of ['v1','v2','v3','v4','v5','v6']) await (await p.$('#'+id)).screenshot({ path: 'ui3_' + id + '.png' });
  await b.close();
})();
