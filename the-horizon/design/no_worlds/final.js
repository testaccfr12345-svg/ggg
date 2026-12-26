const {chromium}=require('playwright'),fs=require('fs'),E=require('./earth.js');const S='/tmp/claude-0/s/616169558719/scratchpad/',U=p=>'file://'+p,D=__dirname+'/';
const src=fs.readFileSync(D+'render2.js','utf8').match(/const css=`([\s\S]*?)`;/)[1].replace(/\$\{U\(S\+'([^']+)'\)\}/g,(m,p)=>U(S+p));
(async()=>{const b=await chromium.launch();let p=await b.newPage({viewport:{width:2048,height:2048}});
await p.setContent(`<style>body{margin:0;background:transparent}svg{width:2048px;height:2048px;display:block}</style>${E.draw({lon:-64,lat:10,roll:-6,parts:[E.NA,E.SA,E.AF],off:2.13})}`);await p.screenshot({path:S+'nw/raw.png',omitBackground:true});
require('child_process').execFileSync('python3',['-c',`from PIL import Image
a=Image.open('${S}nw/raw.png').split()[3].resize((512,512),Image.LANCZOS);o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(a);o.save('${D}WorldIcon.png');print(a.getbbox())`],{stdio:'inherit'});
const ic=w=>`<div style="width:${w}px;height:${w}px;background:#ede8dc;-webkit-mask:url(data:image/png;base64,${fs.readFileSync(D+'WorldIcon.png').toString('base64')}) center/100% 100%"></div>`;
const go=async(w,h,html,o)=>{await p.setViewportSize({width:w,height:h});fs.writeFileSync(S+'nw3.html',html);await p.goto(U(S+'nw3.html'));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(200);await p.screenshot({path:S+'nw/'+o})};
await go(2000,1125,`<style>${src}</style><div class=c><div style="padding:8px">${ic(168)}</div><h1>No worlds yet</h1><div class=d>Make your first survival world to start playing.</div><div class=btn>Create new world</div></div>`,'fin.png');
await go(1400,760,`<style>body{margin:0;background:#181e1b;display:flex;align-items:center;justify-content:center;height:760px}</style>${ic(660)}`,'big.png');await b.close()})();
