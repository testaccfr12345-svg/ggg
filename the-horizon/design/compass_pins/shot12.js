const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 2700 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_ui12.html');
  await p.waitForTimeout(500);
  for (const id of ['x1','x3','x5','x4']) await (await p.$('#'+id)).screenshot({ path: 'ui12_' + id + '.png' });
  await b.close();
})();
