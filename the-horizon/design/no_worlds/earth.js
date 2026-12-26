// normal earth icons from free sets: lucide (ISC), phosphor, fluent, mynaui (MIT)
const {chromium}=require('playwright'),fs=require('fs'),S='/tmp/claude-0/s/616169558719/scratchpad/',U=p=>'file://'+p,D=__dirname+'/',I=require('./earth_icons.json');
const src=fs.readFileSync(D+'render2.js','utf8').match(/const css=`([\s\S]*?)`;/)[1].replace(/\$\{U\(S\+'([^']+)'\)\}/g,(m,p)=>U(S+p));
(async()=>{const b=await chromium.launch(),q=await b.newPage({viewport:{width:2048,height:2048}}),p=await b.newPage({viewport:{width:2000,height:1125}});let n=0;
for(const[k,[body,w,h]]of Object.entries(I)){n++;
 const s=body.replace(/stroke-width="[\d.]+"/g,`stroke-width="1"`);
 await q.setContent(`<style>body{margin:0;background:transparent}svg{position:absolute;left:0;top:0;width:2048px;height:2048px;color:#fff}</style><svg id=s viewBox="0 0 ${w} ${h}">${s}</svg>`);
 const bb=await q.evaluate(()=>{const s=document.querySelector('#s');let a=[1e9,1e9,-1e9,-1e9];for(const e of s.querySelectorAll('path,circle,g')){const g=e.getBBox({stroke:true});const st=getComputedStyle(e).stroke!=='none'?.5:0;a=[Math.min(a[0],g.x-st),Math.min(a[1],g.y-st),Math.max(a[2],g.x+g.width+st),Math.max(a[3],g.y+g.height+st)]}return a});
 const m=(bb[2]-bb[0])*.034,W=bb[2]-bb[0]+2*m;await q.evaluate(v=>document.querySelector('#s').setAttribute('viewBox',v),`${bb[0]-m} ${bb[1]-m} ${W} ${W}`);
 await q.screenshot({path:S+'nw/raw.png',omitBackground:true});
 require('child_process').execFileSync('python3',['-c',`from PIL import Image
a=Image.open('${S}nw/raw.png').split()[3].resize((512,512),Image.LANCZOS);o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(a);o.save('${D}Earth_${n}.png');print(${n},'${k}',a.getbbox())`],{stdio:'inherit'});
 fs.writeFileSync(S+'nw3.html',`<style>${src}</style><div class=c style="top:398px"><div style="width:224px;height:224px;background:#ede8dc;-webkit-mask:url(data:image/png;base64,${fs.readFileSync(D+`Earth_${n}.png`).toString('base64')}) center/100% 100%"></div><h1>No worlds yet</h1><div class=d>Make your first survival world to start playing.</div><div class=btn>Create new world</div></div>`);
 await p.goto(U(S+'nw3.html'));await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:S+`nw/e_${n}.png`})}await b.close()})();
