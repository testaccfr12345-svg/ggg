const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 896, height: 1000 }, deviceScaleFactor: 2 });
  const http = require('http'), fs = require('fs'), path = require('path');
  const root = path.dirname(__dirname);
  const srv = http.createServer((q, r) => { const f = path.normalize(path.join(root, decodeURIComponent(q.url.split('?')[0]))); if (!f.startsWith(root) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : f.endsWith('.png') ? 'image/png' : 'application/octet-stream' }); fs.createReadStream(f).pipe(r); }).listen(8123, '127.0.0.1');
  const url = 'http://127.0.0.1:8123/ui3/ui.html';
  await p.goto(url); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(700);
  await (await p.$('#chat')).screenshot({ path: __dirname + '/a/chat_flat.png' });
  execFileSync('python3', ['-I', __dirname + '/glass.py'], { stdio: 'inherit' });
  await p.goto(url); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(900);
  for (const e of await p.$$('.s')) await e.screenshot({ path: `${__dirname}/out/${await e.getAttribute('id')}.png` });
  await b.close(); srv.close();
})();
