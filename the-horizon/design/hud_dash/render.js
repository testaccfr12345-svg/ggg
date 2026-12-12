const {chromium}=require('playwright');
const ring=()=>{const n=40,r=250-8,c=2*Math.PI*r,p=c/n;return `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><circle cx="256" cy="256" r="${r}" fill="none" stroke="#fff" stroke-width="12" stroke-linecap="round" stroke-dasharray="${p*0.42} ${p*0.58}" stroke-dashoffset="${p*0.21}"/></svg>`};
const tile=`<svg xmlns="http://www.w3.org/2000/svg" width="128" height="32"><line x1="${32+16}" y1="16" x2="${96-16}" y2="16" stroke="#fff" stroke-width="32" stroke-linecap="round"/></svg>`;
const corner=`<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><path d="M 32 256 A 224 224 0 0 1 256 32" fill="none" stroke="#fff" stroke-width="64" stroke-linecap="round" stroke-dasharray="64 2000" stroke-dashoffset="-144"/></svg>`;
(async()=>{const b=await chromium.launch();const pg=await b.newPage();
for(const [name,svg,w,h] of [['HudDashRing',ring(),512,512],['HudDashTile',tile,128,32],['HudDashCorner',corner,256,256]]){
 await pg.setViewportSize({width:w,height:h});await pg.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
 await pg.screenshot({path:name+'.png',omitBackground:true,clip:{x:0,y:0,width:w,height:h}});}
await b.close()})();
