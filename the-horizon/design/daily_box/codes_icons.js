const {chromium}=require('playwright');const fs=require('fs');const G=require('../lbi/icons2.json').donated[2][1];
const b64=f=>fs.readFileSync(f).toString('base64');
const K={A:'<circle cx="7.6" cy="16.4" r="4.6"/><path d="M10.9 13.1 20.6 3.4M15.6 8.4l3 3M18.7 5.3l2.4 2.4"/>',
B:'<g transform="rotate(-45 12 12)"><path d="M6.3 9.9A2.75 2.75 0 1 0 1.9 12a2.75 2.75 0 1 0 4.4 2.1h15.4a1.4 1.4 0 0 0 1.4-1.4v-1.4a1.4 1.4 0 0 0-1.4-1.4z"/><path d="M15.2 14.3v3.4M19.4 14.3v3.4"/></g>',
C:'<path d="M3 8.2A1.7 1.7 0 0 1 4.7 6.5h14.6A1.7 1.7 0 0 1 21 8.2v1.5a2.3 2.3 0 0 0 0 4.6v1.5a1.7 1.7 0 0 1-1.7 1.7H4.7A1.7 1.7 0 0 1 3 15.8v-1.5a2.3 2.3 0 0 0 0-4.6z"/><path d="M14.4 9.4v.9M14.4 13.7v.9"/>'};
const ic=(p,z)=>`<svg width="${z}" height="${z}" viewBox="0 0 24 24" fill="none" stroke="#ede8dc" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${p}</svg>`;
const bar=k=>`<div class=b style="left:270px;width:168px"><i style="left:20px">${ic(K[k],37)}</i><s style="left:68px">Codes</s></div>
<div class=b style="left:448px;width:281px"><i style="left:20px">${ic(G,38)}</i><s style="left:68px">Daily tasks</s><s style="right:20px;font-size:28px;color:#e9b949">1 / 3</s><u>1</u></div>
<div class=t style="left:757px;top:998px;font-size:30px">2 free spins</div><div class=t style="left:757px;top:1028px;font-size:20px;opacity:.7">join Quartz Interactive</div><div class=t style="left:946px;top:1010px;font-size:24px;color:#e9b949">Join</div>`;
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1860},deviceScaleFactor:1});
await p.setContent(`<style>@font-face{font-family:P;src:url(data:font/ttf;base64,${b64('../lbi/PatrickHand.ttf')})}*{margin:0;box-sizing:border-box}body{background:#1b2420;font-family:P;color:#ede8dc}
.b{position:absolute;top:988px;height:73px;border-radius:17px;background:rgba(16,21,19,.75);border:1.5px solid rgba(237,232,220,.16)}.b i{position:absolute;top:0;bottom:0;display:flex;align-items:center;margin-top:-1px}.b s{position:absolute;top:0;bottom:0;display:flex;align-items:center;text-decoration:none;font-size:33px;white-space:nowrap}
.b u{position:absolute;right:-10px;top:-14px;width:36px;height:36px;border-radius:50%;background:#e9b949;color:#1b1a14;display:flex;align-items:center;justify-content:center;text-decoration:none;font-size:28px;line-height:1}.t{position:absolute;white-space:nowrap;text-shadow:0 1px 2px #000}
.z{position:absolute;left:140px;width:1640px;height:230px;overflow:hidden;border-radius:20px}.z>div{position:absolute;left:0;top:0;width:1920px;height:1080px;transform-origin:0 0;transform:scale(2) translate(-250px,-968px);}.n{position:absolute;left:40px;width:80px;font-size:90px;color:#e9b949;height:230px;display:flex;align-items:center}</style>
<div style="position:absolute;left:0;top:0;width:1920px;height:1080px;background:url(data:image/png;base64,${b64('bar_bg.png')})">${bar('A')}</div>
${['A','B','C'].map((k,i)=>`<div class=n style="top:${1105+i*250}px">${k}</div><div class=z style="top:${1105+i*250}px"><div style="background:url(data:image/png;base64,${b64('bar_bg.png')})">${bar(k)}</div></div>`).join('')}`);
await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:'daily8.png'});await b.close()})()
