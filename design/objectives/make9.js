const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const BG=b('bg_hud.png','image/png'),FONT=b('PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC',DK='#1B1A14';
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.sh{text-shadow:0 1px 2px rgba(0,0,0,.65),0 0 7px rgba(0,0,0,.35)}
.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}
.zoom{position:relative;overflow:hidden;border-radius:10px;height:255px;background:url(${BG}) -45px -165px/1344px 621px}.in{position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(1.5) translate(-30px,-110px)}`;
const tx=(x,y,s,str,o={})=>`<div class="t ${o.p?'':'sh'}" style="left:${x}px;top:${y}px;${o.w?`width:${o.w}px;text-align:${o.a||'left'};`:''}font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.o??1}">${str}</div>`;
const rc=(x,y,w,h,c)=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:${c}"></div>`;
const X=60;
const list=tx(X,158,14,'First steps',{o:.75})+tx(X,177,18,'2/5',{c:Y})+tx(X+34,177,18,'Collect wood')+tx(X,200,15,'0/1',{o:.6})+tx(X+34,200,15,'Light a fire',{o:.6});
const big=tx(X-1,156,44,'3',{c:Y})+tx(X+25,165,18,'wood left')+tx(X+25,184,13,'First steps',{o:.75});
const block=rc(X,166,38,26,Y)+rc(X+38,166,104,26,'#12140f')+tx(X,171,17,'2/5',{c:DK,p:1,w:38,a:'center'})+tx(X+48,171,16,'Collect wood',{p:1});
const W=150,F=W*.4,bar=(()=>{const row=(c)=>`<div class="t" style="left:9px;top:5px;font-size:16px;line-height:16px;color:${c}">Collect wood</div><div class="t" style="left:${W-40}px;width:32px;text-align:right;top:5px;font-size:16px;line-height:16px;color:${c}">2/5</div>`;
return `<div class="t" style="left:${X}px;top:166px;width:${W}px;height:26px;background:#12140f;overflow:hidden">${row(CR)}<div class="t" style="left:0;top:0;width:${F}px;height:26px;background:${Y};overflow:hidden">${row(DK)}</div></div>`})();
const c4=(k,t,i)=>`<div><div class="cap"><span>${k}</span>${t}</div><div class="zoom"><div class="in">${i}</div></div></div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:600},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style><div style="display:grid;grid-template-columns:439px 439px;gap:20px 18px">${c4(1,'Simple list',list)}${c4(2,'Big number',big)}${c4(3,'Solid block',block)}${c4(4,'Fills up as you collect',bar)}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:'styles.png',fullPage:true});await br.close()})();
