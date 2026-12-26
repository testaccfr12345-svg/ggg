const {chromium}=require('playwright');
const r=249,n=16,per=2*Math.PI*r/n,th=14,dash=per*8/15-th;
const ring=`<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><circle cx="256" cy="256" r="${r}" fill="none" stroke="#fff" stroke-width="${th}" stroke-linecap="round" stroke-dasharray="${dash} ${per-dash}" stroke-dashoffset="${dash/2}"/></svg>`;
const corner=`<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><path d="M 32 256 A 224 224 0 0 1 256 32" fill="none" stroke="#fff" stroke-width="64" stroke-linecap="round" stroke-dasharray="192 2000" stroke-dashoffset="-80"/></svg>`;
(async()=>{const b=await chromium.launch();const pg=await b.newPage();
for(const [name,svg,w,h] of [['HudDashRing2',ring,512,512],['HudDashCorner2',corner,256,256]]){
 await pg.setViewportSize({width:w,height:h});await pg.setContent(`<html><body style="margin:0;background:transparent">${svg}</body></html>`);
 await pg.screenshot({path:name+'.png',omitBackground:true,clip:{x:0,y:0,width:w,height:h}});}
await b.close()})();
