const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const b=(f,m='image/png')=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const GAME=b('bg_game.png'),IT=b('items/torch.png'),Y='#E9B949',CR='#EDE8DC';
function hand(cx,cy,r,a0,a1,w,c,k,grow=0,tap=0){const N=700,O=[],I=[];for(let i=0;i<=N;i++){const f=i/N,a=(a0+(a1-a0)*f-90)*Math.PI/180,e=Math.min(f,1-f)*Math.abs(a1-a0)*Math.PI/180*r,W=w*(1-tap*Math.pow(f,1.6)),tp=e<W/2?Math.sqrt(Math.max(0,1-Math.pow(1-e/(W/2),2))):1,R=r+grow*f+Math.sin(a*2+k)*.75+Math.sin(a*3+k*2)*.4,h=W/2*tp*(1+.13*Math.sin(a*2+k*1.7)+.05*Math.sin(a*5+k));O.push([cx+(R+h)*Math.cos(a),cy+(R+h)*Math.sin(a)]);I.push([cx+(R-h)*Math.cos(a),cy+(R-h)*Math.sin(a)])}
return `<path d="M${O.concat(I.reverse()).map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')}Z" fill="${c}"/>`}
const disc=(cx,cy,r,k,c)=>{let p=[];for(let i=0;i<180;i++){const a=i*Math.PI/90,R=r+Math.sin(a*2+k)*.6+Math.sin(a*3+k*2)*.35;p.push((cx+R*Math.cos(a)).toFixed(2)+' '+(cy+R*Math.sin(a)).toFixed(2))}return `<path d="M${p.join('L')}Z" fill="${c}"/>`};
const sv=s=>`<svg class="t" style="left:0;top:0;overflow:visible;filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.5))" width="4" height="4" fill="none" stroke-linecap="round">${s}</svg>`;
const item=(cx,cy,s)=>`<img class="t" src="${IT}" style="left:${cx-s/2}px;top:${cy-s/2}px;width:${s}px;height:${s}px;filter:drop-shadow(0 1px 2px rgba(0,0,0,.5))">`;
const tx=(x,y,s,t,c=CR)=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;color:${c};text-shadow:0 1px 2px rgba(0,0,0,.65)">${t}</div>`;
const haze=`<div class="t" style="left:262px;top:44px;width:372px;height:148px;background:radial-gradient(closest-side,rgba(0,0,0,.55),rgba(0,0,0,.33) 55%,transparent)"></div>`;
const words=tx(436,85,13,'Achievement',Y)+tx(436,99,27,'First fire')+tx(436,130,15,'Craft a torch');
const X=386,V=116;
const rays=[-56,-28,0,28,56].map((d,i)=>{const a=(d-90)*Math.PI/180,l=[7,9,11,9,7][i],q=r=>`${(X+r*Math.cos(a)).toFixed(1)} ${(V+8+r*Math.sin(a)).toFixed(1)}`;return `<path d="M${q(37)}L${q(37+l)}" stroke="${Y}" stroke-width="4.2"/>`}).join('');
const S=[['One brush stroke',sv(hand(X,V,31.5,24,412,7,Y,2,7.5,.68))+item(X,V,45)],['Two strokes',sv(hand(X,V,34,28,152,7,Y,2)+hand(X,V,34,208,332,7,Y,2))+item(X,V,50)],['Yellow dot',sv(disc(X,V,30,1,Y))+item(X,V,66)],['No ring',sv(rays)+item(X,V+8,56)]];
const G=1.32,GX=318,GY=38;
const card=(a,i)=>`<div><div class="cap"><span>${i+1}</span>${a[0]}</div><div style="position:relative;overflow:hidden;border-radius:10px;width:439px;height:208px;background:url(${GAME}) ${-GX*G}px ${-GY*G}px/${896*G}px ${414*G}px"><div style="position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(${G}) translate(${-GX}px,${-GY}px)">${haze}${a[1]}${words}</div></div></div>`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:940,height:300},deviceScaleFactor:2});
await p.setContent(`<!doctype html><meta charset=utf-8><style>@font-face{font-family:PH;src:url(${b('PatrickHand-Regular.ttf','font/ttf')})}*{box-sizing:border-box;margin:0}body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}.t{position:absolute;white-space:nowrap}.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}.cap span{color:${Y};margin-right:8px}</style><div style="display:grid;grid-template-columns:439px 439px;gap:20px 18px">${S.map(card).join('')}</div>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(250);await p.screenshot({path:'simple.png',fullPage:true});await br.close()})();
