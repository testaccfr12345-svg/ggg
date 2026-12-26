const {chromium}=require('playwright'),fs=require('fs'),I=require('./icons.js');
const S='/tmp/claude-0/s/616169558719/scratchpad/',U=p=>'file://'+p;
const css=`@font-face{font-family:PH;src:url(${U(S+'PatrickHand-Regular.ttf')})}*{box-sizing:border-box;margin:0;padding:0}
body{width:2000px;height:1125px;background:url(${U(S+'nw_bg.png')});font-family:PH;color:#ede8dc;position:relative;overflow:hidden}
.c{position:absolute;left:582px;width:1280px;top:426px;display:flex;flex-direction:column;align-items:center}
svg{width:184px;height:184px;stroke:#ede8dc;stroke-width:1.75;fill:none;stroke-linecap:round;stroke-linejoin:round}
h1{font-weight:400;font-size:62px;line-height:66px;margin-top:22px}.d{font-size:33px;line-height:40px;opacity:.72;margin-top:13px}
.btn{background:#e8b84a;color:#1b1a14;border-radius:19px;height:96px;width:392px;font-size:41px;display:flex;align-items:center;justify-content:center;margin-top:38px}`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:2000,height:1125}}),f=S+'nw2.html';
for(const k of Object.keys(I)){fs.writeFileSync(f,`<style>${css}</style><div class=c><svg viewBox="0 0 64 64">${I[k]}</svg><h1>No worlds yet</h1><div class=d>Make your first survival world to start playing.</div><div class=btn>Create new world</div></div>`);await p.goto(U(f));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(120);await p.screenshot({path:S+`nw/i_${k}.png`})}await b.close()})();
