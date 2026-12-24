const fs=require('fs');const D='/home/user/ggg/the-horizon/design/admin/',S='/tmp/claude-0/s/616169558719/scratchpad/cre/';const {b,shot,SP}=require(D+'lib.js');
const SH=b(D+'AdminIcons.png','image/png'),BL=b(SP+'pins/blur.jpg','image/jpeg'),esc=s=>s.replace(/&/g,'&amp;').replace(/</g,'&lt;');
const PNG={'107762382307922':'../troll/HorizonTrollMask.png','114433010356989':'../player_icons/people.png'};
const u=(v,i)=>`calc(${v[i]*100}% + ${v[i+1]}px)`;
const hd=id=>{for(const p of[SP+'gift/h/'+id+'.png',SP+'adm/h/'+id+'.png'])if(fs.existsSync(p)&&fs.statSync(p).size>3000)return b(p,'image/png');return ''};
const n=o=>{if(o.n=='HoldFill')return '';const p=o.p||[0,0,0,0],s=o.s||[1,0,1,0];let c=`position:absolute;left:${u(p,0)};top:${u(p,2)};width:${u(s,0)};height:${u(s,2)};transform:translate(${-o.a[0]*100}%,${-o.a[1]*100}%);z-index:${o.z};`;
if(o.r)c+=`border-radius:${o.r[0]?'999px':o.r[1]+'px'};`;if(o.st!==null)c+=`outline:1px solid rgba(237,232,220,${1-o.st});`;
if(o.g=='sel')c+=`background:linear-gradient(0deg,rgba(237,232,220,.35),rgba(237,232,220,0) 75%);opacity:${1-o.b};`;else if(o.g=='time')c+='background:linear-gradient(90deg,#3a4668,#d99a63 24%,#a9cbd8 34%,#a9cbd8 64%,#d99a63 76%,#3a4668 86%,#262e4a);';else if(o.bc)c+=`background-color:rgba(${o.bc},${1-o.b});`;
if(o.c=='ScrollingFrame')c+='overflow:hidden;';let i='';
if(o.c.startsWith('Image')){const w=s[1];const m=o.img.match(/id=(\d+)/);if(m)c+=`background:#38423e url(${hd(m[1])}) center/cover;`;else if(o.n=='Icon'&&PNG[(o.img.match(/\d+/)||[])[0]])i=`<img src="${b(D+PNG[o.img.match(/\d+/)[0]],'image/png')}" style="width:100%;height:100%;display:block">`;else if(o.n=='Icon'){i=`<div style="position:absolute;inset:0;background:rgb(${o.ic});opacity:${1-o.it};-webkit-mask:url(${'VAR'}) -${o.ro[0]*w/128}px -${o.ro[1]*w/128}px/${8*w}px ${8*w}px"></div>`.replace('url(VAR)','var(--s)')}}
if(o.c.startsWith('Text')){const ph=!o.t&&o.ph;const al=o.xa.includes('Center')?'center':o.xa.includes('Right')?'flex-end':(o.c=='TextLabel'||o.c=='TextBox')&&o.xa?'flex-start':'center';const tx=(o.t||o.ph);if(tx)i+=`<div style="position:absolute;inset:0;display:flex;align-items:center;justify-content:${al};text-align:${al=='center'?'center':'left'};font-size:${o.ts/1.354}px;line-height:${o.ts}px;white-space:${o.wr?'normal':'pre'};color:rgba(${ph?'130,127,119':o.tc},${1-o.tt});${o.wr?'overflow:hidden':''}"><div>${o.t.includes('<font')?o.t.replace(/font color="(.*?)"/g,'span style="color:$1"').replace(/\/font/g,'/span'):esc(tx)}</div></div>`}
return `<div style="${c}">${i}${o.k.map(n).join('')}</div>`};
const L=JSON.parse(fs.readFileSync(S+'tdump.json'));const {b:bb}=require(D+'lib.js'),FF=SP+'kick/f/node_modules/@fontsource/source-sans-pro/files/source-sans-pro-latin-';
const fix=(h)=>h.replace(/data:image\/png;base64,PNG(\d+)/g,(m,i)=>bb(D+PNG[i],'image/png'));
const bgd=`<div class="a" style="inset:0;background:url(${BL}) center/cover"></div>`;
const phone=i=>`<div style="position:absolute;left:0;top:0;width:896px;height:414px;transform-origin:0 0;transform:scale(1.739)">${i}</div>`;
const walk=(o,f)=>{f(o);(o.k||[]).forEach(q=>walk(q,f))};
const im=(id,s)=>`<img src="${bb(D+PNG[id],'image/png')}" style="position:absolute;left:50%;top:50%;width:${s}px;height:${s}px;transform:translate(-50%,-50%)">`;
const g=Object.fromEntries(L);const put=(o,x)=>n({...o,p:[0,x,0,12]});
const icon=(h,id,s)=>h.replace(/<\/div>$/,im(id,s)+'</div>');
const V=(t,i,dim=0)=>`<div class="cap">${t}</div><div class="v"><div class="s">${bgd}<div class="a" style="inset:0;background:rgba(6,9,8,${dim})"></div>${i}</div></div>`;
const ss=`<style>:root{--s:url(${SH})}@font-face{font-family:SS;font-weight:400;src:url(${bb(FF+'400-normal.woff2','font/woff2')})}@font-face{font-family:SS;font-weight:600;src:url(${bb(FF+'600-normal.woff2','font/woff2')})}.kk *{font-family:SS}</style>`;
const kick=o=>{const h=n(o).replace(/font-size:([\d.]+)px;line-height:([\d.]+)px/g,(m,a,l)=>`font-size:${(l/1.257).toFixed(2)}px;line-height:${l}px`).replace(/(<div>)(Disconnected)/,'$1<b style="font-weight:600">$2</b>');return `<div class="kk">${phone(h)}</div>`};
shot(ss+V('Troll menu',n(g['Troll menu']),.25)+V('Menu closed',phone(put(g['Menu closed'],351)+put(g['again'],403)))+V('Fake kick',kick(g['Fake kick']))+V('Fake kick, 3 seconds later',kick(g['Fake kick, 3 seconds later'])),S+'troll_final.png');
