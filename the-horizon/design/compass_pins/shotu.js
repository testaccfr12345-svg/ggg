const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 1800 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_ui2.html');
  await p.waitForTimeout(500);
  for (const id of ['u1','u2','u3','u4']) await (await p.$('#'+id)).screenshot({ path: 'ui2_' + id + '.png' });
  await b.close();
})();
