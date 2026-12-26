const fs=require('fs'),{chromium}=require('playwright');const S='/tmp/claude-0/s/616169558719/scratchpad/gift/';const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const F=b('/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf','font/ttf'),BG=b('/tmp/claude-0/s/616169558719/scratchpad/gender/bg_photo.jpg','image/jpeg'),IC=b(S+'creative.png','image/png'),H=i=>b(S+'h/'+i+'.png','image/png');
const Y='#E9B949',C='#EDE8DC',D='#1B1A14';
const css=`@font-face{font-family:PH;src:url(${F})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${C};width:1040px;padding:20px}
.cap{font-size:25px;line-height:30px;margin:0 0 8px 2px}.cap b{font-weight:400;color:${Y};margin-right:9px}
.v{position:relative;width:1000px;height:562px;overflow:hidden;border-radius:12px;margin-bottom:22px}.s{position:absolute;left:0;top:0;width:1280px;height:720px;transform-origin:0 0;transform:scale(.78125);background:#0b0d0c}
.bg{position:absolute;inset:0;background:url(${BG}) center/cover}.sh{position:absolute;inset:0;background:rgba(6,9,8,.55)}
.a{position:absolute}.p{position:absolute;background:rgba(16,21,19,.72);border-radius:18px}.t{position:absolute;white-space:nowrap}
.row{position:absolute;background:rgba(255,255,255,.06);border-radius:12px;width:381px;height:76px;overflow:hidden}
.row.on:after{content:'';position:absolute;inset:0;background:linear-gradient(0deg,rgba(237,232,220,.35),rgba(237,232,220,0) 75%)}
.av{position:absolute;left:14px;top:12px;width:52px;height:52px;border-radius:26px;background:#3a433f center/cover;display:flex;align-items:center;justify-content:center;font-size:27px;color:${D}}
.dot{position:absolute;left:50px;top:48px;width:20px;height:20px;border-radius:10px;background:${Y};border:3px solid #1a211f}
.btn{position:absolute;border-radius:12px;display:flex;align-items:center;justify-content:center}`;
const SHOP=b(S+'shop.jpg','image/jpeg');
const t=(x,y,s,str,o='')=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;${o}">${str}</div>`;
const PEOPLE=[['builderman','builderman',156,1],['Shedletsky','Shedletsky',261,1],['Milo','milo_builds','#E9B949',1],['Nova','novaaa22','#8EC9EA',0,1],['DragonSlayerXx','xX_DragonSlayer_Xx','#9CCB8E',0],['Jane Doe','Jane Doe',3,0]];
const W=560,HH=560;
const row=(p,y)=>`<div class="row" style="left:0;top:${y}px;width:${W-48}px;height:70px"><div class="av" style="top:10px;width:50px;height:50px;${typeof p[2]=='number'?`background-image:url(${H(p[2])})`:`background:${p[2]}`}">${typeof p[2]=='number'?'':p[0][0]}</div>${p[3]?'<div class="dot" style="top:43px;left:48px"></div>':''}<div style="${p[4]?'opacity:.45':''}">${t(78,12,24,p[0])}${t(78,40,18,'@'+p[1],'opacity:.6')}</div>${p[4]?`<div class="t" style="right:16px;top:26px;font-size:18px;line-height:18px;opacity:.45">Has it already</div>`:`<div class="btn" style="right:12px;top:13px;width:92px;height:44px;border-radius:10px;font-size:24px;background:${Y};color:${D}">Gift</div>`}</div>`;
const win=(val,body)=>`<div class="v"><div class="s"><div class="a" style="inset:0;background:url(${SHOP}) center/cover"></div><div class="a" style="inset:0;background:rgba(6,9,8,.6)"></div>
<div class="a" style="left:${640-W/2}px;top:${360-HH/2}px;width:${W}px;height:${HH}px;background:rgb(18,23,21);border-radius:16px;overflow:hidden">
<img src="${IC}" class="a" style="left:24px;top:20px;width:52px;height:52px">${t(88,22,28,'Gift Creative World')}${t(88,53,19,'R$ 749',`color:${Y}`)}
<div class="a" style="right:22px;top:24px;width:42px;height:42px;border-radius:21px;background:rgba(255,255,255,.07)"><svg class="a" style="left:13px;top:13px" width="16" height="16" viewBox="0 0 16 16" stroke="${C}" stroke-width="2.4" stroke-linecap="round"><path d="M2 2L14 14M14 2L2 14"/></svg></div>
<div class="a" style="left:24px;top:92px;width:${W-48}px;height:50px;border-radius:12px;background:rgba(0,0,0,.4);border:1px solid rgba(237,232,220,${val?.5:.16})"><svg class="a" style="left:15px;top:13px" width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="${C}" stroke-width="2.2" stroke-linecap="round" opacity=".6"><circle cx="10.500" cy="10.500" r="6.500"/><path d="M15.500 15.500L20.500 20.500"/></svg>${t(49,13,23,val||'Search any username',val?'':'opacity:.42')}${val?`<div class="a" style="left:${50+val.length*9.9}px;top:12px;width:2px;height:25px;background:${Y}"></div>`:''}</div>${body}</div></div></div>`;
let g='';PEOPLE.forEach((p,i)=>g+=row(p,i*78));
const fr=`${t(24,160,20,'Your friends','opacity:.7')}<div class="a" style="left:24px;top:190px;width:${W-48}px;height:${HH-190}px;overflow:hidden;-webkit-mask:linear-gradient(0deg,transparent 0,#000 24%);mask:linear-gradient(0deg,transparent 0,#000 24%)">${g}</div>`;
const se=`${t(24,160,20,'Player found','opacity:.7')}<div class="a" style="left:24px;top:190px;width:${W-48}px;height:80px">${row(['Roblox','Roblox',1,0],0)}</div>`;
const html=`<!doctype html><meta charset=utf-8><style>${css}.row{border-radius:12px}</style><div class="cap"><b>1</b>Tap Gift in the shop, this opens</div>${win('',fr)}<div class="cap"><b>2</b>Or search anyone</div>${win('Roblox',se)}`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:1040,height:600},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:S+'gift_p1.png',fullPage:true});await br.close()})();
