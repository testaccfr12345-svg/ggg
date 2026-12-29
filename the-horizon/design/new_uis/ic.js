const {chromium}=require('playwright'),fs=require('fs');const C='/tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/cache/assets/';
const p=(...a)=>a.map(d=>`<path d="${d}"/>`).join(''),c=(x,y,r)=>`<circle cx="${x}" cy="${y}" r="${r}"/>`;
const I={101:c(12,12,10)+p('M12 6v6l4 2'),
102:p('M6.5 12c.94-3.46 4.94-6 8.5-6 3.56 0 6.06 2.54 7 6-.94 3.47-3.44 6-7 6s-7.56-2.53-8.5-6Z','M18 12v.5','M16 17.93a9.77 9.77 0 0 1 0-11.86','M7 10.67C7 8 5.58 5.97 2.73 5.5c-1 1.5-1 5 .23 6.5-1.24 1.5-1.24 5-.23 6.5C5.58 18.03 7 16 7 13.33'),
103:p('M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z'),
104:p('m12.5 17-.5-1-.5 1h1z','M15 22a1 1 0 0 0 1-1v-1a2 2 0 0 0 1.56-3.25 8 8 0 1 0-11.12 0A2 2 0 0 0 8 20v1a1 1 0 0 0 1 1z')+c(15,12,1)+c(9,12,1),
105:p('M10 14.66v1.626a2 2 0 0 1-.976 1.696A5 5 0 0 0 7 21.978','M14 14.66v1.626a2 2 0 0 0 .976 1.696A5 5 0 0 1 17 21.978','M18 9h1.5a1 1 0 0 0 0-5H18','M4 22h16','M6 9a6 6 0 0 0 12 0V3a1 1 0 0 0-1-1H7a1 1 0 0 0-1 1z','M6 9H4.5a1 1 0 0 1 0-5H6'),
106:'<rect x="3" y="11" width="18" height="11" rx="2"/>'+p('M7 11V7a5 5 0 0 1 10 0v4'),
107:p('M12 5v3.5','m4.93 10.93 1.41 1.41','M2 18h2','M20 18h2','m19.07 10.93-1.41 1.41','M22 22H2','M16.5 18a4.5 4.5 0 0 0-9 0'),
108:p('m14 12-8.381 8.38a1 1 0 0 1-3.001-3L11 9','M15 15.5a.5.5 0 0 0 .5.5A6.5 6.5 0 0 0 22 9.5a.5.5 0 0 0-.5-.5h-1.672a2 2 0 0 1-1.414-.586l-5.062-5.062a1.205 1.205 0 0 0-1.704 0L9.352 5.648a1.205 1.205 0 0 0 0 1.704l5.062 5.062A2 2 0 0 1 15 13.828z'),
109:p('M12 5v14','M5 12h14'),
111:p('M17 10c.7-.7 1.69 0 2.5 0a2.5 2.5 0 1 0 0-5 .5.5 0 0 1-.5-.5 2.5 2.5 0 1 0-5 0c0 .81.7 1.8 0 2.5l-7 7c-.7.7-1.69 0-2.5 0a2.5 2.5 0 0 0 0 5c.28 0 .5.22.5.5a2.5 2.5 0 1 0 5 0c0-.81-.7-1.8 0-2.5Z'),
112:'<rect x="3" y="4" width="18" height="18" rx="2"/>'+p('M16 2v4','M8 2v4','M3 10h18','m9 16 2 2 4-4'),
113:c(12,12,4)+p('M12 2v2','M12 20v2','m4.93 4.93 1.41 1.41','m17.66 17.66 1.41 1.41','M2 12h2','M20 12h2','m6.34 17.66-1.41 1.41','m19.07 4.93-1.41 1.41'),
110:p('M12 2.6l2.9 5.9 6.5.95-4.7 4.58 1.1 6.47L12 17.45 6.2 20.5l1.1-6.47L2.6 9.45l6.5-.95z')};
(async()=>{const b=await chromium.launch(),g=await b.newPage({viewport:{width:512,height:512}});
for(const k in I){await g.setContent(`<style>*{margin:0}</style><svg width="512" height="512" viewBox="-.5 -.5 25 25" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${I[k]}</svg>`);await g.screenshot({path:C+`99900000000${k}_vlatest.bin`,type:'png',omitBackground:true})}
// tall DNA strand, 3 turns-parts, one per task
const W=220,H=900,a=78,n=3,f=(s,t0=0,t1=1)=>{let d='';for(let i=0;i<=160;i++){const t=t0+(t1-t0)*i/160;d+=(i?'L':'M')+(W/2+s*a*Math.cos(n*Math.PI*t)).toFixed(1)+' '+(20+(H-40)*t).toFixed(1)}return d};
let m='';for(let k=0;k<n;k++)m+=`<path d="${f(1,(k+.5-.16)/n,(k+.5+.16)/n)}" stroke="#000" stroke-width="42" fill="none"/>`;
let r='';for(const k of [0,1,2])for(const u of [.1,.24,.76,.9]){const t=(k+u)/n,x=Math.abs(a*Math.cos(n*Math.PI*t)),y=20+(H-40)*t;r+=`<path stroke-width="13" d="M${W/2-x} ${y}H${W/2+x}"/>`}
await g.setViewportSize({width:W,height:H});await g.setContent(`<style>*{margin:0}</style><svg width="${W}" height="${H}"><defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}"><rect width="${W}" height="${H}" fill="#fff"/>${m}</mask></defs><g fill="none" stroke="#fff" stroke-width="19" stroke-linecap="round"><path d="${f(-1)}" mask="url(#m)"/><path d="${f(1)}"/>${r}</g></svg>`);await g.screenshot({path:C+`99900000000120_vlatest.bin`,type:'png',omitBackground:true});await g.screenshot({path:'dna.png'});await b.close()})()
