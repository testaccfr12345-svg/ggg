const fs=require('fs'),{chromium}=require('playwright');const D=__dirname+'/../';const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const F=b(D+'objectives/PatrickHand-Regular.ttf','font/ttf'),LEAF=b(D+'clock_icons/Normal.png','image/png'),SUN=b(D+'clock_icons/Sun.png','image/png'),MOON=b(D+'clock_icons/Moon.png','image/png');
const C='#EDE8DC',Y='#E9B949',B='#8EC9EA',G='#A9B6BA';
const cloud=dy=>`<g transform="translate(0,${dy})"><circle cx="178" cy="248" r="58"/><circle cx="246" cy="206" r="78"/><circle cx="330" cy="242" r="64"/><rect x="178" y="206" width="152" height="100"/></g>`;
const line=(x,y,l,w=27)=>`<path d="M${x} ${y}l${-l*.38} ${l}" stroke-width="${w}" stroke-linecap="round" fill="none"/>`;
const drops=(c,xs=[190,262,334],y=338,l=48)=>`<g stroke="${c}">${xs.map((x,i)=>line(x+8,y,i==1?l+12:l)).join('')}</g>`;
const bolt=(tx,ty,s)=>`<path transform="translate(${tx},${ty}) scale(${s})" d="M34 0L-34 84H0L-22 152L52 56H14L40 0Z" stroke-linejoin="round"/>`;
let n=0;const cut=(inner,shape,gap)=>{const id='m'+(n++);return `<mask id="${id}" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><rect width="512" height="512" fill="#fff"/><g fill="#000" stroke="#000" stroke-width="${gap}">${shape}</g></mask><g mask="url(#${id})">${inner}</g>`};
const tear=(x,y,s)=>`<path transform="translate(${x},${y}) scale(${s})" d="M0 -60C26 -22 44 4 44 30A44 44 0 0 1 -44 30C-44 4 -26 -22 0 -60Z"/>`;
const svg=x=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="100%" height="100%">${x}</svg>`;
const BO=bolt(252,248,1);
const S=[
['Cream cloud',svg(`<g fill="${C}">${cloud(-8)}</g>`+drops(B)),svg(cut(`<g fill="${C}">${cloud(-8)}</g>`,BO,34)+`<g fill="${Y}" stroke="${Y}" stroke-width="10">${BO}</g>`)],
['One color',svg(`<g fill="${B}">${cloud(-8)}</g>`+drops(B)),svg(cut(`<g fill="${Y}">${cloud(-8)}</g>`,BO,34)+`<g fill="${Y}" stroke="${Y}" stroke-width="10">${BO}</g>`)],
['No cloud',svg(`<g fill="${B}">${tear(256,204,1.18)}${tear(178,320,.95)}${tear(330,326,.95)}</g>`),svg(`<g fill="${Y}" stroke="${Y}" stroke-width="16">${bolt(244,112,1.88)}</g>`)],
['Dark storm cloud',svg(`<g fill="${G}">${cloud(-8)}</g>`+drops(B)),svg(cut(`<g fill="${G}">${cloud(-8)}</g>`,BO,34)+drops(B,[172,348],338,44)+`<g fill="${Y}" stroke="${Y}" stroke-width="10">${BO}</g>`)]];
S.forEach((s,i)=>{fs.writeFileSync(__dirname+`/rain_${i+1}.svg`,s[1]);fs.writeFileSync(__dirname+`/storm_${i+1}.svg`,s[2])});
const hud=(time,ic,img)=>`<div class="hud"><div class="l1"><span>${time}</span><div class="i1">${img?`<img src="${img}">`:ic}</div></div><div class="l2"><span>18°C</span><div class="i2"><img src="${LEAF}"></div></div></div>`;
const html=`<!doctype html><meta charset=utf-8><style>@font-face{font-family:PH;src:url(${F})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${C};width:1120px;padding:20px}.g{display:grid;grid-template-columns:repeat(4,1fr);gap:16px}.cap{font-size:22px;margin:0 0 8px 2px}.cap b{font-weight:400;color:${Y};margin-right:8px}
.v{background:#1E2624;border-radius:12px;display:flex;padding:12px 4px 4px}.o{flex:1;text-align:center;font-size:17px}.o div{width:124px;height:124px;margin:0 auto}
.hud{position:relative;height:112px;border-radius:12px;margin-top:10px;background:linear-gradient(#5d7280,#7d8f92 60%,#6f7a63);overflow:hidden}.l1,.l2{position:absolute;right:16px;display:flex;align-items:center;justify-content:flex-end;height:44px}.l1{top:12px;font-size:41px}.l2{top:56px;font-size:32px}.i1,.i2{width:71px;height:71px;margin:0 -14px 0 -8px}.i2{width:60px;height:60px;margin:0 -8px 0 -3px}img,svg{width:100%;height:100%;display:block}
.now{display:flex;gap:16px;margin-top:20px;align-items:center;font-size:20px}.now .hud{width:258px;margin:0}</style><div class="g">${S.map((s,i)=>`<div><div class="cap"><b>${i+1}</b>${s[0]}</div><div class="v"><div class="o">Rain<div>${s[1]}</div></div><div class="o">Thunderstorm<div>${s[2]}</div></div></div>${hud('7:20 PM',s[1])}${hud('7:20 PM',s[2])}</div>`).join('')}</div><div class="now"><span style="opacity:.7">What you have now:</span>${hud('7:20 AM','',SUN)}${hud('7:20 PM','',MOON)}</div>`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:1120,height:600},deviceScaleFactor:2});await p.setContent(html);await p.waitForTimeout(300);await p.screenshot({path:__dirname+'/weather_v1.png',fullPage:true});await br.close()})();
