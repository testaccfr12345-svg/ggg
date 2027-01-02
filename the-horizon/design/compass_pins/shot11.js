const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 2700 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_ui11.html');
  await p.waitForTimeout(500);
  for (const id of ['x1','x2','x3']) await (await p.$('#'+id)).screenshot({ path: 'ui11_' + id + '.png' });
  await b.close();
})();
