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

let seed=7;const rnd=()=>(seed=(seed*16807)%2147483647)/2147483647;
// rough painted box: jagged edge + worn grain
let fid=0;
function rough(x,y,w,h,col,op,sd,amp=3){const id='g'+(fid++),m=6;
  return `<svg class="t" style="left:${x-m}px;top:${y-m}px" width="${w+2*m}" height="${h+2*m}"><defs><filter id="${id}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".11 .16" numOctaves="3" seed="${sd}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="${amp*2}" xChannelSelector="R" yChannelSelector="G" result="d"/><feTurbulence type="fractalNoise" baseFrequency=".55 .7" numOctaves="2" seed="${sd+3}" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -9 7.700" result="m"/><feComposite in="d" in2="m" operator="in"/></filter></defs><g filter="url(#${id})"><rect x="${m}" y="${m}" width="${w}" height="${h}" fill="${col}" fill-opacity="${op}"/></g></svg>`}
const pl=(x,y,s,str,o={})=>txt(x,y,s,str,o).replace('t sh','t');
const soft=(x,y,s,str,o={})=>txt(x,y,s,str,o);

const lab=(x,y,w,h,t,s,col,tc,sd,ls=.5)=>rough(x,y,w,h,col,col==Y?1:.84,sd,1.3)+`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;text-align:center;font-size:${s}px;line-height:${h+1}px;letter-spacing:${ls}px;text-indent:${ls}px;color:${tc}">${t}</div>`;
const BK='#0b0d0b',DK='#1B1A14';
// final: label, title, count. x = left edge of the health icons
function T(x,y,st='new'){const top=st=='done'?lab(x,y,38,15,'DONE',10.500,Y,DK,21):st=='new'?lab(x,y,81,15,'NEW OBJECTIVE',10.500,BK,CR,12):'';
  return top+soft(x-.5,y+20,22,'COLLECT STONE',{ls:.3})+(st=='done'?'':lab(x,y+46,38,16,`${st=='up'?3:2} of 5`,12,Y,DK,44,.2))}
function OLD(x,y){return rough(x,y,108,21,BK,.86,12,2.2)+pl(x+9,y+4,13,'NEW OBJECTIVE',{ls:.8})+soft(x,y+27,34,'COLLECT STONE',{ls:.4})+rough(x,y+67,54,22,Y,1,44,2.2)+pl(x+10,y+71,15,'2 of 5',{c:DK})}
const drop=c=>`<svg width="11" height="14" viewBox="0 0 11 14"><path d="M5.500 13.200S.8 8.600.8 5.300a4.700 4.700 0 0 1 9.400 0c0 3.300-4.700 7.900-4.700 7.900z" fill="${c}"/><circle cx="5.500" cy="5.200" r="1.700" fill="rgba(0,0,0,.28)"/></svg>`;
function compass(cx,top){const HD=55,Wd=300,sp=83;let h=haze(cx-180,top-14,360,66,.2);
  for(let a=0;a<360;a+=15){const rel=((a-HD+540)%360)-180;if(Math.abs(rel)>sp/2||Math.abs(rel)<7)continue;const x=cx+rel/sp*Wd,f=Math.max(.15,1-Math.pow(Math.abs(rel)/(sp/2),4)),L={0:'N',90:'E',180:'S',270:'W'}[a];
    if(L)h+=`<div class="t" style="left:${x}px;top:${top+1}px;transform:translateX(-50%);font-size:20px;line-height:20px;opacity:${f}">${L}</div>`;
    else if(a%45==0)h+=`<div class="t" style="left:${x}px;top:${top+6}px;width:1.500px;height:10px;background:${CR};opacity:${f*.7}"></div>`;
    else h+=`<div class="t" style="left:${x}px;top:${top+5}px;transform:translateX(-50%);font-size:14px;line-height:14px;opacity:${f*.85}">${a}</div>`}
  h+=`<div class="t" style="left:${cx-4.500}px;top:${top-3}px;border-left:4.500px solid transparent;border-right:4.500px solid transparent;border-top:6px solid ${Y}"></div><div class="t" style="left:${cx}px;top:${top+4}px;transform:translateX(-50%);font-size:17px;line-height:17px;color:${Y}">${HD}</div>`;
  [['Home',Y,24],['Copper','#7EC8EE',82]].forEach(p=>{const x=cx+(p[2]-HD)/sp*Wd;h+=`<div class="t" style="left:${x}px;top:${top+25}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;gap:2px;font-size:12px;line-height:12px">${drop(p[1])}${p[0]}</div>`});return h}



const game=(i)=>`<div class="game">${compass(448,62)}${i}</div>`;
const view=(t,s,inner,z,bx,by,h=190)=>`<div class="cell"><div class="cap">${t}<i>${s}</i></div><div class="zoom" style="height:${h}px;background:url(${BG}) ${-bx*z}px ${-by*z}px/${896*z}px ${414*z}px"><div class="in" style="left:0;top:0;transform:scale(${z}) translate(${-bx}px,${-by}px)">${inner}</div></div></div>`;

const SP=b('../spear_icons/SpearThrust.png','image/png');
const spear=`<div class="t" style="left:67px;top:140px;width:58px;height:58px;border-radius:29px;background:rgba(16,21,19,.5);box-shadow:inset 0 0 0 1px rgba(237,232,220,.3)"></div><div class="t" style="left:79px;top:152px;width:34px;height:34px;background:${CR};-webkit-mask:url(${SP}) center/contain no-repeat;mask:url(${SP}) center/contain no-repeat"></div>`;

const y=t=>`<span style="color:${Y}">${t}</span>`;
// x = left edge of the health icons, yy = top of the first text line
function S(x,yy,a,c,w=178){const fade='linear-gradient(90deg,#000 72%,transparent 98%)',h=c?47:29;
  return `<div class="t" style="left:${x-16}px;top:${yy-14}px;width:${w+12}px;height:${h+12}px;-webkit-mask:${fade};mask:${fade}">${rough(6,6,w,h,'#0b0d0b',.7,31,2.6)}</div>`+pl(x,yy,15,a)+(c?pl(x,yy+19,15,c):'')}
const A=(x,yy)=>S(x,yy,`Collect 5 ${y('stone')} to build`,'your first walls.');
const B2=(x,yy)=>S(x,yy,`Collect 2 more ${y('stone')} to`,'build your first walls.');
const D=(x,yy)=>S(x,yy,`${y('Done.')} You have 5 stone.`,null);
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>
<div class="game">${compass(448,62)}${A(60,172)}</div>
<div class="row">${view('New','shows 6 seconds',A(60,172),2,36,144,170)}${view('You pick up stone','the number counts down',B2(60,172),2,36,144,170)}</div>
<div class="row">${view('Done','shows 2 seconds',D(60,172),2,36,144,170)}${view('Spear or hook out','moves under the button',spear+A(60,216),1.3,30,133,170)}</div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:800},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:'objectives_v6.png',fullPage:true});await br.close()})();
