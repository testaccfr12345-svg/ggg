// level UI ideas on his own screenshot. 1 unit = 2 px of the 1792x828 picture
const fs=require('fs'),{chromium}=require('playwright');
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const BG=b('hud_plate.png','image/png'),FONT=b('../objectives/PatrickHand-Regular.ttf','font/ttf'),LINE=b('../../handoff/Images/Horizon_ObjectiveLine.png','image/png');
const ART=n=>b('art/'+n+'.png','image/png'),SE=ART('stone_empty'),SF=ART('stone_full'),BE=ART('bone_empty'),BF=ART('bone_full'),AE=ART('arrow_empty'),AF=ART('arrow_full');
const Y='#E9B949',CR='#EDE8DC',DK='rgba(16,21,19,.55)';
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:1000px;padding:24px 26px}
.t{position:absolute;white-space:nowrap}.sh{text-shadow:0 1px 2px rgba(0,0,0,.55)}
.grid{display:grid;grid-template-columns:464px 464px;gap:20px}
.cap{font-size:25px;line-height:30px;margin-bottom:7px}.cap b{font-weight:400;color:${Y};margin-right:9px}.cap i{font-style:normal;opacity:.6;font-size:19px;margin-left:9px}
.v{position:relative;overflow:hidden;border-radius:9px}.in{position:absolute;transform-origin:0 0;width:896px;height:414px;background:url(${BG}) 0 0/896px 414px}
svg{display:block;overflow:visible}`;

const LV=7,P=.6;let fid=0;
const txt=(x,y,s,str,o={})=>`<div class="t ${o.flat?'':'sh'}" style="left:${x}px;top:${y}px;transform:translate(${o.l?0:'-50%'},-50%);font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.o??1};letter-spacing:${o.ls||0}px;${o.ex||''}">${str}</div>`;
// paint: rough edge, worn grain
const paint=(x,y,w,h,inner,sd,amp=2.4,freq=.09,grain=.55)=>{const id='p'+fid++;return `<svg class="t" style="left:${x}px;top:${y}px" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs><filter id="${id}" x="-10%" y="-20%" width="120%" height="140%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency="${freq}" numOctaves="3" seed="${sd}" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="${amp}" xChannelSelector="R" yChannelSelector="G" result="d"/><feTurbulence type="fractalNoise" baseFrequency=".32 .5" numOctaves="3" seed="${sd+5}" result="g"/><feColorMatrix in="g" type="matrix" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -5.5 ${(2.75+grain).toFixed(2)}" result="m"/><feComposite in="d" in2="m" operator="in"/></filter></defs><g filter="url(#${id})">${inner}</g></svg>`};
const num=(cx,cy,s,str,c=CR,sd=3)=>`<div class="t" style="left:0;top:0;filter:drop-shadow(0 ${(s*.03).toFixed(2)}px ${(s*.045).toFixed(2)}px rgba(0,0,0,.75))">`+paint(cx-s,cy-s*.7,s*2,s*1.4,`<text x="${s}" y="${s*1.04}" text-anchor="middle" font-family="PH" font-size="${s}" fill="${c}" stroke="${c}" stroke-width="${s*.055}" stroke-linejoin="round">${str}</text>`,sd,s*.05,1.6/s,1.75)+'</div>';
const img=(u,x,y,w,h,ex='')=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:url(${u}) 0 0/100% 100% no-repeat;${ex}"></div>`;
const stone=(cx,cy,s,lv,p)=>{const m=`conic-gradient(from 0deg at 51% 50%,#000 ${p*360}deg,transparent ${p*360+3}deg)`;return img(SE,cx-s/2,cy-s/2,s,s,`filter:drop-shadow(0 ${s*.02}px ${s*.035}px rgba(0,0,0,.55))`)+(p>0?img(SF,cx-s/2,cy-s/2,s,s,p<1?`-webkit-mask:${m};mask:${m}`:''):'')+num(cx+s*.008,cy-s*.005,s*(String(lv).length>1?.44:.56),lv)};
const bone=(x,y,w,p)=>{const h=w*156/1140,xs=[166,231,297,358,421,531,594,660,724,787],k=Math.round(p*10),c=k?((xs[k-1]+(k<10?xs[k]:xs[k-1]+60))/2-20)/1140*100:0;return img(BE,x,y,w,h,'filter:drop-shadow(0 1px 1.5px rgba(0,0,0,.5))')+img(BF,x,y,w,h,`clip-path:inset(0 ${100-c}% 0 0)`)};
const sun=(cx,by,p,k=1,rays=p>=1)=>{const w=80*k,h=52*k,ry=by-40*k,R=12.5*k,lift=(R*2+1*k)*p-R;let r='';if(rays)for(let i=0;i<7;i++){const a=(-168+i*26)*Math.PI/180;r+=`<path d="M${w/2+Math.cos(a)*R*1.35} ${40*k-lift+Math.sin(a)*R*1.35}L${w/2+Math.cos(a)*R*1.85} ${40*k-lift+Math.sin(a)*R*1.85}" stroke="${Y}" stroke-width="${2.3*k}" stroke-linecap="round"/>`}
 return paint(cx-w/2,ry,w,h,`<clipPath id="hz${fid}"><rect x="0" y="-20" width="${w}" height="${20+39.4*k}"/></clipPath><g clip-path="url(#hz${fid})"><circle cx="${w/2}" cy="${40*k-lift}" r="${R}" fill="${Y}"/>${r}</g><path d="M${15*k} ${40.6*k}Q${28*k} ${39.6*k} ${40*k} ${40.5*k}T${65*k} ${40.2*k}" stroke="${CR}" stroke-width="${2.2*k}" fill="none" stroke-linecap="round"/>`,14,2.2*k**.5,.1,.75)};
const tag=(x,y,w,h,p,lv)=>{const T=`<text x="${w/2+6}" y="${h/2+9.8}" text-anchor="middle" font-family="PH" font-size="16" letter-spacing=".6"`,id=fid;return paint(x-6,y-6,w+12,h+12,`<path d="M6 7L${w+5} 6L${w+6} ${h+5}L7 ${h+6}Z" fill="#0d0f0c" fill-opacity=".86"/>`,31,3.4,.07,2)+paint(x-6,y-6,w+12,h+12,`<path d="M6 7L${6+w*p} 6L${4+w*p} ${h+6}L7 ${h+6}Z" fill="${Y}"/>`,44,4,.09,1.1)+`<svg class="t" style="left:${x-6}px;top:${y-6}px" width="${w+12}" height="${h+12}"><clipPath id="ta${id}"><rect x="0" y="0" width="${5+w*p}" height="60"/></clipPath><clipPath id="tb${id}"><rect x="${5+w*p}" y="0" width="200" height="60"/></clipPath>${T} fill="#1B1A14" clip-path="url(#ta${id})">LEVEL ${lv}</text>${T} fill="${CR}" clip-path="url(#tb${id})">LEVEL ${lv}</text></svg>`};
const arrow=(cx,cy,h,lv,p)=>{const w=h*304/490,c=100-(4+p*96),m=`linear-gradient(0deg,#000 ${100-c-2}%,transparent ${100-c+2}%)`;return img(AE,cx-w/2,cy-h/2,w,h,`filter:drop-shadow(0 ${h*.015}px ${h*.03}px rgba(0,0,0,.6))`)+(p>0?img(AF,cx-w/2,cy-h/2,w,h,p<1?`-webkit-mask:${m};mask:${m}`:''):'')+(lv?txt(cx-w*.5-15,cy+1,29,lv):'')};
const J=n=>b((process.env.REFS||'refs')+'/'+n+'.jpg','image/jpeg');
const box=(x,y,w,h,c,o=1,ex='')=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;background:${c};opacity:${o};${ex}"></div>`;
const L=(x,y,s,t,o={})=>txt(x,y,s,t,{...o,l:1}),Rt=(x,y,s,t,c)=>`<div class="t sh" style="right:${896-x}px;top:${y}px;transform:translateY(-50%);font-size:${s}px;line-height:${s}px;color:${c}">${t}</div>`;
// A: 7 Days to Die, the bar is the top edge of the hotbar
const A=()=>box(307.5,351.8,281,3.6,CR,.24)+box(307.5,351.8,281*P,3.6,Y)+Rt(299,382,25,LV,CR)+Rt(299,363,10,'LEVEL','rgba(237,232,220,.85)');
// B: Fallout 76, comes up when you get XP
const B=()=>{const x=372,w=152,y=325;return L(x,y-8,15.5,'LEVEL 7',{c:Y})+Rt(x+w,y-8,15.5,'XP +15',Y)+box(x,y+1.5,w,4.6,CR,.24)+box(x,y+1.5,w*P,4.6,Y)};
// C: Palworld, number, name, thin bar, on top of the health
const C=()=>L(59,323,19,`<span style="opacity:.6">[</span>${LV}<span style="opacity:.6">]</span>`)+L(83,323.4,16,'Your name')+box(60,335.2,119,2.4,CR,.24)+box(60,335.2,119*P,2.4,Y);
const pair=(k,g,s,ref,inner,bx,by,z=1.75)=>`<div class="cap" style="margin-top:${k=='A'?0:20}px"><b>${k}</b>${s}</div><div style="display:flex;gap:20px"><div class="v" style="width:464px;height:170px;background:url(${J(ref)}) 0 0/464px 170px"><div class="t sh" style="right:11px;top:7px;font-size:17px;opacity:.9">${g}</div></div><div class="v" style="width:464px;height:170px"><div class="in" style="transform:scale(${z});left:${-bx*z}px;top:${-by*z}px">${inner}</div><div class="t sh" style="right:11px;top:7px;font-size:17px;opacity:.9">yours</div></div></div>`;
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>
${pair('A','7 Days to Die','XP line on top of the hotbar',  '7days',A(),262,293.5,1.42)}
${pair('B','Fallout 76','only comes up when you get XP',  'fallout76',B(),315,285)}
${pair('C','Palworld','level and name above your health',  'palworld',C(),44,308.5,1.64)}`;
(async()=>{const br=await chromium.launch();const p=await br.newPage({viewport:{width:1000,height:400},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);await p.screenshot({path:process.env.OUT||'level3.png',fullPage:true});await br.close()})();
