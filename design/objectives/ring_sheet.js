const fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);
const C=204,K=C/85,R=37;
function arc(cx,cy,a0,a1,w,k,full){const N=900,O=[],I=[];for(let i=0;i<=N;i++){const f=i/N,a=(a0+(a1-a0)*f-90)*Math.PI/180,e=Math.min(f,1-f)*(a1-a0)*Math.PI/180*R,tp=full?1:e<w/2?Math.sqrt(Math.max(0,1-Math.pow(1-e/(w/2),2))):1,r=R+Math.sin(a*2+k)*.75+Math.sin(a*3+k*2)*.4,h=w/2*tp*(1+.13*Math.sin(a*2+k*1.7)+.05*Math.sin(a*5+k));
 O.push([cx+(r+h)*K*Math.cos(a),cy+(r+h)*K*Math.sin(a)]);I.push([cx+(r-h)*K*Math.cos(a),cy+(r-h)*K*Math.sin(a)])}
 const P=q=>q.map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L');
 return full?`<path fill-rule="evenodd" d="M${P(O)}ZM${P(I)}Z"/>`:`<path d="M${P(O.concat(I.reverse()))}Z"/>`}
let s='';for(let v=0;v<2;v++)for(let n=1;n<=10;n++){const i=v*10+n-1,x=(i%5+.5)*C,y=(Math.floor(i/5)+.5)*C;s+=arc(x,y,n==1?0:6,n==1?360:360/n-6,v?5.2:8,2,n==1)}
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:1024,height:1024}});
await p.setContent(`<body style="margin:0;background:transparent"><svg width="1024" height="1024" fill="#fff">${s}</svg>`);await p.screenshot({path:'raw.png',omitBackground:true});await br.close()})();
