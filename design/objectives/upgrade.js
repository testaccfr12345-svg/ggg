const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const CUR=b('current.png','image/png'),CLN=b('clean.png','image/png'),IT=b('item.png','image/png'),FONT=b('PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC',DK='#1B1A14',Z=1.29,BX=92,BY=266;
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}
.zoom{position:relative;overflow:hidden;border-radius:10px;width:439px;height:214px;background-size:${1792*Z}px ${828*Z}px;background-position:${-BX*Z}px ${-BY*Z}px}.in{position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(${Z}) translate(${-BX}px,${-BY}px)}`;
const tx=(x,y,s,str,o={})=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.op??1};${o.mid?'transform:translateX(-50%);':''}${o.sh?'text-shadow:0 1px 3px rgba(0,0,0,.8);':''}">${str}</div>`;
const CX=165,CY=346,R=35.8;
const pt=(a,r=R)=>{const t=(a-90)*Math.PI/180;return [CX-120+r*Math.cos(t),CY-300+r*Math.sin(t)]};
const arc=(a,e,c,o,w=6.4)=>{const p=pt(a),q=pt(e);return `<path d="M${p}A${R} ${R} 0 ${e-a>180?1:0} 1 ${q}" stroke="${c}" stroke-opacity="${o}" stroke-width="${w}" fill="none" stroke-linecap="round"/>`};
function card(n,tot,o={}){const g=9,sp=360/tot;let s='';
 if(o.done)s=`<circle cx="${CX-120}" cy="${CY-300}" r="${R}" stroke="${Y}" stroke-width="6.400" fill="none"/>`;
 else for(let i=0;i<tot;i++)s+=arc(i*sp+g,(i+1)*sp-g,i<n?(o.pop===i?'#FFE3A0':Y):CR,i<n?1:.32,o.pop===i?8.4:6.4);
 return `<div class="t" style="left:165px;top:308px;width:${o.w||209}px;height:76px;border-radius:10px;background:rgba(17,20,18,.88)"></div>
 <div class="t" style="left:${CX-39}px;top:${CY-39}px;width:78px;height:78px;border-radius:39px;background:#4A524B"></div>
 <div class="t" style="left:${CX-32}px;top:${CY-32}px;width:64px;height:64px;background:url(${IT}) 0 0/64px 64px;opacity:${o.done?.35:1};${o.pop!=null?'transform:scale(1.1);':''}"></div>
 <svg class="t" style="left:120px;top:300px;overflow:visible;${o.pop!=null||o.done?`filter:drop-shadow(0 0 5px rgba(233,185,73,.55))`:''}" width="90" height="92">${s}${o.done?`<path d="M31 47.500C35 50.500 38.500 54.500 41 59.500 45 48.500 51 39.500 60.500 32.500" stroke="${Y}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`:''}</svg>
 <div class="t" style="left:${CX-25}px;top:375px;width:50px;height:26px;border-radius:13px;background:${o.done?Y:'#101412'};text-align:center;font-size:22px;line-height:27px;color:${o.done?DK:CR}">${o.done?`${tot}/${tot}`:`<span style="color:${Y}">${n}</span>/${tot}`}</div>
 ${tx(220,318.500,27,o.done?'Fiber collected':'Collect fiber')}${o.done?tx(220,351,22,'Next: Craft rope',{c:CR,op:.7}):tx(220,351,22,'Pull plants',{c:Y})}
 ${o.pop!=null?tx(CX+1,275,27,'+1',{c:Y,mid:1,sh:1}):''}`}
const c4=(k,t,bg,i)=>`<div><div class="cap">${k?`<span>${k}</span>`:""}${t}</div><div class="zoom" style="background-image:url(${bg})"><div class="in">${i}</div></div></div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:400},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style><div style="display:grid;grid-template-columns:439px 439px;gap:20px 18px">${c4('','Yours now',CUR,'')}${c4(1,'Upgraded: one piece per item',CLN,card(1,3))}${c4(2,'You pick one up',CLN,card(2,3,{pop:1}))}${c4(3,'Done, shows what is next',CLN,card(3,3,{done:1}))}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:'upgrade.png',fullPage:true});await br.close()})();
