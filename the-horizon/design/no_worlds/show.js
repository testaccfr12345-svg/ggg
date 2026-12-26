const {chromium}=require('playwright'),fs=require('fs'),S='/tmp/claude-0/s/616169558719/scratchpad/',U=p=>'file://'+p,D=__dirname+'/';
const src=fs.readFileSync(D+'render2.js','utf8').match(/const css=`([\s\S]*?)`;/)[1].replace(/\$\{U\(S\+'([^']+)'\)\}/g,(m,p)=>U(S+p));
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:2000,height:1125}});for(const n of (process.argv[2]||'123')){
 fs.writeFileSync(S+'nw3.html',`<style>${src}</style><div class=c style="top:398px"><div style="width:224px;height:224px;background:#ede8dc;-webkit-mask:url(data:image/png;base64,${fs.readFileSync(D+`Earth_${n}.png`).toString('base64')}) center/100% 100%"></div><h1>No worlds yet</h1><div class=d>Make your first survival world to start playing.</div><div class=btn>Create new world</div></div>`);
 await p.goto(U(S+'nw3.html'));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:S+`nw/e_${n}.png`})}await b.close()})();
