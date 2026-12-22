const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const CUR=b('current.png','image/png'),CLN=b('clean.png','image/png'),IT=b('item.png','image/png'),FONT=b('PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC',Z=1.29,BX=92,BY=266;
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}
.zoom{position:relative;overflow:hidden;border-radius:10px;width:439px;height:214px;background-size:${1792*Z}px ${828*Z}px;background-position:${-BX*Z}px ${-BY*Z}px}.in{position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(${Z}) translate(${-BX}px,${-BY}px)}`;
const tx=(x,y,s,str,o={})=>`<div class="t" style="${o.r?`right:calc(100% - ${x}px)`:`left:${x}px`};top:${y}px;font-size:${s}px;line-height:${s}px;color:${o.c||CR};text-shadow:0 1px 3px rgba(0,0,0,.65)">${str}</div>`;
const haze=(x,y,w,h,a)=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:radial-gradient(closest-side,rgba(0,0,0,${a}),rgba(0,0,0,${a*.6}) 55%,transparent)"></div>`;
const item=(cx,cy,s)=>`<img class="t" src="${IT}" style="left:${cx-s/2}px;top:${cy-s/2}px;width:${s}px;height:${s}px;filter:drop-shadow(0 1px 2px rgba(0,0,0,.45))">`;
const wob=(a,k)=>Math.sin(a*2+k)*1.1+Math.sin(a*3+k*2.3)*.45;
function hand(cx,cy,r,a0,a1,w,c,o,k,full){const N=120,O=[],I=[];for(let i=0;i<=N;i++){const f=i/N,a=(a0+(a1-a0)*f-90)*Math.PI/180,e=Math.min(f,1-f)*Math.abs(a1-a0)*Math.PI/180*r,tp=full?1:e<w/2?Math.sqrt(Math.max(0,1-Math.pow(1-e/(w/2),2))):1,R=r+Math.sin(a*2+k)*.75+Math.sin(a*3+k*2)*.4,h=w/2*tp*(1+.13*Math.sin(a*2+k*1.7)+.05*Math.sin(a*5+k));
 O.push([cx+(R+h)*Math.cos(a),cy+(R+h)*Math.sin(a)]);I.push([cx+(R-h)*Math.cos(a),cy+(R-h)*Math.sin(a)])}
 const P=q=>q.map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L');
 return full?`<path fill-rule="evenodd" d="M${P(O)}ZM${P(I)}Z" fill="${c}" fill-opacity="${o}"/>`:`<path d="M${P(O.concat(I.reverse()))}Z" fill="${c}" fill-opacity="${o}"/>`}
const disc=(cx,cy,r,k)=>{let p=[];for(let i=0;i<90;i++){const a=i*4*Math.PI/180,R=r+Math.sin(a*2+k)*.75+Math.sin(a*3+k*2)*.4;p.push((cx+R*Math.cos(a)).toFixed(2)+' '+(cy+R*Math.sin(a)).toFixed(2))}return `<path d="M${p.join('L')}Z" fill="#0e1210" fill-opacity=".6"/>`};
const sv=s=>`<svg class="t" style="left:0;top:0;overflow:visible;filter:drop-shadow(0 1px 1.500px rgba(0,0,0,.5))" width="10" height="10" fill="none" stroke-linecap="round">${s}</svg>`;
const st=(x,y,n,t)=>{const r=[0,1,-.6,.4,-.8];let s='';for(let i=0;i<t;i++){const X=x+i*16.400;s+=`<path d="M${X} ${y+r[i]}C${X-1.700} ${y+9} ${X-1.300} ${y+18} ${X+1.500} ${y+28+r[i]}" stroke="${i<n?Y:CR}" stroke-opacity="${i<n?1:.3}" stroke-width="5.800"/>`}return sv(s)};
const H=haze(64,266,340,160,.45),ring=disc(165,346,37,2)+hand(165,346,37,0,360,6.2,CR,.3,2,1)+hand(165,346,37,0,122,6.6,Y,1,2);
const old=haze(70,280,330,140,.5)+sv(hand(165,346,37,129,356,5.200,CR,.36,2)+hand(165,346,37,2,124,8,Y,1,2))+item(165,346,50)+tx(220,317,28,'Collect fiber')+tx(220,350,23,'Pull plants',{c:Y})+tx(352,317,28,'1/3');
const A=H+sv(ring)+item(165,346,54)+tx(221,317,28,'Collect fiber')+tx(221,350,23,'1/3')+tx(259,350,23,'Pull plants',{c:Y});
const B=H+sv(ring)+item(165,343,54)+tx(181,367,25,'1/3',{r:1}).replace('0 1px 3px rgba(0,0,0,.65)','0 0 3px #000,0 0 3px #000,0 1px 4px #000')+tx(221,317,28,'Collect fiber')+tx(221,350,23,'Pull plants',{c:Y});
const C=H+sv(disc(165,346,37,2)+hand(165,346,37,7,113,6.8,Y,1,2)+hand(165,346,37,127,233,6.8,CR,.34,2)+hand(165,346,37,247,353,6.8,CR,.34,2))+item(165,346,54)+tx(221,317,28,'Collect fiber')+tx(221,350,23,'1/3')+tx(259,350,23,'Pull plants',{c:Y});
const c4=(k,t,bg,i)=>`<div><div class="cap">${k?`<span>${k}</span>`:''}${t}</div><div class="zoom" style="background-image:url(${bg})"><div class="in">${i}</div></div></div>`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:940,height:400},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style><div style="display:grid;grid-template-columns:439px 439px;gap:20px 18px">${c4('','Before',CLN,old)}${c4(1,'Fixed ring',CLN,A)}${c4(2,'Count on the ring',CLN,B)}${c4(3,'One stroke per item',CLN,C)}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:'ring.png',fullPage:true});await br.close()})();
