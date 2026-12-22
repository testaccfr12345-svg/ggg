const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const BG=b('bg_hud.png','image/png'),FONT=b('PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC',DK='#1B1A14',BX=46,BY=148,Z=1.5;
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.sh{text-shadow:0 1px 2px rgba(0,0,0,.6)}
.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}
.zoom{position:relative;overflow:hidden;border-radius:10px;height:396px;width:286px;background:url(${BG}) ${-BX*Z}px ${-BY*Z}px/${896*Z}px ${414*Z}px}.in{position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(${Z}) translate(${-BX}px,${-BY}px)}`;
const tx=(x,y,s,str,o={})=>`<div class="t ${o.p?'':'sh'}" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.op??1};${o.rot?`transform:rotate(${o.rot}deg);`:''}">${str}</div>`;
const haze=(x,y,w,h,a=.5)=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:radial-gradient(closest-side,rgba(0,0,0,${a}),rgba(0,0,0,${a*.6}) 55%,transparent)"></div>`;
const svg=(x,y,w,h,s,sh=1)=>`<svg class="t" style="left:${x}px;top:${y}px;overflow:visible;${sh?'filter:drop-shadow(0 1px 1px rgba(0,0,0,.45))':''}" width="${w}" height="${h}" fill="none" stroke-linecap="round" stroke-linejoin="round">${s}</svg>`;
const row=(x,y,n,tot)=>{let s='';const r=[0,.5,-.3,.2,-.4];for(let i=0;i<tot;i++){const X=2+i*8.200;s+=`<path d="M${X} ${1.200+r[i]}C${X-.8} 5.500 ${X-.6} 10 ${X+.8} ${15+r[i]}" stroke="${i<n?Y:CR}" stroke-opacity="${i<n?1:.3}" stroke-width="2.900"/>`}return svg(x,y,60,17,s)};
const log=(x,y,k=1)=>svg(x,y,18*k,16*k,`<g transform="scale(${k})" stroke="none" fill="${Y}"><path d="M4.600 1.200L15.800 3.900a2.900 2.900 0 0 1-1.400 5.600L3.300 6.800z"/><path d="M1.200 9.200l11.600.6a2.700 2.700 0 0 1-.3 5.400L1 14.600z"/></g><g transform="scale(${k})" stroke="${DK}" stroke-width="1" stroke-opacity=".75"><circle cx="3.900" cy="4" r="2.700" fill="${Y}"/><circle cx="3.900" cy="4" r=".7"/><circle cx="2.800" cy="11.900" r="2.600" fill="${Y}"/><circle cx="2.800" cy="11.900" r=".7"/></g>`);
const mark=(x,y,w)=>svg(x,y,w,24,`<path d="M3 3.800C${w*.25} 1.600 ${w*.6} 3 ${w-3} .8C${w-1.500} 4 ${w-4} 6.500 ${w-1} 9.500C${w-3.500} 13 ${w+1.500} 15.500 ${w-2} 21.500C${w*.7} 20.600 ${w*.35} 23.600 2 22.400C3.800 18.500 -1 16 1.600 12.500C3 9.500 -.5 7.500 3 3.800z" fill="${Y}"/>`);
const X=60,H=haze(24,196,230,112,.42);
const two=haze(34,284,190,56,.4)+tx(X,301,18,'Collect wood')+log(X-1,320.500,1)+row(X+24.500,320.500,2,5)+tx(X+113.500,319.500,17,'2/5');
const three=H+mark(X-4,211,90)+tx(X+4,213,19,'First steps',{c:DK,p:1,rot:-1})+tx(X,244,18,'Collect wood')+tx(X+92,244,18,'2/5',{c:Y});
const four=H+mark(X-3,203,100)+tx(X+4,205,19,'Collect wood',{c:DK,p:1,rot:-1})+row(X+1,240,2,5)+tx(X+52,238,20,'2/5');
const c4=(k,t,i)=>`<div><div class="cap"><span>${k}</span>${t}</div><div class="zoom"><div class="in">${i}</div></div></div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:476},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style><div style="display:grid;grid-template-columns:286px 286px 286px;gap:19px">${c4(1,'Like health bars',two)}${c4(2,'Yellow marker',three)}${c4(3,'Marker + strokes',four)}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:'styles.png',fullPage:true});await br.close()})();
