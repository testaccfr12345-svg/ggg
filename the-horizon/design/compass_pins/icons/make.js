const { chromium } = require('playwright');
const fs = require('fs');
const S = 'fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"';
const ICONS = {
  Pins:   `<g ${S}><path d="M12 21.2s-6.8-5.8-6.8-11.4a6.8 6.8 0 0 1 13.6 0c0 5.6-6.8 11.4-6.8 11.4z"/><circle cx="12" cy="9.9" r="2.5"/></g>`,
  PinDrop:`<path fill="#fff" fill-rule="evenodd" d="M12 22.6S3.6 15.4 3.6 9.6a8.4 8.4 0 0 1 16.8 0c0 5.8-8.4 13-8.4 13zM12 12.6a3 3 0 1 0 0-6 3 3 0 0 0 0 6z"/>`,
  Eye:    `<g ${S}><path d="M2 12s3.6-6.6 10-6.6S22 12 22 12s-3.6 6.6-10 6.6S2 12 2 12z"/><circle cx="12" cy="12" r="2.9"/></g>`,
  EyeOff: `<g ${S}><path d="M3.5 3.5l17 17"/><path d="M10.4 5.6c.5-.1 1-.2 1.6-.2 6.4 0 10 6.6 10 6.6a17.6 17.6 0 0 1-2.9 3.8M6.5 6.6C3.7 8.4 2 12 2 12s3.6 6.6 10 6.6c1.7 0 3.2-.4 4.5-1"/></g>`,
  Edit:   `<g ${S}><path d="M4 20l1-4.5L15.8 4.7a2.1 2.1 0 0 1 3 0l.5.5a2.1 2.1 0 0 1 0 3L8.5 19z"/><path d="M14 6.5l3.5 3.5"/></g>`,
  Delete: `<g ${S}><path d="M3.5 6.5h17"/><path d="M9 6.5V4.8c0-.7.5-1.3 1.2-1.3h3.6c.7 0 1.2.6 1.2 1.3v1.7"/><path d="M5.8 6.5l.9 12.4c.1 1 .9 1.6 1.8 1.6h7c.9 0 1.7-.6 1.8-1.6l.9-12.4"/><path d="M10 10.5v6M14 10.5v6"/></g>`,
  Plus:   `<g ${S} stroke-width="2.4"><path d="M12 4.5v15M4.5 12h15"/></g>`,
  BarArrow:`<path fill="#fff" d="M6.5 7.5h11a1 1 0 0 1 .8 1.6l-5.5 7.3a1 1 0 0 1-1.6 0L5.7 9.1a1 1 0 0 1 .8-1.6z"/>`,
  Close:  `<g ${S} stroke-width="2.4"><path d="M17.5 6.5l-11 11M6.5 6.5l11 11"/></g>`,
};
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 512, height: 512 } });
  for (const [n, g] of Object.entries(ICONS)) {
    await p.setContent(`<html><body style="margin:0;background:transparent"><svg width="512" height="512" viewBox="0.5 0.5 23 23" xmlns="http://www.w3.org/2000/svg">${g}</svg></body></html>`);
    await p.screenshot({ path: `raw_${n}.png`, omitBackground: true });
  }
  await b.close();
  fs.writeFileSync('list.json', JSON.stringify(Object.keys(ICONS)));
})();
