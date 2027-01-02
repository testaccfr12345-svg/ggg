// phosphor key-fill (MIT) -> big mask
const {chromium}=require('playwright'),S='/tmp/claude-0/s/616169558719/scratchpad/key/',K=require('./keys_src.json');
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:2048,height:2048}});const[s,w,h]=K['ph:key-fill'];await p.setContent(`<style>body{margin:0;background:#000}svg{width:2048px;height:2048px;display:block;color:#fff}</style><svg viewBox="0 0 ${w} ${h}">${s}</svg>`);await p.screenshot({path:S+'phkey.png'});await b.close()})();
