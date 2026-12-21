const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 2700 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_ui4.html');
  await p.waitForTimeout(500);
  for (const id of ['v2','v4','v7','v5']) await (await p.$('#'+id)).screenshot({ path: 'ui4_' + id + '.png' });
  await b.close();
})();
