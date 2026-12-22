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
const pl=(x,y,s,str,o={})=>`<div class="t" style="${o.r!=null?`right:calc(100% - ${o.r}px)`:`left:${x}px`};top:${y}px;font-size:${s}px;line-height:${o.h||s}px;color:${o.c||CR};${o.ls?`letter-spacing:${o.ls}px;`:''}${o.mid?'transform:translateX(-50%);':''}">${str}</div>`;
const O=(x,y,btn)=>pl(x,y,17,'FIRST STEPS',{ls:1})+line(x,y+23,162,CR,1)+pl(x,y+34,16,'Collect wood')+pl(0,y+34,16,'4/10',{r:x+162})+(btn?`<div class="t" style="left:${x}px;top:${y+60}px;width:44px;height:26px;border-radius:7px;background:${Y};color:#1B1A14;font-size:15px;line-height:26px;text-align:center">+1</div>`:'');
const PO=(cx,y,k,t)=>pl(cx,y,15,k,{mid:1,c:Y,ls:3})+pl(cx,y+17.75,24,t,{mid:1});
const zoom=(inner,x,y,z)=>`<div class="zoom"><div class="in" style="left:${x}px;top:${y}px;transform:scale(${z})">${inner}</div></div>`;
const cell=(t,z)=>`<div class="cell"><div class="cap">${t}</div>${z}</div>`;
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>
<div class="cap">The old one, in the game</div>
<div class="game">${PO(448,14,'NEW QUEST','First Steps')}${O(64,149,1)}</div>
<div class="row">${cell('Quest tracker',zoom(O(0,0,1),66,68,1.9))}${cell('Quest finished',zoom(PO(0,0,'QUEST COMPLETED','First Steps'),219,100,1.7))}</div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:800},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(400);await p.screenshot({path:'objectives_old.png',fullPage:true});await br.close()})();
