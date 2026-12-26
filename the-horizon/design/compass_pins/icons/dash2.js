const { chromium } = require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:440,height:200},deviceScaleFactor:3});
await p.goto('file://'+process.cwd()+'/dash2.html');await p.waitForTimeout(300);await (await p.$('#f')).screenshot({path:'dashed_hud.png'});await b.close();})();
