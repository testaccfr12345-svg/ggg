const fs=require('fs'),{chromium}=require('playwright');
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const LINE=b('../../handoff/Images/Horizon_ObjectiveLine.png','image/png');
const BG=b('bg_hud.png','image/png'), FONT=b('PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC';
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.sh{text-shadow:0 1px 2.5px rgba(0,0,0,.6),0 0 6px rgba(0,0,0,.28)}
.cap{font-size:25px;line-height:30px;margin:0 0 8px 2px}.cap i{font-style:normal;opacity:.55;font-size:20px;margin-left:8px}.cap b{font-weight:400;color:${Y};margin-right:8px}
.game{position:relative;width:896px;height:414px;overflow:hidden;border-radius:10px;background:url(${BG}) 0 0/896px 414px}
.row{display:flex;gap:18px;margin-top:24px}.cell{width:439px}
.zoom{position:relative;width:439px;height:290px;overflow:hidden;border-radius:10px;background:linear-gradient(#7fb0c6 0%,#a3c6cc 34%,#71895c 35.5%,#5d7a4c 100%)}
.in{position:absolute;transform-origin:0 0}
.ln{position:absolute;-webkit-mask:url(${LINE}) 0 0/100% 100% no-repeat;mask:url(${LINE}) 0 0/100% 100% no-repeat}
svg{display:block;overflow:visible}`;
const line=(x,y,w,col,op,clip)=>`<div class="ln" style="left:${x}px;top:${y}px;width:${w}px;height:7px;background:${col};opacity:${op};${clip!=null?`clip-path:inset(0 ${100-clip}% 0 0)`:''}"></div>`;
const haze=(x,y,w,h,a)=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:radial-gradient(closest-side,rgba(0,0,0,${a}),rgba(0,0,0,${a*.62}) 55%,rgba(0,0,0,0))"></div>`;
const txt=(x,y,s,str,o={})=>`<div class="t sh" style="${o.r!=null?`right:calc(100% - ${o.r}px)`:`left:${x}px`};top:${y}px;font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.o??1};${o.ls?`letter-spacing:${o.ls}px;`:''}${o.mid?'transform:translateX(-50%);':''}">${str}</div>`;
const box=(x,y,st,s=14)=>`<svg class="t" style="left:${x}px;top:${y}px;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.45))" width="${s}" height="${s}" viewBox="0 0 14 14" fill="none" stroke-linecap="round" stroke-linejoin="round"><path d="M1.7 2.1C5 1.5 9 1.9 12.3 1.6c-.2 3.6.3 7.2 0 10.7-3.4.3-7-.2-10.5.2C1.5 9 2 5.500 1.700 2.100z" stroke="${CR}" stroke-opacity="${st=='done'?.55:st=='now'?1:.6}" stroke-width="1.35"/>${st=='done'||st=='pop'?`<path d="M3.600 7.100C4.700 8.300 5.500 9.400 6.200 10.700 8 6.600 10.600 3 14.400 -.4" stroke="${Y}" stroke-width="2.1"/>`:''}</svg>`;
const strike=(x,y,w,o)=>`<svg class="t" style="left:${x}px;top:${y}px;opacity:${o}" width="${w}" height="6" viewBox="0 0 100 6" preserveAspectRatio="none" fill="none"><path d="M0 3.600C18 1.800 30 4.600 50 3 68 1.700 82 4.200 100 2.400" stroke="${CR}" stroke-width="1.5" vector-effect="non-scaling-stroke" stroke-linecap="round"/></svg>`;
const tally=(x,y,n)=>{let h='';const j=[0,.5,-.3,.2,-.4,.3,0,-.3,.4,-.1];for(let i=0;i<10;i++){const X=x+i*7.6+(i>4?6.5:0);h+=`<svg class="t" style="left:${X}px;top:${y+j[i]}px;opacity:${i<n?1:.28};filter:drop-shadow(0 1px 1.500px rgba(0,0,0,.45))" width="4" height="15" viewBox="0 0 4 15"><path d="M1.500 1C.9 5 1 9.500 2 14" stroke="${CR}" stroke-width="2.3" fill="none" stroke-linecap="round"/></svg>`}return h};
const W=160;

const IT={};for(const n of ['planks','stone','torch'])IT[n]=b('items/'+n+'.png','image/png');
const pic=(n,x,y,s,o=1)=>`<div class="t" style="left:${x}px;top:${y}px;width:${s}px;height:${s}px;opacity:${o};background:url(${IT[n]}) center/contain no-repeat;filter:drop-shadow(0 1px 2px rgba(0,0,0,.4))"></div>`;
const check=(x,y,s,w=2.3)=>`<svg class="t" style="left:${x}px;top:${y}px;filter:drop-shadow(0 1px 2px rgba(0,0,0,.7))" width="${s}" height="${s}" viewBox="0 0 14 14" fill="none"><path d="M2 7.500C3.300 8.800 4.300 10.200 5 11.800 6.900 7.200 9.300 3.800 12.800 1.500" stroke="${Y}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
const rect=(x,y,w,h,r,bg,ex='')=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:${r}px;background:${bg};${ex}"></div>`;
// 1 ring badge
function R(x,y,p=.4,cnt='2/5',done){const S=56,r=26,C=2*Math.PI*r;
  let h=rect(x,y,S,S,28,'rgba(16,21,19,.55)');
  h+=`<svg class="t" style="left:${x}px;top:${y}px;transform:rotate(-90deg)" width="${S}" height="${S}"><circle cx="28" cy="28" r="${r}" fill="none" stroke="${CR}" stroke-opacity=".22" stroke-width="3.200"/><circle cx="28" cy="28" r="${r}" fill="none" stroke="${Y}" stroke-width="3.200" stroke-linecap="round" stroke-dasharray="${C*p} ${C}"/></svg>`;
  h+=pic('stone',x+7,y+7,42,done?.4:1)+(done?check(x+16,y+16,24):'');
  h+=txt(x+67,y+7,14,'First steps',{o:.85})+txt(x+67,y+25,21,`Collect stone <span style="color:${Y};margin-left:5px">${cnt}</span>`);return h}
// 2 card
function K(x,y,p=.4,cnt='2/5',done){const Wd=204,H=60;
  let h=rect(x,y,Wd,H,13,'rgba(16,21,19,.66)')+rect(x+8,y+8,44,44,9,'rgba(255,255,255,.08)')+pic('stone',x+10,y+10,40,done?.4:1)+(done?check(x+19,y+19,22):'');
  const n=(X,Yy,s,str,o={})=>txt(X,Yy,s,str,o).replace('t sh','t');
  for(let i=0;i<3;i++)h+=rect(x+Wd-35+i*9,y+12,6,6,3,i==0||(done&&i==1)?Y:i==1?CR:'rgba(237,232,220,.28)');
  h+=n(x+62,y+8,14,'First steps',{o:.68})+n(x+62,y+24,18,'Collect stone')+n(0,y+24,18,cnt,{r:x+Wd-11,c:Y});
  h+=rect(x+62,y+47,Wd-73,4,2,'rgba(0,0,0,.5)')+rect(x+62,y+47,(Wd-73)*p,4,2,Y);return h}
// 3 slots
function slot(x,y,n,st,cnt){const S=44;let h='';
  h+=`<div class="t" style="left:${x}px;top:${y}px;width:${S}px;height:${S}px;border-radius:7px;background:rgba(16,21,19,.56);transform:scale(${st=='now'||st=='flash'?1.08:1})">`;
  if(st=='now')h+=rect(0,0,S,S,7,'linear-gradient(to top,rgba(237,232,220,.35),rgba(237,232,220,0) 75%)');
  if(st=='flash')h+=rect(0,0,S,S,7,'linear-gradient(to top,rgba(233,185,73,.6),rgba(233,185,73,0) 85%)');
  h+=pic(n,5,st=='done'||st=='flash'?5:2,34,st=='done'?.38:st=='flash'?.55:st=='todo'?.75:1);
  if(st=='done'||st=='flash')h+=check(12,12,20);
  else if(cnt)h+=`<div class="t sh" style="right:4px;bottom:2px;font-size:14px;line-height:14px">${cnt}</div>`;
  return h+'</div>'}
function S3(x,y,st){const f=st=='step';
  let h=txt(x,y,19,'First steps');
  h+=slot(x,y+27,'planks','done')+slot(x+51,y+27,'stone',f?'flash':'now','2/5')+slot(x+102,y+27,'torch','todo','1');
  h+=txt(x,y+77,17,f?'Stone done':'Collect stone',{c:f?Y:CR});return h}
const chip=(cx,y,k)=>`<div class="t" style="left:${cx}px;top:${y}px;transform:translateX(-50%);height:21px;padding:0 10px;border-radius:6px;background:${Y};color:#1B1A14;font-size:15px;line-height:21px">${k}</div>`;
const PP=(cx,y,k,t,d)=>chip(cx,y,k)+txt(cx,y+27,30,t,{mid:1})+(d?check(cx+66,y+28,26):'');
const drop=c=>`<svg width="11" height="14" viewBox="0 0 11 14"><path d="M5.500 13.200S.8 8.600.8 5.300a4.700 4.700 0 0 1 9.400 0c0 3.300-4.700 7.900-4.700 7.900z" fill="${c}"/><circle cx="5.500" cy="5.200" r="1.700" fill="rgba(0,0,0,.28)"/></svg>`;
function compass(cx,top){const HD=55,Wd=300,sp=83;let h=haze(cx-180,top-14,360,66,.2);
  for(let a=0;a<360;a+=15){const rel=((a-HD+540)%360)-180;if(Math.abs(rel)>sp/2||Math.abs(rel)<7)continue;const x=cx+rel/sp*Wd,f=Math.max(.15,1-Math.pow(Math.abs(rel)/(sp/2),4)),L={0:'N',90:'E',180:'S',270:'W'}[a];
    if(L)h+=`<div class="t" style="left:${x}px;top:${top+1}px;transform:translateX(-50%);font-size:20px;line-height:20px;opacity:${f}">${L}</div>`;
    else if(a%45==0)h+=`<div class="t" style="left:${x}px;top:${top+6}px;width:1.500px;height:10px;background:${CR};opacity:${f*.7}"></div>`;
    else h+=`<div class="t" style="left:${x}px;top:${top+5}px;transform:translateX(-50%);font-size:14px;line-height:14px;opacity:${f*.85}">${a}</div>`}
  h+=`<div class="t" style="left:${cx-4.500}px;top:${top-3}px;border-left:4.500px solid transparent;border-right:4.500px solid transparent;border-top:6px solid ${Y}"></div><div class="t" style="left:${cx}px;top:${top+4}px;transform:translateX(-50%);font-size:17px;line-height:17px;color:${Y}">${HD}</div>`;
  [['Home',Y,24],['Copper','#7EC8EE',82]].forEach(p=>{const x=cx+(p[2]-HD)/sp*Wd;h+=`<div class="t" style="left:${x}px;top:${top+25}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;gap:2px;font-size:12px;line-height:12px">${drop(p[1])}${p[0]}</div>`});return h}

const cell=(b1,t,s,inner,x,y,z,bx=-10,by=-150)=>`<div class="cell"><div class="cap">${b1?`<b>${b1}</b>`:''}${t}<i>${s}</i></div><div class="zoom" style="background:url(${BG}) ${bx*z}px ${by*z}px/${896*z}px ${414*z}px"><div class="in" style="left:${x}px;top:${y}px;transform:scale(${z})">${inner}</div></div></div>`;
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>
<div class="cap"><b>1</b>Card, in the game<i>my pick</i></div>
<div class="game">${compass(448,62)}${K(60,172)}</div>
<div class="row">${cell('1','Card','item, count, bar, step dots',K(0,0),41,92,1.75)}${cell('','Step done','bar full, check pops in',K(0,0,1,'5/5',1),41,92,1.75)}</div>
<div class="row">${cell('2','Ring','fills around the item',R(0,0),46,92,1.75)}${cell('','Step done','ring full, check pops in',R(0,0,1,'5/5',1),46,92,1.75)}</div>
<div class="row">${cell('3','Item slots','every step, like your hotbar',S3(0,0,'play'),70,48,1.95)}${cell('','Step done','slot glows, check pops in',S3(0,0,'step'),70,48,1.95)}</div>
<div class="row">${cell('','New quest','top middle, 2.5 seconds',PP(0,0,'New quest','First steps'),212.400,40,1.8,-330,-90)}${cell('','Quest done','same spot',PP(0,0,'Quest done','First steps',1),212.400,40,1.8,-330,-90)}</div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:800},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:'objectives_v2.png',fullPage:true});await br.close()})();
