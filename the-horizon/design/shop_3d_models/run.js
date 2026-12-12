const {chromium}=require('playwright');const fs=require('fs');const http=require('http');const path=require('path');
const srv=http.createServer((q,s)=>{const f=path.join(__dirname,q.url.split('?')[0]);if(!fs.existsSync(f)){s.writeHead(404);return s.end()}s.writeHead(200,{'Content-Type':f.endsWith('.js')?'text/javascript':'text/html'});s.end(fs.readFileSync(f))}).listen(8765);
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist']});const p=await b.newPage();p.on('console',m=>console.log(m.text()));p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto('http://localhost:8765/scene.html');await p.waitForFunction('window.ready',null,{timeout:20000});
for(const n of ['creative','beacon','worlds','dna','book','spin','luck','kit']){const u=await p.evaluate(n=>window.render(n),n);fs.writeFileSync(n+'.png',Buffer.from(u.split(',')[1],'base64'));}
await b.close();srv.close();})();
