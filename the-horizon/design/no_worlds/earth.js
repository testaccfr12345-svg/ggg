// line world: hand placed coast points (lon, lat) -> seen from space -> smooth SVG lines, clipped by the ring
const NA=[[-121,37.5],[-118.5,29],[-112,20.5],[-104,12.5],[-96.5,7.5],[-90,6.5],[-86.5,11.5],[-88.5,18.5],[-94,23],[-93,28.5],[-88,30.5],[-83.5,28.5],[-80,25],[-77.5,29],[-75,35.5],[-68,41.5],[-59.5,46],[-54.5,52],[-59,59],[-65,65]];
const SA=[[-75.5,8.5],[-68.5,12.5],[-59,9],[-50,3],[-41,-2.5],[-34.5,-8],[-38,-17],[-44.5,-25.5],[-52.5,-34],[-60.5,-41.5],[-65.5,-49],[-70,-55],[-75.5,-49],[-75,-38],[-73.5,-26.5],[-75.5,-16],[-81,-6.5],[-81,2]];
const AF=[[22,33],[11,36.5],[-2,36],[-10,30.5],[-16.5,22.5],[-17.5,14],[-12.5,7],[-4.5,4.5],[3.5,5],[9.5,1],[11.5,-7],[12.5,-17],[14,-26]];
const GR=[[-56,71],[-53,65.5],[-45,59.5],[-39,64.5],[-28,69]];
const rad=Math.PI/180;
function draw({lon,lat,roll,R=26,parts=[NA,SA,AF,GR],coast=1.55,ring=1.85,off=0,max=88}){
 const P=([a,b])=>{const l=(a-lon)*rad,f=b*rad,p=lat*rad;let x=Math.cos(f)*Math.sin(l),y=Math.sin(f)*Math.cos(p)-Math.cos(f)*Math.cos(l)*Math.sin(p),z=Math.sin(f)*Math.sin(p)+Math.cos(f)*Math.cos(l)*Math.cos(p);
  const c0=Math.acos(Math.max(-1,Math.min(1,z))),r0=Math.hypot(x,y)||1e-6,k=Math.sin(c0/2)/Math.sin(max*rad/2)/r0;x*=k;y*=k;const t=roll*rad;return[32+R*(x*Math.cos(t)-y*Math.sin(t)),32-R*(x*Math.sin(t)+y*Math.cos(t))]};
 const path=(pts,closed)=>{const q=pts.map(P);if(!closed)for(const e of[0,1]){const a=e?q[q.length-1]:q[0],x=a[0]-32,y=a[1]-32,h=Math.hypot(x,y),k=R*1.12/h,o=[32+x*k,32+y*k];e?q.push(o):q.unshift(o)}const n=q.length,g=i=>closed?q[(i+n)%n]:q[Math.max(0,Math.min(n-1,i))],T=.9;let d=`M${q[0].map(v=>v.toFixed(2))}`;
  for(let i=0;i<(closed?n:n-1);i++){const a=g(i-1),b=g(i),c=g(i+1),e=g(i+2),D=(u,v)=>Math.sqrt(Math.hypot(u[0]-v[0],u[1]-v[1]))||1e-3,d1=D(a,b),d2=D(b,c),d3=D(c,e),c1=[0,1].map(j=>a===b?b[j]:b[j]+T*((d1*d1*c[j]-d2*d2*a[j]+(2*d1*d1+3*d1*d2+d2*d2)*b[j])/(3*d1*(d1+d2))-b[j])),c2=[0,1].map(j=>e===c?c[j]:c[j]+T*((d3*d3*b[j]-d2*d2*e[j]+(2*d3*d3+3*d3*d2+d2*d2)*c[j])/(3*d3*(d3+d2))-c[j]));d+=`C${[c1,c2,c].map(v=>v.map(k=>k.toFixed(2)).join(' ')).join(' ')}`}
  return `<path d="${d}${closed?'Z':''}"/>`};
 return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${32-R-ring/2-off} ${32-R-ring/2-off} ${2*R+ring+2*off} ${2*R+ring+2*off}" fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"><clipPath id="c"><circle cx="32" cy="32" r="${R}"/></clipPath><g clip-path="url(#c)" stroke-width="${coast}">${parts.map(p=>path(p,p===SA)).join('')}</g><circle cx="32" cy="32" r="${R}" stroke-width="${ring}"/></svg>`}
module.exports={draw,NA,SA,AF,GR};
if(require.main===module){(async()=>{const{chromium}=require('playwright'),b=await chromium.launch(),p=await b.newPage({viewport:{width:1500,height:800}});
 const V=[[-50,8,-10],[-48,5,-4],[-46,6,-8],[-47,4,0],[-50,6,-6,1],[-46,8,-12]].map(v=>[...v.slice(0,3),[NA,SA,AF]]);
 await p.setContent(`<style>body{margin:0;background:#181e1b;display:flex;flex-wrap:wrap;color:#e8b84a;font:14px sans-serif}div{width:500px;height:400px;text-align:center}svg{width:350px;height:350px;stroke:#ede8dc}</style>`+V.map(([lon,lat,roll,parts],i)=>`<div>${i+1}: ${lon},${lat},${roll}<br>${draw({lon,lat,roll,parts}).replace(/id="c"/,`id="c${i}"`).replace('#c)',`#c${i})`).replace('stroke="#fff"','stroke="#ede8dc"')}</div>`).join(''));
 await p.screenshot({path:'/tmp/claude-0/s/616169558719/scratchpad/globe/hand.png'});await b.close()})()}
