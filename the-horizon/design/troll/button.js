const fs=require('fs');const S='/tmp/claude-0/s/616169558719/scratchpad/';const {get,P}=require(S+'ic2/cand.js');const {chromium}=require('playwright');
P.fe=JSON.parse(fs.readFileSync(S+'ic2/node_modules/@iconify-json/fluent-emoji-high-contrast/icons.json'));
const v=(i,b='0 0 24 24')=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${b}" color="#fff" fill="#fff">${i}</svg>`;
const inner=(p,n)=>get(p,n).replace(/^<svg[^>]*>|<\/svg>$/g,'');
const cut=(id,shape,holes)=>v(`<defs><mask id="${id}"><g fill="#fff" stroke="#fff" stroke-width="0">${shape}</g><g fill="#000" stroke="#000" stroke-width="0">${holes}</g></mask></defs><rect width="24" height="24" fill="#fff" mask="url(#${id})"/>`);
const L='fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"';
const I={'1':get('gi','jester-hat'),
'2':get('gi','clown'),
'3':get('fe','clown-face'),
'4':get('ph','smiley-wink-fill'),
'5':get('ph','smiley-sticker-fill'),
'6':get('gi','imp-laugh'),
'7':get('gi','imp'),
'8':get('fe','smiling-face-with-horns')};
(async()=>{const b=await chromium.launch();const pg=await b.newPage({viewport:{width:1024,height:1024}});
for(const [n,s] of Object.entries(I)){await pg.setContent(`<style>body{margin:0;background:transparent}svg{width:1024px;height:1024px;display:block}</style>${s}`);await pg.screenshot({path:S+'cre/tb_'+n.replace(/ /g,'')+'.png',omitBackground:true})}
await b.close();fs.writeFileSync(S+'cre/tb.json',JSON.stringify(Object.keys(I)))})();
