// line world: hand placed coast points (lon, lat) -> seen from space -> smooth SVG lines, clipped by the ring
const NA=[[-129,53.5],[-125,47.5],[-123.5,40.5],[-119.5,33.5],[-114.5,28],[-107.5,21],[-100,14.5],[-93,10],[-86.5,7.3],[-84.8,11],[-86.2,16.5],[-89,20.8],[-95,20.8],[-98,25],[-95,29.3],[-89.5,30.5],[-85.3,29.3],[-82.3,25.5],[-80,28],[-79.8,32.5],[-75,37],[-71,41],[-65.5,43.8],[-61,47],[-60,50.5],[-57,53.5],[-62,58.5],[-70,61],[-77.5,60],[-79,55.3],[-85,53],[-92.5,57],[-93,63]];
const SA=[[-75.5,7.5],[-70,11.8],[-61,9.5],[-52.5,5],[-48.5,0],[-41.5,-3],[-35,-7],[-38.5,-15.5],[-42.5,-22.5],[-49,-28],[-55.5,-35],[-62,-40.5],[-66,-47],[-69,-54],[-74.5,-50],[-74,-41],[-71.5,-31],[-71,-20],[-76.5,-13],[-81,-5.5],[-79.5,1]];
const AF=[[-1,36],[-7,33.5],[-13,27.5],[-17,20],[-17.5,13.5],[-12.5,7.5],[-6.5,4.5],[2,6]];
const GR=[[-56,71],[-53,65.5],[-45,59.5],[-39,64.5],[-28,69]];
const rad=Math.PI/180;
function draw({lon,lat,roll,R=26,parts=[NA,SA,AF,GR],coast=1.55,ring=1.85,off=0}){
 const P=([a,b])=>{const l=(a-lon)*rad,f=b*rad,p=lat*rad;let x=Math.cos(f)*Math.sin(l),y=Math.sin(f)*Math.cos(p)-Math.cos(f)*Math.cos(l)*Math.sin(p),z=Math.sin(f)*Math.sin(p)+Math.cos(f)*Math.cos(l)*Math.cos(p);
  if(z<0){const r=Math.hypot(x,y),k=(2-r)/r;x*=k;y*=k}const t=roll*rad;return[32+R*(x*Math.cos(t)-y*Math.sin(t)),32-R*(x*Math.sin(t)+y*Math.cos(t))]};
 const path=(pts,closed)=>{const q=pts.map(P);if(!closed)for(const e of[0,1]){const a=e?q[q.length-1]:q[0],x=a[0]-32,y=a[1]-32,h=Math.hypot(x,y),k=R*1.12/h,o=[32+x*k,32+y*k];e?q.push(o):q.unshift(o)}const n=q.length,g=i=>closed?q[(i+n)%n]:q[Math.max(0,Math.min(n-1,i))],T=.9;let d=`M${q[0].map(v=>v.toFixed(2))}`;
  for(let i=0;i<(closed?n:n-1);i++){const a=g(i-1),b=g(i),c=g(i+1),e=g(i+2),D=(u,v)=>Math.sqrt(Math.hypot(u[0]-v[0],u[1]-v[1]))||1e-3,d1=D(a,b),d2=D(b,c),d3=D(c,e),c1=[0,1].map(j=>a===b?b[j]:b[j]+T*((d1*d1*c[j]-d2*d2*a[j]+(2*d1*d1+3*d1*d2+d2*d2)*b[j])/(3*d1*(d1+d2))-b[j])),c2=[0,1].map(j=>e===c?c[j]:c[j]+T*((d3*d3*b[j]-d2*d2*e[j]+(2*d3*d3+3*d3*d2+d2*d2)*c[j])/(3*d3*(d3+d2))-c[j]));d+=`C${[c1,c2,c].map(v=>v.map(k=>k.toFixed(2)).join(' ')).join(' ')}`}
  return `<path d="${d}${closed?'Z':''}"/>`};
 return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${32-R-ring/2-off} ${32-R-ring/2-off} ${2*R+ring+2*off} ${2*R+ring+2*off}" fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"><clipPath id="c"><circle cx="32" cy="32" r="${R}"/></clipPath><g clip-path="url(#c)" stroke-width="${coast}">${parts.map(p=>path(p,p===SA)).join('')}</g><circle cx="32" cy="32" r="${R}" stroke-width="${ring}"/></svg>`}
module.exports={draw,NA,SA,AF,GR};
if(require.main===module){(async()=>{const{chromium}=require('playwright'),b=await chromium.launch(),p=await b.newPage({viewport:{width:1500,height:800}});
 const V=[[-66,12,-14,[NA,SA,AF]],[-64,10,-6,[NA,SA,AF]],[-60,12,-10,[NA,SA,AF]],[-62,6,2,[NA,SA,AF]],[-70,10,-10,[NA,SA,AF]],[-58,14,-16,[NA,SA,AF]]];
 await p.setContent(`<style>body{margin:0;background:#181e1b;display:flex;flex-wrap:wrap;color:#e8b84a;font:14px sans-serif}div{width:500px;height:400px;text-align:center}svg{width:350px;height:350px;stroke:#ede8dc}</style>`+V.map(([lon,lat,roll,parts],i)=>`<div>${i+1}: ${lon},${lat},${roll}<br>${draw({lon,lat,roll,parts}).replace(/id="c"/,`id="c${i}"`).replace('#c)',`#c${i})`).replace('stroke="#fff"','stroke="#ede8dc"')}</div>`).join(''));
 await p.screenshot({path:'/tmp/claude-0/s/616169558719/scratchpad/globe/hand.png'});await b.close()})()}
