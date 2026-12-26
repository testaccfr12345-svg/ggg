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

const REFD='/tmp/claude-0/s/616169558719/scratchpad/obj/refs/';
const RDR=b(REFD+'c2.png','image/png'),DG=b(REFD+'c1.png','image/png');
let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647;
// rough painted box: jagged edge + worn grain
let fid=0;
function rough(x,y,w,h,col,op,sd,amp=3){const id='g'+(fid++),m=6;
  return `<svg class="t" style="left:${x-m}px;top:${y-m}px" width="${w+2*m}" height="${h+2*m}"><defs><filter id="${id}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".11 .16" numOctaves="3" seed="${sd}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="${amp*2}" xChannelSelector="R" yChannelSelector="G" result="d"/><feTurbulence type="fractalNoise" baseFrequency=".55 .7" numOctaves="2" seed="${sd+3}" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -9 7.700" result="m"/><feComposite in="d" in2="m" operator="in"/></filter></defs><g filter="url(#${id})"><rect x="${m}" y="${m}" width="${w}" height="${h}" fill="${col}" fill-opacity="${op}"/></g></svg>`}
const pl=(x,y,s,str,o={})=>txt(x,y,s,str,o).replace('t sh','t');
const soft=(x,y,s,str,o={})=>txt(x,y,s,str,o);
// A: one more row of the health HUD, same columns
function HA(x,y){return haze(x-14,y-17,176,34,.16)+pic('stone',x-4,y-12,24)+soft(x+25,y-9,17,'Collect stone')+soft(x+114,y-9,17,'2/5')}
// B: one sentence on a dark brushed strip
function HB(x,y){return `<div class="t" style="left:${x-22}px;top:${y-15}px;width:256px;height:74px;-webkit-mask:linear-gradient(90deg,#000 50%,transparent 93%);mask:linear-gradient(90deg,#000 50%,transparent 93%)">${rough(6,6,238,58,'#0b0d0b',.7,31,3.5)}</div>`
  +pl(x,y,17,`Collect 5 <span style="color:${Y}">stone</span> to build`)+pl(x,y+22,17,'your first walls.')}
// C: title card
function HC(x,y){return rough(x,y,108,21,'#0b0d0b',.86,12,2.2)+pl(x+9,y+4,13,'NEW OBJECTIVE',{ls:.8})+soft(x,y+27,34,'COLLECT STONE',{ls:.4})+rough(x,y+67,54,22,Y,1,44,2.2)+pl(x+10,y+71,15,'2 of 5',{c:'#1B1A14'})}
const drop=c=>`<svg width="11" height="14" viewBox="0 0 11 14"><path d="M5.500 13.200S.8 8.600.8 5.300a4.700 4.700 0 0 1 9.400 0c0 3.300-4.700 7.900-4.700 7.900z" fill="${c}"/><circle cx="5.500" cy="5.200" r="1.700" fill="rgba(0,0,0,.28)"/></svg>`;
function compass(cx,top){const HD=55,Wd=300,sp=83;let h=haze(cx-180,top-14,360,66,.2);
  for(let a=0;a<360;a+=15){const rel=((a-HD+540)%360)-180;if(Math.abs(rel)>sp/2||Math.abs(rel)<7)continue;const x=cx+rel/sp*Wd,f=Math.max(.15,1-Math.pow(Math.abs(rel)/(sp/2),4)),L={0:'N',90:'E',180:'S',270:'W'}[a];
    if(L)h+=`<div class="t" style="left:${x}px;top:${top+1}px;transform:translateX(-50%);font-size:20px;line-height:20px;opacity:${f}">${L}</div>`;
    else if(a%45==0)h+=`<div class="t" style="left:${x}px;top:${top+6}px;width:1.500px;height:10px;background:${CR};opacity:${f*.7}"></div>`;
    else h+=`<div class="t" style="left:${x}px;top:${top+5}px;transform:translateX(-50%);font-size:14px;line-height:14px;opacity:${f*.85}">${a}</div>`}
  h+=`<div class="t" style="left:${cx-4.500}px;top:${top-3}px;border-left:4.500px solid transparent;border-right:4.500px solid transparent;border-top:6px solid ${Y}"></div><div class="t" style="left:${cx}px;top:${top+4}px;transform:translateX(-50%);font-size:17px;line-height:17px;color:${Y}">${HD}</div>`;
  [['Home',Y,24],['Copper','#7EC8EE',82]].forEach(p=>{const x=cx+(p[2]-HD)/sp*Wd;h+=`<div class="t" style="left:${x}px;top:${top+25}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;gap:2px;font-size:12px;line-height:12px">${drop(p[1])}${p[0]}</div>`});return h}


const game=(i,pins)=>`<div class="game">${compass(448,62)}${i}</div>`;
const pane=(lab,inner)=>`<div class="cell"><div class="lab">${lab}</div><div class="zoom" style="height:170px;${inner}`;
const ref=(lab,img,pos)=>pane(lab,`background:url(${img}) ${pos} no-repeat"></div></div>`);
const our=(inner,x,y,z,bx,by)=>pane('Ours',`background:url(${BG}) ${-bx*z}px ${-by*z}px/${896*z}px ${414*z}px"><div class="in" style="left:0;top:0;transform:scale(${z}) translate(${-bx}px,${-by}px)">${inner}</div></div></div>`);
const html=`<!doctype html><meta charset=utf-8><style>${css}.row{margin-top:12px}.lab{font-size:18px;line-height:22px;opacity:.6;margin:0 0 5px 2px}.sec{margin-top:40px}</style>
<div class="cap"><b>1</b>Part of your health bars<i>my pick</i></div>
${game(HA(60,320))}
<div class="row">${ref('Your clock, same idea',BG,'-1010px -10px/1454px 672px')}${our(HA(60,320),0,0,2,40,302)}</div>
<div class="cap sec"><b>2</b>One sentence<i>shows 6 seconds, then goes away</i></div>
${game(HB(62,160))}
<div class="row">${ref('Red Dead Redemption 2',RDR,'-24px -4px/670px auto')}${our(HB(62,160),0,0,1.7,34,132)}</div>
<div class="cap sec"><b>3</b>Big title<i>shows 6 seconds, then goes away</i></div>
${game(HC(60,142))}
<div class="row">${ref('Days Gone',DG,'0 -8px/600px auto')}${our(HC(60,142),0,0,1.55,34,132)}</div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:800},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:'/tmp/claude-0/s/616169558719/scratchpad/obj/objectives_v3.png',fullPage:true});await br.close()})();
