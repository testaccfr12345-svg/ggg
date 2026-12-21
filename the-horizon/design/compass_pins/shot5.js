const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 896, height: 150 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/bar_pubg5.html');
  await p.waitForTimeout(500);
  await p.screenshot({ path: 'bar_pubg5.png', fullPage: true });
  await b.close();
})();
