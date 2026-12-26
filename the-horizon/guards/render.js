// tall picture of the real wheel script (after test.py). usage: node render.js <work dir> <out.jpg> <background>
const OUT=process.argv[3],WK=process.argv[2];process.argv[3]=process.argv[4];__dirname=__dirname+'/../design/guards';
var src=require('fs').readFileSync(__dirname+'/make.js','utf8');eval(src.slice(0,src.indexOf('// ---- A wheel')).replace(/\bconst\b/g,'var').replace(/\blet\b/g,'var'));
const css=src.slice(src.indexOf('const css=`')+11,src.indexOf('`;',src.indexOf('const css=`'))).replace('${F}',F).replace('${C}',C);
const J=JSON.parse(fs.readFileSync(WK+'/g.json')),IDS=JSON.parse(fs.readFileSync(__dirname+'/icons/ids.json')),IMG=Object.fromEntries(Object.entries(IDS).map(([k,v])=>['rbxassetid://'+v,u(__dirname+'/icons/Guard_'+k+'.png')])),q=(v,i)=>`calc(${v[i]*100}% + ${v[i+1]}px)`,esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;');
const n=o=>{const p=o.p||[0,0,0,0],s=o.s||[1,0,1,0];let c=`position:absolute;left:${q(p,0)};top:${q(p,2)};width:${q(s,0)};height:${q(s,2)};transform:translate(${-o.a[0]*100}%,${-o.a[1]*100}%) rotate(${o.rot}deg);z-index:${o.z};`,i='';
if(o.r)c+=`border-radius:${o.r[0]?'999px':o.r[1]+'px'};`;if(o.st!==null)c+=`box-shadow:inset 0 0 0 1px rgba(237,232,220,${1-o.st});`;
if(o.g=='sel')c+=`background:linear-gradient(0deg,rgba(237,232,220,.35),rgba(237,232,220,0) 75%);opacity:${1-o.b};`;else if(o.bc&&o.c!='TextLabel')c+=`background-color:rgba(${o.bc},${1-o.b});`;
if(o.n=='Wheel'||o.n=='List')c+='';if(o.c=='ScrollingFrame')c+='overflow:hidden;';
if(o.c=='ImageLabel')i=`<img src="${IMG[o.img]}" style="position:absolute;inset:0;width:100%;height:100%;filter:url(#cream);opacity:${1-o.it}">`;
if(o.c.startsWith('Text')&&o.t)i=`<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:${o.xa.includes('Left')?'flex-start':'center'};font-size:${o.ts/1.354}px;line-height:${o.ts}px;color:rgba(${o.tc},${1-o.tt});white-space:nowrap">${esc(o.t)}</div>`;
return `<div style="${c}">${i}${o.k.map(n).join('')}</div>`};
const btn=t=>{const b=JSON.parse(JSON.stringify(J.b.k[0]));b.p=[0,814,0,207];b.k.forEach(k=>{if(k.n=='Label')k.t=t});return n(b)};
const v=(k,t)=>`<h1>${t}</h1><div class="v"><img class="a full" src="${BG}">${fix}${dot}${J[k].k.map(n).join('')}${btn('Close')}</div>`;
const NN=(process.argv[5]||'1,2,3').split(','),T={1:'1 &nbsp;Tap an order: everyone does it',2:'2 &nbsp;Tap the middle: pick who listens',3:'3 &nbsp;Now only Moss listens',4:'4 none',5:'5 many'};
const html=`<style>${css}</style><svg width="0" height="0" style="position:absolute"><filter id="cream" color-interpolation-filters="sRGB"><feColorMatrix values="0 0 0 0 .929 0 0 0 0 .91 0 0 0 0 .863 0 0 0 1 0"/></filter></svg>${NN.map(k=>v(k,T[k])).join('')}`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:936,height:600},deviceScaleFactor:1.6});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:OUT,type:'jpeg',quality:93,fullPage:true});await b.close()})();
