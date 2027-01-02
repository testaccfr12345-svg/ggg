const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:896,height:414},deviceScaleFactor:2});
for(const n of ['A_errors','B_none','C_copy']){await p.goto('file://'+process.cwd()+'/'+n+'.html');await p.waitForTimeout(300);await p.screenshot({path:n+'.png'});}await b.close()})();
