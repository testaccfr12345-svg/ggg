const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m='image/png')=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const GAME=b('bg_game.png'),IT=b('items/fiber.png'),Y='#E9B949',CR='#EDE8DC';
function hand(cx,cy,r,a0,a1,w,c,k,grow=0,tap=0){const N=700,O=[],I=[];for(let i=0;i<=N;i++){const f=i/N,a=(a0+(a1-a0)*f-90)*Math.PI/180,e=Math.min(f,1-f)*Math.abs(a1-a0)*Math.PI/180*r,W=w*(1-tap*Math.pow(f,1.6)),tp=e<W/2?Math.sqrt(Math.max(0,1-Math.pow(1-e/(W/2),2))):1,R=r+grow*f+Math.sin(a*2+k)*.75+Math.sin(a*3+k*2)*.4,h=W/2*tp*(1+.13*Math.sin(a*2+k*1.7)+.05*Math.sin(a*5+k));O.push([cx+(R+h)*Math.cos(a),cy+(R+h)*Math.sin(a)]);I.push([cx+(R-h)*Math.cos(a),cy+(R-h)*Math.sin(a)])}
return `<path d="M${O.concat(I.reverse()).map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')}Z" fill="${c}"/>`}
const disc=(cx,cy,r,k,c)=>{let p=[];for(let i=0;i<180;i++){const a=i*Math.PI/90,R=r+Math.sin(a*2+k)*.6+Math.sin(a*3+k*2)*.35;p.push((cx+R*Math.cos(a)).toFixed(2)+' '+(cy+R*Math.sin(a)).toFixed(2))}return `<path d="M${p.join('L')}Z" fill="${c}"/>`};
const sv=s=>`<svg class="t" style="left:0;top:0;overflow:visible;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.5))" width="4" height="4" fill="none" stroke-linecap="round">${s}</svg>`;
const item=(cx,cy,s)=>`<img class="t" src="${IT}" style="left:${cx-s/2}px;top:${cy-s/2}px;width:${s}px;height:${s}px;filter:drop-shadow(0 1px 2px rgba(0,0,0,.5))">`;
const tx=(x,y,s,t,c=CR)=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;color:${c};text-shadow:0 1px 2px rgba(0,0,0,.65)">${t}</div>`;
const haze=`<div class="t" style="left:262px;top:44px;width:372px;height:148px;background:radial-gradient(closest-side,rgba(0,0,0,.55),rgba(0,0,0,.33) 55%,transparent)"></div>`;
const words=tx(436,85,13,'Achievement',Y)+tx(436,99,27,'Fiber collector')+tx(436,130,15,'Collect 3 fiber');
const X=386,V=116;
const BG='#475049',box=`<div class="t" style="left:${X}px;top:${V-37}px;width:232px;height:74px;border-radius:0 12px 12px 0;background:rgba(18,22,19,.9)"></div>`;
const full=(r,w,c,k)=>{const O=[],I=[];for(let i=0;i<360;i++){const a=i*Math.PI/180,R=r+Math.sin(a*2+k)*.45+Math.sin(a*3+k*2)*.25,h=w/2*(1+.13*Math.sin(a*2+k*1.7)+.05*Math.sin(a*5+k)),q=t=>(X+t*Math.cos(a)).toFixed(2)+' '+(V+t*Math.sin(a)).toFixed(2);O.push(q(R+h));I.push(q(R-h))}return `<path fill-rule="evenodd" d="M${O.join('L')}ZM${I.join('L')}Z" fill="${c}"/>`};
const F=item(X,V,50),bd=r=>disc(X,V,r,1,BG);
const S=[['Yours, ring finished',box+sv(disc(X,V,41,1,'#121613')+bd(36)+full(35.5,6.4,Y,1))+F],['Brush ring',sv(bd(33)+hand(X,V,34.5,24,412,7.4,Y,2,6.5,.68))+F],['3 finished pieces',sv(bd(30.5)+[0,120,240].map(q=>hand(X,V,37,q+6,q+114,7.4,Y,2)).join(''))+F],['Double ring',sv(disc(X,V,41,1,'#121613')+bd(31)+full(38.5,5.6,Y,1)+full(31.5,1.8,Y,2.2))+item(X,V,46)]];
const G=1.32,GX=318,GY=38;
const card=(a,i)=>`<div><div class="cap"><span>${i+1}</span>${a[0]}</div><div style="position:relative;overflow:hidden;border-radius:10px;width:439px;height:208px;background:url(${GAME}) ${-GX*G}px ${-GY*G}px/${896*G}px ${414*G}px"><div style="position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(${G}) translate(${-GX}px,${-GY}px)">${haze}${a[1]}${words}</div></div></div>`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:940,height:300},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>@font-face{font-family:PH;src:url(${b('PatrickHand-Regular.ttf','font/ttf')})}*{box-sizing:border-box;margin:0}body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}.t{position:absolute;white-space:nowrap}.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}</style><div style="display:grid;grid-template-columns:439px 439px;gap:20px 18px">${S.map(card).join('')}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(250);await p.screenshot({path:'fiber.png',fullPage:true});await br.close()})();
