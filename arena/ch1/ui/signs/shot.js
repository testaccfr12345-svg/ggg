const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 896, height: 1000 }, deviceScaleFactor: 2 });
  await p.goto('file://' + __dirname + '/ui.html');
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(500);
  const want = process.argv.slice(2);
  for (const e of await p.$$('.s')) {
    const id = await e.getAttribute('id');
    if (want.length && !want.some((x) => id.startsWith(x))) continue;
    await e.screenshot({ path: `${__dirname}/out/${id}.png`, omitBackground: true });
  }
  await b.close();
})();
