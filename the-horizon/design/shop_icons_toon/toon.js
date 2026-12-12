const fs=require('fs');const {chromium}=require('playwright');
const FONT0='/tmp/claude-0/-home-user-ggg/907bda3b-bf28-5e5c-8b06-1c62c2025918/scratchpad/gi/node_modules/@fontsource/luckiest-guy/files/luckiest-guy-latin-400-normal.woff2';
const FONT='data:font/woff2;base64,'+fs.readFileSync(FONT0).toString('base64');
const OL='#1E1612';let uid=0;
const rr=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}A${r} ${r} 0 0 1 ${x+w} ${y+r}V${y+h-r}A${r} ${r} 0 0 1 ${x+w-r} ${y+h}H${x+r}A${r} ${r} 0 0 1 ${x} ${y+h-r}V${y+r}A${r} ${r} 0 0 1 ${x+r} ${y}Z`;
const circ=(cx,cy,r)=>`M${cx-r} ${cy}A${r} ${r} 0 1 0 ${cx+r} ${cy}A${r} ${r} 0 1 0 ${cx-r} ${cy}Z`;
function part(d,c,o={}){const id='p'+(uid++);const dx=o.dx??16,dy=o.dy??18,l=o.l??10,sw=o.sw??14;
return `<defs><path id="${id}" d="${d}" ${o.rule?`fill-rule="${o.rule}" clip-rule="${o.rule}"`:''}/><clipPath id="c${id}"><use href="#${id}"/></clipPath><clipPath id="s${id}"><use href="#${id}" transform="translate(${-dx} ${-dy})"/></clipPath></defs>
<use href="#${id}" fill="${c[1]}"/><g clip-path="url(#c${id})"><g clip-path="url(#s${id})"><rect x="-200" y="-200" width="900" height="900" fill="${c[2]}"/><use href="#${id}" transform="translate(${l} ${l})" fill="${c[0]}"/></g>${o.extra||''}</g>
${o.gloss?`<path d="${o.gloss}" fill="#fff" opacity=".75"/>`:''}<use href="#${id}" fill="none" stroke="${OL}" stroke-width="${sw}" stroke-linejoin="round"/>`;}
function tube(d,c,w=34,sw=12){return `<path d="${d}" fill="none" stroke="${OL}" stroke-width="${w+sw*2}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c[1]}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c[0]}" stroke-width="${w*0.55}" stroke-linecap="round" stroke-linejoin="round" transform="translate(-${w*0.12} -${w*0.16})"/><path d="${d}" fill="none" stroke="${c[2]}" stroke-width="${w*0.16}" stroke-linecap="round" stroke-linejoin="round" transform="translate(-${w*0.22} -${w*0.3})" opacity=".9"/>`;}
const star=(x,y,r,col='#FFE27A')=>part(`M${x} ${y-r}Q${x+r*.18} ${y-r*.18} ${x+r} ${y}Q${x+r*.18} ${y+r*.18} ${x} ${y+r}Q${x-r*.18} ${y+r*.18} ${x-r} ${y}Q${x-r*.18} ${y-r*.18} ${x} ${y-r}Z`,[col,'#E9A92A','#FFF6C8'],{dx:4,dy:5,l:3,sw:9});
const shadow=(cx,cy,rx,ry)=>`<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="#000" opacity=".35" filter="url(#blur)"/>`;
const txt=(t,x,y,sz,fill='#3A2208',sw=10)=>`<text x="${x}" y="${y}" text-anchor="middle" font-family="LG" font-size="${sz}" fill="${fill}" stroke="${OL}" stroke-width="${sw}" paint-order="stroke" stroke-linejoin="round">${t}</text>`;
const badge=(x,y,r,t,sz)=>part(circ(x,y,r),GOLD,{dx:8,dy:10,l:6,sw:12,gloss:`M${x-r*.55} ${y-r*.35}a${r*.5} ${r*.28} -35 0 1 ${r*.6} -${r*.4}a${r*.1} ${r*.1} 0 0 1 -${r*.05} ${r*.2}a${r*.4} ${r*.2} -35 0 0 -${r*.45} ${r*.3}z`})+txt(t,x,y+sz*0.36,sz,'#FFFFFF',12);
const GOLD=['#FFC83A','#E08A1E','#FFF1A8'],GRASS=['#6CD14B','#3E9A3A','#B4F57A'],DIRT=['#B97A45','#8A5530','#D9A266'],DIRT2=['#97613A','#6E4428','#B37A4C'],STONE=['#A3ACBF','#6F7891','#D5DBE6'],WOOD=['#B8743E','#874E27','#D99A5E'],STEEL=['#C9D3DE','#8794A6','#F4F8FC'],PURP=['#9B5CF0','#6533C2','#C9A2FF'],PINK=['#FF6FA8','#D23C7A','#FFB3D0'],CYAN=['#4FD6F0','#1F9CC4','#B8F4FF'],LEAF=['#5FD15A','#2F9A3E','#A8F58E'],RED=['#F0504A','#B82E36','#FF9A88'],SEA=['#45A8F0','#2A6FC4','#9BDCFF'];
const I={};
I.creative=`${shadow(256,440,150,28)}
${part('M256 118L404 192L256 266L108 192Z',GRASS,{dx:0,dy:10,l:8})}
${part('M108 192L256 266V420L108 346Z',DIRT,{dx:-10,dy:4,l:6,extra:'<path d="M108 192L256 266V306Q236 322 222 300Q204 318 188 288Q168 300 158 272Q140 284 130 256Q118 262 108 246Z" fill="#4DB240"/><rect x="150" y="320" width="26" height="18" rx="6" fill="#7A4A28" transform="rotate(26 163 329)"/><rect x="200" y="350" width="20" height="14" rx="5" fill="#7A4A28" transform="rotate(26 210 357)"/>'})}
${part('M404 192L256 266V420L404 346Z',DIRT2,{dx:8,dy:6,l:4,extra:'<path d="M404 192L256 266V306Q276 322 290 300Q308 318 324 288Q344 300 354 272Q372 284 382 256Q394 262 404 246Z" fill="#3E9A3A"/><rect x="330" y="320" width="24" height="16" rx="6" fill="#5A3620" transform="rotate(-26 342 328)"/>'})}
<path d="M140 186L256 128L372 186" fill="none" stroke="#C8FF96" stroke-width="7" stroke-linecap="round" opacity=".8"/>
<g transform="translate(372 300) rotate(38)">${part(rr(-17,-30,34,210,16),WOOD,{dx:8,dy:0,l:4})}${part(rr(-86,-112,172,84,22),GOLD,{dx:10,dy:12,l:6,gloss:'M-70 -96h90a8 8 0 0 1 0 16h-90a8 8 0 0 1 0-16z'})}</g>
${star(120,96,34)}${star(430,120,24)}${star(70,250,18)}`;
I.beacon=`<rect x="196" y="0" width="120" height="330" fill="url(#beam)" filter="url(#blur2)" opacity=".9"/><rect x="236" y="0" width="40" height="320" fill="url(#beam2)"/>
${shadow(256,452,170,26)}
${part('M120 440Q130 380 256 376Q382 380 392 440Z',GRASS,{dx:0,dy:10,l:6})}
${part('M168 420V236A88 88 0 0 1 344 236V420Z',STONE,{dx:16,dy:14,l:9,gloss:'M190 238A66 66 0 0 1 240 172a8 8 0 0 1 4 15A50 50 0 0 0 206 240a8 8 0 0 1-16-2z',extra:'<path d="M240 222h32v42h36v32h-36v80h-32v-80h-36v-32h36z" fill="#5C657C"/><path d="M244 226h24v42h36v24h-36v80h-24v-80h-36v-24h36z" fill="#7C859C" transform="translate(4 4)"/><path d="M300 330l-14 26 12 14" fill="none" stroke="#5C657C" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/><ellipse cx="190" cy="408" rx="30" ry="12" fill="#6CD14B"/><ellipse cx="322" cy="410" rx="26" ry="10" fill="#4DB240"/>'})}
<path d="M140 432l10-30 8 28M360 432l8-28 10 28M200 430l6-18 6 18" fill="#3E9A3A" stroke="${OL}" stroke-width="6" stroke-linejoin="round"/>
${star(160,120,26,'#FFF3B0')}${star(370,90,20,'#FFF3B0')}${star(396,250,14,'#FFF3B0')}`;
I.worlds=`${shadow(256,450,140,24)}
${part(circ(256,232,150),SEA,{dx:22,dy:24,l:14,extra:'<path d="M150 150q40-40 90-20 30 14 20 44-14 30-60 26-50 4-50-50z" fill="#6CD14B" stroke="'+OL+'" stroke-width="9"/><path d="M290 250q40-30 80 0 30 30 0 70-40 40-80 10-30-40 0-80z" fill="#5FC44A" stroke="'+OL+'" stroke-width="9"/><path d="M170 300q30-10 40 20t-30 30q-30-10-10-50z" fill="#6CD14B" stroke="'+OL+'" stroke-width="9"/><circle cx="210" cy="232" r="300" fill="none" stroke="#173F7A" stroke-width="420" opacity=".0"/>',gloss:'M150 150a120 120 0 0 1 60-50 8 8 0 0 1 8 14 104 104 0 0 0-52 44 8 8 0 0 1-16-8z'})}
<g transform="translate(256 392)">${tube('M0 0C-40 -46 -112 -46 -112 0S-40 46 0 0 40 -46 112 0 40 46 0 0',GOLD,40,13)}</g>
${star(96,96,28)}${star(424,82,22)}`;
const helix=(()=>{let back='',front='',rung='';const pts=t=>{let a=[],b=[];for(let y=70;y<=440;y+=6){const s=Math.sin(y*0.022+0.4);a.push([256+96*s,y]);b.push([256-96*s,y]);}return [a,b]};
const [a,b]=pts();const seg=(p,front,c)=>{let out='',cur=[];for(let i=0;i<p.length;i++){const y=p[i][1];const f=Math.cos(y*0.022+0.4)*(c==='a'?1:-1)>0;if(f===front)cur.push(p[i]);else if(cur.length){out+=`M${cur.map(q=>q.join(' ')).join('L')}`;cur=[];}}if(cur.length)out+=`M${cur.map(q=>q.join(' ')).join('L')}`;return out};
for(let y=96;y<=420;y+=36){const s=Math.sin(y*0.022+0.4);if(Math.abs(s)<0.3)continue;const x1=256+96*s,x2=256-96*s,m=(x1+x2)/2;rung+=tube(`M${x1} ${y}L${m} ${y}`,PINK,16,8)+tube(`M${m} ${y}L${x2} ${y}`,CYAN,16,8);}
return tube(seg(a,false,'a'),['#7A45D0','#4B2690','#9E78E8'],38,12)+tube(seg(b,false,'b'),['#7A45D0','#4B2690','#9E78E8'],38,12)+rung+tube(seg(a,true,'a'),PURP,38,12)+tube(seg(b,true,'b'),['#C7A6FF','#8B63E0','#F0E6FF'],38,12)})();
I.dna=`${shadow(256,460,110,20)}${helix}${badge(392,116,74,'X2',78)}${star(96,140,24)}`;
I.book=`${shadow(256,456,160,24)}
${part('M136 110L376 92L392 420L152 438Z',['#5A2FA8','#3B1C78','#7A4CC8'],{dx:6,dy:8,l:4})}
${part('M150 420L392 402L396 430L156 450Z',['#FFF3D8','#D9C49A','#FFFFFF'],{dx:0,dy:6,l:3,sw:10,extra:'<path d="M160 432L394 414M162 442L394 424" stroke="#C4AE84" stroke-width="4"/>'})}
${part('M120 96L364 78L380 404L136 422Z',PURP,{dx:14,dy:16,l:10,gloss:'M140 112l70-5a6 6 0 0 1 1 12l-70 5a6 6 0 0 1-1-12z'})}
${part('M104 100L140 96L156 426L120 432Z',['#6A3AC0','#45228A','#8F62DC'],{dx:4,dy:6,l:3,sw:12})}
${part('M364 78L364 128L318 81Z',GOLD,{dx:3,dy:3,l:2,sw:10})}${part('M380 404L378 356L332 407Z',GOLD,{dx:3,dy:3,l:2,sw:10})}
${part(circ(250,250,74),GOLD,{dx:8,dy:9,l:5,sw:12,extra:'<circle cx="250" cy="250" r="54" fill="#5A2FA8"/>'})}
<g>${tube('M224 204C224 236 276 236 276 250S224 264 224 296',['#FFC83A','#E08A1E','#FFF1A8'],12,6)}${tube('M276 204C276 236 224 236 224 250S276 264 276 296',['#FF8FBF','#D23C7A','#FFD6E6'],12,6)}</g>
${part('M300 420h34v64l-17-14-17 14z',RED,{dx:4,dy:4,l:3,sw:10})}
${star(420,150,26)}${star(80,300,18)}`;
const arrow=(a0,a1,r)=>{const p=(a)=>[256+r*Math.cos(a*Math.PI/180),256+r*Math.sin(a*Math.PI/180)];const [x0,y0]=p(a0),[x1,y1]=p(a1);const t=a1*Math.PI/180,tx=-Math.sin(t),ty=Math.cos(t),nx=Math.cos(t),ny=Math.sin(t);
return tube(`M${x0} ${y0}A${r} ${r} 0 0 1 ${x1} ${y1}`,['#FFFFFF','#BFD3E6','#FFFFFF'],30,11)+part(`M${x1+tx*44} ${y1+ty*44}L${x1+nx*42-tx*6} ${y1+ny*42-ty*6}L${x1-nx*42-tx*6} ${y1-ny*42-ty*6}Z`,['#FFFFFF','#BFD3E6','#FFFFFF'],{dx:5,dy:6,l:3,sw:11})};
I.spin=`${shadow(256,456,140,22)}${arrow(200,300,196)}${arrow(20,120,196)}
${part(circ(256,256,140),GOLD,{dx:18,dy:20,l:12,gloss:'M160 200a110 110 0 0 1 54-66 8 8 0 0 1 8 14 94 94 0 0 0-46 56 8 8 0 0 1-16-4z',extra:'<circle cx="256" cy="256" r="104" fill="none" stroke="#C9761A" stroke-width="10"/><circle cx="252" cy="252" r="104" fill="none" stroke="#FFE8A0" stroke-width="5" opacity=".8"/>'})}
${txt('AUTO',256,282,82,'#FFFFFF',13)}${star(96,96,26)}${star(430,420,22)}`;
const leaf=(rot)=>`<g transform="rotate(${rot} 256 236)">${part('M256 226C214 186 150 160 150 110C150 70 196 54 226 80Q248 98 256 120Q264 98 286 80C316 54 362 70 362 110C362 160 298 186 256 226Z',LEAF,{dx:10,dy:12,l:7,extra:'<path d="M256 214V130" stroke="#2F8A36" stroke-width="7" stroke-linecap="round"/>'})}</g>`;
I.luck=`${shadow(240,460,120,20)}${tube('M262 250C266 320 300 380 330 440',LEAF,26,11)}${leaf(0)}${leaf(90)}${leaf(180)}${leaf(270)}${part(circ(256,236,22),['#3FAE48','#2A7E34','#7CE070'],{dx:4,dy:4,l:3,sw:10})}
<path d="M170 110a60 30 -40 0 1 50 -30" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" opacity=".75"/>
${badge(392,392,78,'2X',82)}${star(96,96,26)}${star(426,110,22)}`;
I.kit=`${shadow(256,458,190,26)}
${part('M96 252L128 120L384 120L416 252Z',WOOD,{dx:8,dy:10,l:6,extra:'<path d="M112 186H400" stroke="#874E27" stroke-width="8"/>'})}
${part('M116 248L132 130H150L138 248Z',STEEL,{dx:3,dy:3,l:2,sw:9})}${part('M374 248L362 130H380L396 248Z',STEEL,{dx:3,dy:3,l:2,sw:9})}
<path d="M100 250H412L404 270H108Z" fill="#3A2214" stroke="${OL}" stroke-width="12" stroke-linejoin="round"/>
<g transform="translate(190 210) rotate(-20)">${part('M-16 40L-16 -140L0 -176L16 -140L16 40Z',STEEL,{dx:6,dy:0,l:4,sw:12,extra:'<path d="M0 -160V36" stroke="#fff" stroke-width="5" opacity=".8"/>'})}${part(rr(-50,36,100,22,10),GOLD,{dx:4,dy:5,l:3,sw:11})}</g>
<g transform="translate(330 200) rotate(22)">${part(rr(-12,-110,24,190,10),WOOD,{dx:6,dy:0,l:3,sw:11})}${part('M-96 -96Q0 -160 96 -96L84 -78Q0 -126 -84 -78Z',STEEL,{dx:4,dy:6,l:3,sw:11})}</g>
${part(rr(90,262,332,170,22),WOOD,{dx:14,dy:16,l:9,extra:'<path d="M96 318H416M96 372H416" stroke="#874E27" stroke-width="8"/><path d="M96 314H416M96 368H416" stroke="#D99A5E" stroke-width="4"/>'})}
${part(rr(122,262,34,170,8),STEEL,{dx:5,dy:6,l:3,sw:11,extra:'<circle cx="139" cy="290" r="6" fill="#6B7789"/><circle cx="139" cy="404" r="6" fill="#6B7789"/>'})}${part(rr(356,262,34,170,8),STEEL,{dx:5,dy:6,l:3,sw:11,extra:'<circle cx="373" cy="290" r="6" fill="#6B7789"/><circle cx="373" cy="404" r="6" fill="#6B7789"/>'})}
${part(rr(222,282,68,76,14),GOLD,{dx:6,dy:7,l:4,sw:12,extra:'<circle cx="256" cy="312" r="10" fill="#5A3608"/><path d="M251 316h10l4 24h-18z" fill="#5A3608"/>'})}
${star(84,110,26)}${star(440,90,20)}`;
const defs=`<defs><filter id="blur" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="10"/></filter><filter id="blur2" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="18"/></filter>
<linearGradient id="beam" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A0" stop-opacity="0"/><stop offset="1" stop-color="#FFD25A" stop-opacity=".9"/></linearGradient>
<linearGradient id="beam2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFBE6" stop-opacity="0"/><stop offset="1" stop-color="#FFFBE6"/></linearGradient></defs>`;
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512}});
const out=process.argv[2]||'.';
for(const [n,body] of Object.entries(I)){await p.setContent(`<html><head><style>@font-face{font-family:LG;src:url(${FONT})}body{margin:0;background:transparent}</style></head><body><svg width="512" height="512" viewBox="0 0 512 512" overflow="visible">${defs}<g transform="translate(256 256) scale(.9) translate(-256 -256)">${body}</g></svg></body></html>`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(150);await p.screenshot({path:`${out}/${n}.png`,omitBackground:true});}
await b.close();})();
