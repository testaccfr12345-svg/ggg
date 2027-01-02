const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 900, height: 1800 }, deviceScaleFactor: 2 });
  await p.goto('file://' + process.cwd() + '/pins_flow.html');
  await p.waitForTimeout(500);
  for (const id of ['s1','s2','s3','s4']) await (await p.$('#'+id)).screenshot({ path: 'flow_' + id + '.png' });
  await b.close();
})();
