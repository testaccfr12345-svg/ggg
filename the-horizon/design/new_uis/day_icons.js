const {chromium}=require('playwright');
const G='#A9C98B',C='#EDE8DC';
const big='M206 128L352 388H60Z',cap='M206 128L262 228L234 252L206 224L176 254L148 231Z';
const small='M352 214L452 388H270Z';
const svg=`<svg width="512" height="512" viewBox="0 0 512 512" style="display:block" stroke-linejoin="round"><defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><rect width="512" height="512" fill="#fff"/><path d="${big}" fill="#000" stroke="#000" stroke-width="72"/></mask><clipPath id="c"><path d="M206 60L300 226L236 262L206 230L174 264L112 226Z"/></clipPath></defs>
<g mask="url(#m)"><path d="${small}" fill="${G}" stroke="${G}" stroke-width="30"/></g><path d="${big}" fill="${G}" stroke="${G}" stroke-width="30"/><g clip-path="url(#c)"><path d="${big}" fill="${C}" stroke="${C}" stroke-width="30"/></g></svg>`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:512,height:512}});await p.setContent('<body style="margin:0">'+svg);await p.screenshot({path:'e181.png',omitBackground:true});await b.close()})()
