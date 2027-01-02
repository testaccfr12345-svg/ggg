const {chromium}=require('playwright'),fs=require('fs');const T=process.argv[2];
// strand: x = 12 +- a*cos(turns*pi*t), front strand whole, back strand cut open where it passes behind
const strand=(a,n,s,y0,y1,t0=0,t1=1)=>{let d='';for(let i=0;i<=120;i++){const t=t0+(t1-t0)*i/120;d+=(i?'L':'M')+(12+s*a*Math.cos(n*Math.PI*t)).toFixed(3)+' '+(y0+(y1-y0)*t).toFixed(3)}return d};
const dna=(a,n,y0,y1,rungs,w,r,gap,rot)=>{const f=strand(a,n,1,y0,y1),b=strand(a,n,-1,y0,y1),x=t=>Math.abs(a*Math.cos(n*Math.PI*t));
return `<defs><mask id="m" maskUnits="userSpaceOnUse" x="-10" y="-10" width="44" height="44"><rect x="-10" y="-10" width="44" height="44" fill="#fff"/>${[...Array(n)].map((_,k)=>`<path d="${strand(a,n,1,y0,y1,(k+.5-.34)/n,(k+.5+.34)/n)}" stroke="#000" stroke-width="${w+gap*2}" fill="none"/>`).join('')}</mask></defs>
<g transform="rotate(${rot} 12 12)" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"><path d="${b}" mask="url(#m)"/><path d="${f}"/>${rungs.map(t=>`<path stroke-width="${r}" stroke-linecap="butt" d="M${12-x(t)} ${y0+(y1-y0)*t}H${12+x(t)}"/>`).join('')}</g>`};
const I={
 dna_A:dna(6.3,1,0,24,[.12,.30,.70,.88],2.15,1.6,1,38),
 dna_B:dna(6.9,1,1.5,22.5,[.10,.29,.71,.90],2.15,1.65,1.05,0),
 dna_C:dna(6,2,0,24,[.07,.43,.57,.93],2.05,1.6,.95,0),
 person:`<g fill="none" stroke="#fff" stroke-width="2.35" stroke-linecap="round"><circle cx="12" cy="6.1" r="4.15"/><path d="M3.3 22.3a8.7 8.3 0 0 1 17.4 0"/></g>`};
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:2048,height:2048}});
for(const k in I){await p.setContent(`<style>*{margin:0}</style><svg width="2048" height="2048" viewBox="-4 -4 32 32">${I[k]}</svg>`);await p.screenshot({path:`${T}/raw_${k}.png`,omitBackground:true})}await br.close()})();
