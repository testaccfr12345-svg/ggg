const {chromium}=require('playwright'),fs=require('fs');
const S='/tmp/claude-0/s/616169558719/scratchpad/',H='/home/user/ggg/the-horizon/design/',U=p=>'file://'+p;
const T=H+'thumb_title/';
const css=`@font-face{font-family:PH;src:url(${U(S+'PatrickHand-Regular.ttf')})}
*{box-sizing:border-box;margin:0;padding:0}body{width:2000px;height:1125px;background:url(${U(S+'nw_bg.png')});font-family:PH;color:#f0ebdf;position:relative;overflow:hidden}
.p{position:absolute;left:582px;top:172px;width:1280px;height:900px;border-radius:24px;overflow:hidden}
.in{position:absolute;left:37px;top:106px;width:1206px;height:757px}
.btn{background:#e8b84a;color:#191b17;border-radius:19px;height:92px;padding:0 62px;font-size:38px;display:flex;align-items:center;justify-content:center;white-space:nowrap}
h1{font-weight:400;line-height:1}.d{opacity:.75}
.hd{position:absolute;left:37px;right:37px;top:37px;display:flex;justify-content:space-between;align-items:center;font-size:47px;line-height:56px}.hd span{font-size:30px;opacity:.75}
.abs{position:absolute}`;
const D={
A:`<div class=p style="background:url(${U(T+'base.png')}) 38% 50%/auto 1010px"><div class=abs style="inset:0;background:linear-gradient(180deg,rgba(14,12,9,.62) 0,rgba(14,12,9,.12) 22%,rgba(14,12,9,0) 45%,rgba(14,12,9,.80) 76%,rgba(14,12,9,.95) 100%)"></div>
<div class=hd>My worlds<span>0 / 3 slots used</span></div>
<div class=abs style="left:37px;bottom:44px"><h1 style="font-size:74px">No worlds yet</h1><div class=d style="font-size:32px;margin-top:12px">Make your first survival world to start playing.</div></div>
<div class="btn abs" style="right:37px;bottom:44px">Create new world</div></div>`,
B:`<div class=p><div class=in style="display:flex;gap:18px">${[['base.png','14% 50%',1],['under.png','90% 50%',0],['cave.png','68% 50%',0]].map(([f,pos,on],i)=>`<div style="flex:1;position:relative;border-radius:19px;overflow:hidden;background:#15181480">
<div class=abs style="inset:0;background:url(${U(T+f)}) ${pos}/auto 100%;${on?'':'filter:saturate(.35) brightness(.55)'}"></div>
<div class=abs style="inset:0;background:linear-gradient(180deg,rgba(14,13,10,0) 40%,rgba(14,13,10,.88) 82%)"></div>
<div class=abs style="left:26px;right:26px;bottom:26px"><h1 style="font-size:46px;${on?'':'opacity:.8'}">World ${i+1}</h1><div class=d style="font-size:29px;margin-top:8px;${on?'':'opacity:.55'}">${on?'Start your first world':'Empty slot'}</div>${on?'<div class=btn style="height:84px;padding:0;margin-top:22px;font-size:36px">Create new world</div>':''}</div></div>`).join('')}</div></div>`,
C:`<div class=p><div class=abs style="left:0;right:0;top:104px;text-align:center"><img src=${U(H+'no_worlds/hide_cut.png')} style="height:600px;position:relative;left:-9px;filter:drop-shadow(0 22px 26px rgba(0,0,0,.55))"></div>
<div class=abs style="left:0;right:0;top:314px;text-align:center;color:#2d1a0e"><h1 style="font-size:66px">No worlds yet</h1><div style="font-size:31px;line-height:37px;margin-top:14px;opacity:.88">Make your first survival<br>world to start playing.</div></div>
<div class="btn abs" style="left:462px;width:356px;padding:0;bottom:44px">Create new world</div></div>`,
D:`<div class=p><div class=in><div class=abs style="left:0;top:0;width:1206px;height:560px;border-radius:19px;background:url(${U(T+'cave.png')}) 50% 4%/1206px auto"><div class=abs style="inset:0;border-radius:19px;background:linear-gradient(180deg,rgba(14,13,10,.10) 0,rgba(14,13,10,.10) 60%,rgba(14,13,10,.45) 100%)"></div></div>
<div class=abs style="left:0;bottom:22px"><h1 style="font-size:66px">No worlds yet</h1><div class=d style="font-size:32px;margin-top:12px">Make your first survival world to start playing.</div></div>
<div class="btn abs" style="right:0;bottom:30px">Create new world</div></div></div>`};
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:2000,height:1125}});const f=S+'nw.html';
for(const k of (process.argv[2]||'ABCD')){fs.writeFileSync(f,`<style>${css}</style>${D[k]}`);await p.goto(U(f));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:`nw_${k}.png`})}await b.close()})();
