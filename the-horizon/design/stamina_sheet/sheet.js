const { chromium } = require('playwright');
const P=[[0.0,3.07],[7.3,4.01],[14.7,3.72],[22.0,2.73],[29.3,2.63],[36.7,2.35],[44.0,2.65],[51.3,3.12],[58.7,2.70],[66.0,2.94],[73.3,4.00],[80.7,3.32],[88.0,3.33],[95.3,2.03],[102.7,2.35],[110.0,2.74],[117.3,2.46],[124.7,3.73],[132.0,4.00],[139.3,3.03],[146.7,2.82],[154.0,3.05],[161.3,3.14],[168.7,2.27],[176.0,2.14]];
const LK=1024/156;
const line='M'+P.map(q=>((3+q[0]*150/176)*LK).toFixed(2)+','+(32+(q[1]-3.02)*LK).toFixed(2)).join(' L');
function wob(r,seed){let s=seed;const rn=()=>{s=(s*16807)%2147483647;return s/2147483647};const N=14,pts=[];
 for(let k=0;k<N;k++){const a=k/N*Math.PI*2,rr=r*(1+(rn()-.5)*.13);pts.push([Math.cos(a)*rr,Math.sin(a)*rr])}
 let d=`M${((pts[0][0]+pts[1][0])/2).toFixed(2)} ${((pts[0][1]+pts[1][1])/2).toFixed(2)}`;for(let k=1;k<=N;k++){const a=pts[k%N],b=pts[(k+1)%N];d+=` Q${a[0].toFixed(2)} ${a[1].toFixed(2)} ${((a[0]+b[0])/2).toFixed(2)} ${((a[1]+b[1])/2).toFixed(2)}`}return d}
const BK=128/14.6,r=4.3*BK;
let cells='';
for(let v=0;v<4;v++){const cx=64+v*128,cy=64+64;
 cells+=`<g transform="translate(${cx} ${cy}) rotate(${v*90+20})"><path d="${wob(r,v*97+13)}" fill="none" stroke="#fff" stroke-width="${1.7*BK}" stroke-linecap="round"/></g>
 <path d="M${cx-r*.55} ${cy-r*.1} q${r*.1} ${-r*.45} ${r*.5} ${-r*.55}" stroke="#fff" stroke-width="${1.2*BK}" fill="none" stroke-linecap="round"/>`}
cells+=`<g transform="translate(${64+4*128} 128) rotate(20)"><path d="${wob(r,13)}" fill="none" stroke="#fff" stroke-width="${1.2*BK}" stroke-linecap="round"/></g>`;
(async()=>{const b=await chromium.launch();const pg=await b.newPage({viewport:{width:1024,height:192},deviceScaleFactor:4});
await pg.setContent(`<html><body style="margin:0;background:transparent"><svg width="1024" height="192" viewBox="0 0 1024 192"><path d="${line}" fill="none" stroke="#fff" stroke-width="${3.2*LK}" stroke-linecap="round" stroke-linejoin="round"/>${cells}</svg></body></html>`);
await pg.screenshot({path:'raw4x.png',omitBackground:true});await b.close();})();
