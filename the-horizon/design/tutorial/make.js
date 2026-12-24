// tutorial ideas on his own screens, 1 unit = 1 pt of the 896x414 phone
const fs=require('fs'),{chromium}=require('playwright'),T='/tmp/claude-0/s/616169558719/scratchpad/tut/';
const u=(f,m='image/png')=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`,FONT=u('/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf','font/ttf');
const Y='#E9B949',CR='#EDE8DC',PT='#EADCC0';
let sd=11;const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647-.5};
const tx=(x,y,s,t,o={})=>`<div class="t" style="left:${x}px;top:${y}px;transform:translate(${o.l?0:'-50%'},-50%);font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.o??1}">${t}</div>`;
const svg=(i,o='')=>`<svg class="a" width="896" height="414" viewBox="0 0 896 414" style="${o}">${i}</svg>`;
// a pen line: a filled shape, thick in the middle, thin at both ends
const pen=(P,w,c,e=.45)=>{const n=P.length,L=[],Q=[];P.forEach((p,i)=>{const a=P[Math.max(0,i-1)],b=P[Math.min(n-1,i+1)],d=Math.hypot(b[0]-a[0],b[1]-a[1])||1,k=w/2*(e+(1-e)*Math.sin(Math.PI*Math.min(1,.08+i/(n-1)*.95)))*(1+R()*.16),nx=-(b[1]-a[1])/d*k,ny=(b[0]-a[0])/d*k;L.push([p[0]+nx,p[1]+ny]);Q.unshift([p[0]-nx,p[1]-ny])});return `<path d="M${[...L,...Q].map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')}Z" fill="${c}" stroke="${c}" stroke-width=".7" stroke-linejoin="round"/>`};
const bez=(a,b,c,n=26)=>[...Array(n+1)].map((_,i)=>{const t=i/n;return [0,1].map(k=>a[k]*(1-t)**2+2*b[k]*t*(1-t)+c[k]*t*t)});
const ring=(x,y,rx,ry,w,c)=>pen([...Array(64)].map((_,i)=>{const a=-2.2+i/63*6.75,g=1+(i/63-.5)*.10+.018*Math.sin(a*3+1);return [x+rx*g*Math.cos(a),y+ry*g*Math.sin(a)]}),w,c,.5);
const arrow=(a,b,c,w,col,h=11)=>{const g=Math.atan2(c[1]-b[1],c[0]-b[0]);return pen(bez(a,b,c),w,col,.6)+[-.62,.55].map(k=>pen(bez([c[0]+1.2*Math.cos(g),c[1]+1.2*Math.sin(g)],[c[0]-h*.5*Math.cos(g+k*.8),c[1]-h*.5*Math.sin(g+k*.8)],[c[0]-h*Math.cos(g+k),c[1]-h*Math.sin(g+k)],8),w,col,.7)).join('')};
// ---- 1 Uncle Stone
const s1=`<img class="a" src="${u('/home/user/ggg/the-horizon/design/level/hud_plate.png')}"><img class="t" style="left:299px;top:262px;width:74px;filter:brightness(1.25) drop-shadow(0 1px 2px rgba(0,0,0,.5))" src="${u(T+'head.png')}">`+tx(383,283,14,'Uncle Stone',{l:1,c:Y})+tx(383,305,22,'Pull plants. Make rope.',{l:1});
// ---- 2 the button is shown
const bx=609.7,by=378.2;
const s2=`<img class="a" src="${u(T+'bg_dusk.png')}">`+svg(`<path d="M0 0H896V414H0ZM${bx-17.2} ${by-17.2+3}v28.400a3 3 0 0 0 3 3h28.400a3 3 0 0 0 3-3v-28.400a3 3 0 0 0-3-3h-28.400a3 3 0 0 0-3 3Z" fill="rgb(6,9,8)" fill-opacity=".66" fill-rule="evenodd"/>`+ring(bx,by,27,26,2.6,Y)+arrow([612,270],[640,304],[618,344],2.6,Y))+tx(560,246,27,'Open your backpack');
// ---- 3 footprints on the ground: real feet on a real floor, seen from the eyes of the player
const H=146,EYE=4.5,FL=250,CX=396,pj=(X,Z)=>[CX+FL*X/Z,H+FL*EYE/Z];
const path=Z=>-.05+.0046*Z*Z*.92,foot=(Z,side)=>{const X0=path(Z)+side*.62,sl=.0092*Z*.92,k=1.55,el=(cx,cz,rx,rz,n=18)=>'M'+[...Array(n)].map((_,i)=>{const a=i/n*6.283,x=cx+rx*Math.cos(a),z=cz+rz*Math.sin(a);return pj(X0+(x+z*sl)*k,Z+(z-x*sl)*k).map(v=>v.toFixed(2)).join(' ')}).join('L')+'Z';
 const s=side;return el(-s*.01,-.36,.20,.24)+el(s*.05,-.06,.165,.34)+el(0,.26,.27,.25)+el(-s*.21,.62,.105,.13)+el(-s*.02,.68,.075,.10)+el(s*.12,.64,.065,.09)+el(s*.235,.56,.06,.08)+el(s*.325,.46,.052,.07)};
let fs3='';for(let i=0;i<13;i++){const Z=7.1+i*2.55;fs3+=`<path d="${foot(Z,i%2?1:-1)}" fill="${PT}" fill-opacity="${(.95-.028*i).toFixed(2)}"/>`}
const s3=`<img class="a" src="${u(T+'bg_day.png')}">`+svg(fs3)+svg(arrow([448,108],[452,121],[444,140],3,Y,11),'filter:drop-shadow(0 1px 1px rgba(0,0,0,.35))')+tx(446,90,22,'Pull this plant');
// ---- 4 the cave wall
const pill=(x,w)=>`<div class="t" style="left:${x}px;top:12px;width:${w}px;height:44px;border-radius:22px;background:url(${u(T+'bg_dusk.png')}) -${x}px -12px/896px 414px"></div>`;
const s4=(fs.existsSync(T+'wall.png')?`<img class="a" src="${u(T+'wall.png')}">`:'')+pill(64,44)+pill(116,96)+tx(448,376,19,'Tap to start',{o:.85});
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${CR};width:1864px;padding:30px 24px 30px}
.g{display:grid;grid-template-columns:896px 896px;gap:30px 24px}.c{font-size:40px;line-height:48px;margin-bottom:10px}.c b{font-weight:400;color:${Y};margin-right:14px}.c i{font-style:normal;opacity:.62;font-size:27px;margin-left:14px}
.v{position:relative;overflow:hidden;width:896px;height:414px;border-radius:12px;background:#222}.a{position:absolute;left:0;top:0;width:896px;height:414px}.t{position:absolute;white-space:nowrap;text-shadow:0 1px 3px rgba(0,0,0,.6)}`;
const N=[['Uncle Stone','he tells you what to do',s1],['Show the button','screen goes dark, you see where to tap',s2],['Footprints','they lead you to the thing you need',s3],['Cave wall','one picture when you join the first time',s4]];
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1864,height:900},deviceScaleFactor:1.5});
await p.setContent(`<style>${css}</style><div class="g">${N.map(([t,d,h],i)=>`<div><div class="c"><b>${i+1}</b>${t}<i>${d}</i></div><div class="v" id="v${i+1}">${h}</div></div>`).join('')}</div>`);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(250);
await p.screenshot({path:'tutorial_v1.png',fullPage:true});for(const i of [1,2,3,4])await (await p.$('#v'+i)).screenshot({path:T+'v'+i+'.png'});await b.close()})();
