const {chromium}=require('playwright'),fs=require('fs');const C='/tmp/claude-0/s/616169558719/scratchpad/promo/sc/live/cache/assets/';
const s=(w,c,b)=>`<g fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round">${b}</g>`;
const L=(...a)=>a.map(d=>`<path d="${d}"/>`).join('');
const I={131:s(26,'#E3CFA0',L('M158 150L152 362','M218 146L222 366','M284 150L280 362','M344 146L350 364','M112 318L396 194')),
132:s(24,'#F2A65A',L('M104 338H408','M256 128V160','M150 172L172 194','M362 172L340 194','M112 270H140','M372 270H400'))+'<path fill="#F2A65A" d="M170 300a86 86 0 0 1 172 0z"/>',
133:'<path fill="#E3CFA0" fill-rule="evenodd" d="M164 150h184a34 34 0 0 1 34 34v162a34 34 0 0 1-34 34H164a34 34 0 0 1-34-34V184a34 34 0 0 1 34-34zM158 228v112a14 14 0 0 0 14 14h168a14 14 0 0 0 14-14V228z"/>'+s(24,'#E3CFA0',L('M200 126V160','M312 126V160'))+'<rect x="272" y="270" width="54" height="54" rx="12" fill="#E3CFA0"/>'};
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:512,height:512}});for(const k in I){await p.setContent(`<body style="margin:0"><svg width="512" height="512" viewBox="0 0 512 512">${I[k]}</svg>`);const f=`day_${k}.png`;await p.screenshot({path:f,omitBackground:true});fs.copyFileSync(f,C+`99900000000${k}_vlatest.bin`)}await b.close()})()
