const fs=require('fs'),{chromium}=require('playwright');
const SP='/tmp/claude-0/s/616169558719/scratchpad/',DD='/home/user/ggg/the-horizon/design/';
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const L=require(SP+'adm/ic/node_modules/@iconify-json/lucide/icons.json').icons,G=require(SP+'adm/ic/node_modules/@iconify-json/game-icons/icons.json').icons;
const F=b(DD+'objectives/PatrickHand-Regular.ttf','font/ttf'),BL=b(SP+'pins/blur.jpg','image/jpeg');
const C='#EDE8DC',Y='#E9B949',D='#1B1A14',R='#C4553F';
const OWN={cage:'<g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3.500" y="4" width="17" height="16" rx="1.500"/><path d="M7.800 4v16M12 4v16M16.200 4v16"/></g>'};
const li=(n,s,o=1,c=C)=>`<svg width="${s}" height="${s}" viewBox="0 0 24 24" style="color:${c};opacity:${o};flex:none">${OWN[n]||L[n].body}</svg>`;
const gi=(n,s,o=1,c=C)=>`<svg width="${s}" height="${s}" viewBox="0 0 512 512" style="color:${c};opacity:${o};flex:none">${G[n].body}</svg>`;
const it=(n,s,o=1)=>{let v=fs.readFileSync(DD+'icons/'+n+'.svg','utf8').replace(/<\?xml.*?\?>/,'');return `<img src="data:image/svg+xml;base64,${Buffer.from(v.replace(/currentColor/g,C)).toString('base64')}" style="width:${s}px;height:${s}px;opacity:${o};flex:none">`};
const head=(id,s)=>typeof id=='string'?`<div class="f" style="flex:none;width:${s}px;height:${s}px;border-radius:50%;background:${{M:'#8EC9EA',S:'#9CCB8E'}[id]};color:#1B1A14;font-size:${s*.52}px;line-height:1">${id}</div>`:`<div style="flex:none;width:${s}px;height:${s}px;border-radius:50%;background:#38423e url(${b(fs.existsSync(SP+'adm/h/'+id+'.png')&&fs.statSync(SP+'adm/h/'+id+'.png').size>3000?SP+'adm/h/'+id+'.png':SP+'gift/h/'+id+'.png','image/png')}) center/cover"></div>`;
const css=`@font-face{font-family:PH;src:url(${F})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${C};width:1240px;padding:20px}
.cap{font-size:30px;line-height:36px;margin:0 0 10px 2px}.cap b{font-weight:400;color:${Y};margin-right:12px}
.v{position:relative;width:1200px;height:555px;overflow:hidden;border-radius:12px;margin-bottom:28px}.s{position:absolute;left:0;top:0;width:1558px;height:720px;transform-origin:0 0;transform:scale(.7703)}
.a,.t{position:absolute}.t{white-space:nowrap}.w{position:absolute;background:rgba(16,21,19,.7);border-radius:14px}
.c{position:absolute;background:rgba(255,255,255,.055);border-radius:10px;overflow:hidden}.f{display:flex;align-items:center;justify-content:center;gap:10px}
.on:after{content:'';position:absolute;inset:0;background:linear-gradient(0deg,rgba(237,232,220,.34),rgba(237,232,220,0) 75%);pointer-events:none}
.y{background:${Y};color:${D}}.in{background:rgba(0,0,0,.34);border:1px solid rgba(237,232,220,.16)}`;
const t=(x,y,s,str,o='')=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s*1.2}px;${o}">${str}</div>`;
const box=(x,y,w,h,i='',k='',o='')=>`<div class="c ${k}" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;${o}">${i}</div>`;
const btn=(x,y,w,h,txt,o={})=>box(x,y,w,h,`${o.i?li(o.i,o.is||27,o.y?1:.9,o.y?D:C):''}${txt?`<span style="font-size:${o.fs||25}px;line-height:1">${txt}</span>`:''}`,'f '+(o.y?'y ':'')+(o.k||''),`background:${o.y?Y:o.r?R:'rgba(255,255,255,.085)'};${o.o||''}`);
const tog=(x,y,w,h,i,n,on)=>box(x,y,w,h,`<div class="a" style="left:20px;top:${h/2-15}px">${li(i,30,on?1:.6)}</div>${t(64,h/2-15.5,26,n,on?'':'opacity:.72')}<div class="t" style="right:18px;top:${h/2-12.5}px;font-size:21px;line-height:25px;opacity:${on?1:.42}">${on?'On':'Off'}</div>`,on?'on':'');
const act=(x,y,w,h,i,n,o='')=>box(x,y,w,h,`<div class="a" style="left:20px;top:${h/2-15}px">${li(i,30,.9)}</div>${t(64,h/2-15.5,26,n)}`,'',o);
const sld=(x,y,w,i,n,v,p)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:70px"><div class="a" style="left:0;top:0">${li(i,27,.8)}</div>${t(38,-1,24,n)}<div class="t" style="right:0;top:-1px;font-size:24px;line-height:29px">${v}</div><div class="a" style="left:0;top:46px;width:${w}px;height:8px;border-radius:4px;background:rgba(0,0,0,.6)"><div style="width:${p}%;height:8px;border-radius:4px;background:${Y}"></div><div class="a" style="left:calc(${p}% - 13px);top:-9px;width:26px;height:26px;border-radius:13px;background:${C}"></div></div></div>`;
const seg=(x,y,w,h,L,s)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:10px;background:rgba(0,0,0,.45)">${L.map((n,i)=>`<div class="a f" style="left:${3+i*(w-6)/L.length}px;top:3px;width:${(w-6)/L.length}px;height:${h-6}px;border-radius:8px;font-size:23px;${i==s?`background:rgba(237,232,220,.2)`:'opacity:.6'}">${n}</div>`).join('')}</div>`;
const srch=(x,y,w,p)=>box(x,y,w,56,`<div class="a" style="left:16px;top:15px">${li('search',25,.7)}</div>${t(54,13,25,p,'opacity:.48')}`,'in');
const chips=(x,y,L,s)=>{let X=x,o='';L.forEach((n,i)=>{const w=n.length*11.2+42;o+=box(X,y,w,48,`<span style="font-size:24px;${i==s?'':'opacity:.72'}">${n}</span>`,'f'+(i==s?' on':''));X+=w+8});return o};
const slot=(x,y,s,i,n,sel,cap)=>box(x,y,s,s,`${i}${n?`<div class="t" style="right:8px;bottom:4px;font-size:20px;line-height:22px">${n}</div>`:''}${cap?`<div class="t" style="left:0;width:${s}px;text-align:center;bottom:7px;font-size:20px;line-height:22px;opacity:.85">${cap}</div>`:''}`,'f'+(sel?' on':''),cap?'padding-bottom:22px':'');
const TABS=[['user','Me'],['backpack','Items'],['paw-print','Animals'],['cloud-sun','World'],['users','Players'],['server','Servers']];
const W=1190,H=620,X0=184,Y0=50,CX=222,CW=944;
const shell=(sel,body,team)=>`<div class="v"><div class="s"><div class="a" style="inset:0;background:url(${BL}) center/cover"></div><div class="a" style="inset:0;background:rgba(6,9,8,.4)"></div><div class="w" style="left:${X0}px;top:${Y0}px;width:${W}px;height:${H}px">${t(26,18,40,'Creative')}
${TABS.map((q,i)=>box(20,88+i*74,182,66,`${li(q[0],29,i==sel?1:.8,i==sel?D:C)}<span style="font-size:27px;line-height:1">${q[1]}</span>`,'f'+(i==sel?' y':''),`justify-content:flex-start;padding-left:18px;gap:14px;${i==sel?'':'background:rgba(255,255,255,.04)'}`)).join('')}
${btn(20,546,182,54,'Reset all',{i:'rotate-ccw',is:23,fs:23})}
<div class="a f" style="left:${W-70}px;top:22px;width:50px;height:50px;border-radius:25px;background:rgba(255,255,255,.085)">${li('x',26)}</div>${body}</div></div></div>`;
const fade=(x,y,w,h,i)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;overflow:hidden;-webkit-mask:linear-gradient(0deg,transparent 0,#000 18%)">${i}</div>`;
const shot=async(html,out,w=1240)=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:w,height:600},deviceScaleFactor:2});await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style>${html}`);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:out,fullPage:true});await br.close()};
module.exports={b,li,gi,it,head,t,box,btn,tog,act,sld,seg,srch,chips,slot,shell,fade,shot,C,Y,D,R,W,H,CX,CW,DD,SP,TABS};
