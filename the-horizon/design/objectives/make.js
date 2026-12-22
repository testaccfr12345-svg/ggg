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
// A checklist
function A(x,y,st){ // st: 'play' | 'step'
  let h=haze(x-26,y-18,W+60,132,.17);
  h+=txt(x,y,21,'First steps')+line(x,y+25,W,CR,.95);
  const rows=st=='step'?[['Collect wood','done',''],['Collect stone','flash','5/5'],['Light a fire','todo','']]:[['Collect wood','done',''],['Collect stone','now','2/5'],['Light a fire','todo','']];
  rows.forEach((r,i)=>{const Yy=y+39+i*22;
    const s=r[1];h+=box(x,Yy+1,s=='flash'?'pop':s,15);
    h+=txt(x+23,Yy,17,r[0],{o:s=='done'?.62:s=='todo'?.8:1,c:s=='flash'?Y:CR});
    if(s=='done')h+=strike(x+21,Yy+7,81,.8);
    if(r[2])h+=txt(0,Yy,17,r[2],{r:x+W,c:s=='flash'?Y:CR});
  });return h}
function B(x,y){let h=haze(x-26,y-18,W+60,112,.17);
  h+=txt(x,y,21,'First steps')+line(x,y+25,W,CR,.95)+txt(x,y+39,17,'Collect stone')+txt(0,y+39,17,'2/5',{r:x+W})+tally(x+1,y+62,4);return h}
function C(x,y){let h=haze(x-26,y-18,W+60,70,.17);
  h+=txt(x,y,18,'Collect stone')+txt(0,y,18,'2/5',{r:x+W})+line(x,y+23,W,CR,.38)+line(x,y+23,W,Y,1,40);return h}
function pop(cx,y,kind,title,done){let h=haze(cx-120,y-14,240,80,.15);
  h+=txt(cx,y,14,kind,{mid:1,c:Y,ls:2.5})+txt(cx,y+17,27,title,{mid:1})+line(cx-62,y+49,124,CR,.9);
  if(done)h=h.replace('</div><div class="ln"',`</div>${`<svg class="t" style="left:${cx+58}px;top:${y+15}px;filter:drop-shadow(0 1px 1.500px rgba(0,0,0,.5))" width="24" height="24" viewBox="0 0 14 14" fill="none"><path d="M2 7.500C3.300 8.800 4.300 10.200 5 11.800 6.900 7.200 9.300 3.800 12.800 1" stroke="${Y}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>`}<div class="ln"`);
  return h}
const drop=c=>`<svg width="11" height="14" viewBox="0 0 11 14"><path d="M5.500 13.200S.8 8.600.8 5.300a4.700 4.700 0 0 1 9.400 0c0 3.300-4.700 7.900-4.700 7.900z" fill="${c}"/><circle cx="5.500" cy="5.200" r="1.700" fill="rgba(0,0,0,.28)"/></svg>`;
function compass(cx,top){const HD=55,Wd=300,sp=83;let h=haze(cx-180,top-14,360,66,.2);
  for(let a=0;a<360;a+=15){const rel=((a-HD+540)%360)-180;if(Math.abs(rel)>sp/2||Math.abs(rel)<7)continue;const x=cx+rel/sp*Wd,f=Math.max(.15,1-Math.pow(Math.abs(rel)/(sp/2),4)),L={0:'N',90:'E',180:'S',270:'W'}[a];
    if(L)h+=`<div class="t" style="left:${x}px;top:${top+1}px;transform:translateX(-50%);font-size:20px;line-height:20px;opacity:${f}">${L}</div>`;
    else if(a%45==0)h+=`<div class="t" style="left:${x}px;top:${top+6}px;width:1.500px;height:10px;background:${CR};opacity:${f*.7}"></div>`;
    else h+=`<div class="t" style="left:${x}px;top:${top+5}px;transform:translateX(-50%);font-size:14px;line-height:14px;opacity:${f*.85}">${a}</div>`}
  h+=`<div class="t" style="left:${cx-4.500}px;top:${top-3}px;border-left:4.500px solid transparent;border-right:4.500px solid transparent;border-top:6px solid ${Y}"></div><div class="t" style="left:${cx}px;top:${top+4}px;transform:translateX(-50%);font-size:17px;line-height:17px;color:${Y}">${HD}</div>`;
  [['Home',Y,24],['Copper','#7EC8EE',82]].forEach(p=>{const x=cx+(p[2]-HD)/sp*Wd;h+=`<div class="t" style="left:${x}px;top:${top+25}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;gap:2px;font-size:12px;line-height:12px">${drop(p[1])}${p[0]}</div>`});return h}
const Z=1.9;
const zoom=(inner,x,y,z=Z)=>`<div class="zoom"><div class="in" style="left:${x}px;top:${y}px;transform:scale(${z})">${inner}</div></div>`;
const cell=(b1,t,s,z)=>`<div class="cell"><div class="cap">${b1?`<b>${b1}</b>`:''}${t}<i>${s}</i></div>${z}</div>`;
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>
<div class="cap"><b>A</b>in the game<i>my pick</i></div>
<div class="game">${compass(448,62)}${A(60,170,'play')}</div>
<div class="row">${cell('A','Checklist','shows every step',zoom(A(0,0,'play'),68,62))}${cell('B','Tally marks','like your health bar',zoom(B(0,0),68,72))}</div>
<div class="row">${cell('C','Line fills up','smallest',zoom(C(0,0),68,105))}${cell('A','Step done','check draws in, turns yellow',zoom(A(0,0,'step'),68,62))}</div>
<div class="row">${cell('','New quest','top middle, 2.5 seconds',zoom(pop(0,0,'NEW QUEST','First steps'),219.500,85,1.8))}${cell('','Quest done','same spot',zoom(pop(0,0,'QUEST DONE','First steps',1),219.500,85,1.8))}</div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:800},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:'objectives_v1.png',fullPage:true});await br.close()})();
