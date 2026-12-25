// guard orders UI: three ways (wheel, quick buttons, guards window), drawn on the 896x414 phone screen
const fs=require('fs'),{chromium}=require('playwright');const D=__dirname+'/../',u=(f,m)=>`data:${m||'image/png'};base64,`+fs.readFileSync(f).toString('base64');
const BG=u(process.argv[3]),F=u(D+'objectives/PatrickHand-Regular.ttf','font/ttf'),C='#EDE8DC',Y='#E9B949';
const I={whistle:'<path d="M20.8 9H9a6 6 0 1 0 5.9 7.1l.3-1.7h5.6a1 1 0 0 0 1-1V10a1 1 0 0 0-1-1Z"/><circle cx="9" cy="15" r="1.7"/><path d="M9 3v2.4M4 4.6l1.5 2M14 4.6l-1.5 2"/>',
follow:'<path d="M4 16v-2.38C4 11.5 2.97 10.5 3 8c.03-2.72 1.49-6 4.5-6C9.37 2 10 3.8 10 5.5c0 3.11-2 5.66-2 8.68V16a2 2 0 1 1-4 0Z"/><path d="M20 20v-2.38c0-2.12 1.03-3.12 1-5.62-.03-2.72-1.49-6-4.5-6C14.63 6 14 7.8 14 9.5c0 3.11 2 5.66 2 8.68V20a2 2 0 1 0 4 0Z"/><path d="M16 17h4M4 13h4"/>',
guard:'<path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/>',
attack:'<path d="M3 21 13.6 10.4"/><path d="M13.2 10.8 14.6 6.2 21 3l-3.2 6.400Z"/><path d="m8.200 13.200 2.600 2.600"/>',
go:'<path d="M4 22V4a1 1 0 0 1 .4-.8A6 6 0 0 1 8 2c3 0 5 2 7.333 2q2 0 3.067-.8A1 1 0 0 1 20 4v10a1 1 0 0 1-.4.8A6 6 0 0 1 16 16c-3 0-5-2-8-2a6 6 0 0 0-4 1.528"/>',
stay:'<path d="M18 11V6a2 2 0 0 0-4 0M14 10V4a2 2 0 0 0-4 0v2M10 10.500V6a2 2 0 0 0-4 0v8"/><path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.500-.86-5.990-2.340l-3.600-3.600a2 2 0 0 1 2.830-2.820L7 15"/>',
back:'<path d="M9 14 4 9l5-5"/><path d="M4 9h10.500a5.500 5.500 0 0 1 0 11H11"/>'};
const ic=(n,s,c=C,w=2)=>`<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" style="display:block">${I[n]}</svg>`;
const O=[['follow','Follow me'],['attack','Attack that'],['go','Go there'],['guard','Guard here'],['stay','Stay'],['back','Fall back']];
const G=[['Rusk',1,'Following'],['Moss',.62,'Guarding'],['Flint',.24,'Fighting']];
const tx=(x,y,s,t,o={})=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;color:${o.c||C};opacity:${o.o||1};transform:translate(${o.l?0:-50}%,-50%)">${t}</div>`;
const round=(x,y,d,n,k,on)=>`<div class="rb${on?' on':''}" style="left:${x-d/2}px;top:${y-d/2}px;width:${d}px;height:${d}px">${ic(n,k)}</div>`;
const hp=(x,y,w,v)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:3px;border-radius:2px;background:rgba(0,0,0,.5)"><div style="width:${v*100}%;height:3px;border-radius:2px;background:${v>.3?C:Y}"></div></div>`;
const W={x:738,y:200,d:58};
const RUN='<circle cx="13" cy="4" r="1"/><path d="m4 17 5 1 .75-1.500M15 21v-4l-4-3 1-6M7 12V9l5-1 3 3 3 1"/>';I.run=RUN;
const big=(x,y,d,n,k,t,f,on)=>`<div class="rb${on?' on':''}" style="left:${x-d/2}px;top:${y-d/2}px;width:${d}px;height:${d}px;flex-direction:column;gap:2px">${ic(n,k)}<div style="font-size:${f}px;line-height:1;white-space:nowrap">${t}</div></div>`;
const fix=big(780,280,58,'run',24,'Sprint',13.5);
const dot=`<div class="a" style="left:440px;top:199px;width:16px;height:16px;background:url(${BG}) -400px -199px/896px 414px"></div>`;
// ---- A wheel
const cx=448,cy=196,r1=140,r0=58,P=(r,a)=>[cx+r*Math.sin(a),cy-r*Math.cos(a)];
let seg='',lab='';O.forEach(([n,t],i)=>{const m=i*Math.PI/3,h=Math.PI/6,g1=2.2/r1,g0=2.2/r0,q=[P(r1,m-h+g1),P(r1,m+h-g1),P(r0,m+h-g0),P(r0,m-h+g0)],s=i==3;
seg+=`<path d="M${q[0]}A${r1} ${r1} 0 0 1 ${q[1]}L${q[2]}A${r0} ${r0} 0 0 0 ${q[3]}Z" fill="${s?'url(#sel)':'none'}"/>`;const d0=P(r0+5,m-h),d1=P(r1-7,m-h);seg+=`<path d="M${d0}L${d1}" stroke="rgba(237,232,220,.16)" stroke-width="1"/>`;
const c=P(101,m);lab+=`<div class="t" style="left:${c[0]}px;top:${c[1]-9}px;transform:translate(-50%,-50%)">${ic(n,28)}</div>`+tx(c[0],c[1]+17,15.5,t)});
const A=`<div class="a full" style="background:rgba(12,11,6,.30)"></div><div class="a" style="left:${cx-r1}px;top:${cy-r1}px;width:${r1*2}px;height:${r1*2}px;border-radius:50%;backdrop-filter:blur(9px);background:rgba(16,21,19,.66);"></div>
<svg class="a full" viewBox="0 0 896 414"><defs><radialGradient id="sel" gradientUnits="userSpaceOnUse" cx="${cx}" cy="${cy}" r="${r1}"><stop offset=".5" stop-color="${C}" stop-opacity=".02"/><stop offset="1" stop-color="${C}" stop-opacity=".34"/></radialGradient></defs>${seg}</svg>${lab}<div class="a" style="left:${cx-r0}px;top:${cy-r0}px;width:${r0*2}px;height:${r0*2}px;border-radius:50%;background:rgba(8,11,10,.55)"></div>${tx(cx,cy-9,24,'Everyone')}${tx(cx,cy+14,14.5,'3 guards',{o:.6})}${round(W.x,W.y,W.d,'whistle',32,1)}`;
// ---- B quick buttons around the whistle button
const Rr=109;let B=round(W.x,W.y,W.d,'whistle',32,1);[[5,'Fall back'],[2,'Go there'],[1,'Attack'],[3,'Guard'],[0,'Follow']].forEach(([k,t],i)=>{const g=(-20-i*35.5)*Math.PI/180;B+=big(W.x+Rr*Math.sin(g),W.y-Rr*Math.cos(g),62,O[k][0],25,t,13.5)});
// ---- C window with every guard
const px=208,py=64,pw=480,ph=268;let Cc=`<div class="a full" style="background:rgba(12,11,6,.16);backdrop-filter:blur(7px)"></div><div class="a" style="left:${px}px;top:${py}px;width:${pw}px;height:${ph}px;border-radius:12px;background:rgba(16,21,19,.68)"></div>`+tx(px+20,py+26,30,'Guards',{l:1})+`<div class="t" style="right:${896-px-pw+20}px;top:${py+28}px;font-size:19px;opacity:.5;transform:translateY(-50%)">3 / 5</div>`;
G.forEach((g,i)=>{const x=px+16+i*151.5,y=py+52,on=i==1;Cc+=`<div class="a card${on?' con2':''}" style="left:${x}px;top:${y}px;width:145px;height:92px"></div>`+tx(x+72.5,y+24,23,g[0])+tx(x+72.5,y+47,15,g[2],{o:.6})+hp(x+20,y+70,105,g[1])});
O.forEach((o,i)=>{const x=px+16+(i%3)*151.5,y=py+156+Math.floor(i/3)*50;Cc+=`<div class="a card" style="left:${x}px;top:${y}px;width:145px;height:44px;background:rgba(255,255,255,.09)"></div><div class="t" style="left:${x+24}px;top:${y+22}px;transform:translate(-50%,-50%)">${ic(o[0],22)}</div>`+tx(x+44,y+22,18,o[1],{l:1})});
const css=`@font-face{font-family:PH;src:url(${F})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${C};width:936px;padding:14px 20px 20px}h1{font-weight:400;font-size:33px;margin:12px 2px 8px}h1 span{opacity:.6;font-size:25px}.v{position:relative;overflow:hidden;width:896px;height:414px;border-radius:12px}.a{position:absolute}.full{left:0;top:0;width:896px;height:414px}.t{position:absolute;white-space:nowrap;line-height:1}
.rb{position:absolute;border-radius:50%;background:rgba(16,21,19,.5);border:1px solid rgba(237,232,220,.25);display:flex;align-items:center;justify-content:center}.rb.on{border-color:rgba(237,232,220,.95)}
.ch{position:absolute;height:44px;border-radius:12px;background:rgba(16,21,19,.66);backdrop-filter:blur(9px);display:flex;align-items:center;justify-content:center;font-size:18px}.con{background:linear-gradient(0deg,rgba(237,232,220,.35),rgba(237,232,220,0) 75%),rgba(16,21,19,.66)}
.card{border-radius:10px;background:rgba(255,255,255,.055)}.con2{background:linear-gradient(0deg,rgba(237,232,220,.35),rgba(237,232,220,0) 75%),rgba(255,255,255,.055)}`;
const v=(id,b)=>`<div class="v" id="${id}"><img class="a full" src="${BG}">${fix}${id=='B'?'':dot}${b}</div>`;
const html=`<style>${css}</style><h1>A &nbsp;Whistle wheel</h1>${v('A',A)}<h1>B &nbsp;Quick buttons</h1>${v('B',B)}<h1>C &nbsp;Guards window</h1>${v('C',Cc)}`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:936,height:600},deviceScaleFactor:1.6});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:process.argv[2],type:'jpeg',quality:92,fullPage:true});await b.close()})();
