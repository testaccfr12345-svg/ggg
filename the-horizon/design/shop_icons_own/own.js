const fs=require('fs');const {chromium}=require('playwright');
const FONT='data:font/woff2;base64,'+fs.readFileSync('../gi/node_modules/@fontsource/fredoka/files/fredoka-latin-700-normal.woff2').toString('base64');
let u=0;const D=[];
const rr=(x,y,w,h,r)=>`M${x+r} ${y}H${x+w-r}A${r} ${r} 0 0 1 ${x+w} ${y+r}V${y+h-r}A${r} ${r} 0 0 1 ${x+w-r} ${y+h}H${x+r}A${r} ${r} 0 0 1 ${x} ${y+h-r}V${y+r}A${r} ${r} 0 0 1 ${x+r} ${y}Z`;
const circ=(cx,cy,r)=>`M${cx-r} ${cy}A${r} ${r} 0 1 0 ${cx+r} ${cy}A${r} ${r} 0 1 0 ${cx-r} ${cy}Z`;
function vol(d,o){const id='v'+(u++);const [t,b,dk]=o.c;const sh=o.sh??1,ang=o.ang??0.25;
const hx=o.hx??0.32,hy=o.hy??0.25,hr=o.hr??0.55;
return `<defs><path id="${id}" d="${d}"/><clipPath id="c${id}"><use href="#${id}"/></clipPath>
<linearGradient id="g${id}" x1="0" y1="0" x2="${ang}" y2="1"><stop offset="0" stop-color="${t}"/><stop offset="1" stop-color="${b}"/></linearGradient>
<radialGradient id="h${id}" cx="${hx}" cy="${hy}" r="${hr}"><stop offset="0" stop-color="#fff" stop-opacity="${o.ho??.55}"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs>
<use href="#${id}" fill="url(#g${id})"/>
<g clip-path="url(#c${id})">${o.inner||''}
<use href="#${id}" fill="none" stroke="${dk}" stroke-width="${46*sh}" opacity="${o.so??.55}" filter="url(#b16)" transform="translate(${-16*sh} ${-20*sh})"/>
<use href="#${id}" fill="none" stroke="#fff" stroke-width="${16*sh}" opacity="${o.ro??.35}" filter="url(#b6)" transform="translate(${7*sh} ${9*sh})"/>
<use href="#${id}" fill="url(#h${id})"/>${o.over||''}</g>
${o.sp?`<ellipse cx="${o.sp[0]}" cy="${o.sp[1]}" rx="${o.sp[2]}" ry="${o.sp[3]}" transform="rotate(${o.sp[4]||0} ${o.sp[0]} ${o.sp[1]})" fill="#fff" opacity=".8" filter="url(#b3)"/>`:''}`;}
function tube(d,c,w,o={}){const [l,m,dk]=c;return `<path d="${d}" fill="none" stroke="${dk}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>
<path d="${d}" fill="none" stroke="${m}" stroke-width="${w*0.78}" stroke-linecap="round" stroke-linejoin="round" transform="translate(${-w*.05} ${-w*.08})" filter="url(#b2)"/>
<path d="${d}" fill="none" stroke="${l}" stroke-width="${w*0.4}" stroke-linecap="round" stroke-linejoin="round" transform="translate(${-w*.12} ${-w*.18})" filter="url(#b4)" opacity=".9"/>
<path d="${d}" fill="none" stroke="#fff" stroke-width="${w*0.12}" stroke-linecap="round" stroke-linejoin="round" transform="translate(${-w*.16} ${-w*.24})" filter="url(#b2)" opacity="${o.spec??.7}"/>`;}
const ground=(cx,cy,rx,ry,o=.4)=>`<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="${ry}" fill="#000" opacity="${o}" filter="url(#b16)"/>`;
const spark=(x,y,r)=>vol(`M${x} ${y-r}C${x+r*.12} ${y-r*.12} ${x+r*.12} ${y-r*.12} ${x+r} ${y}C${x+r*.12} ${y+r*.12} ${x+r*.12} ${y+r*.12} ${x} ${y+r}C${x-r*.12} ${y+r*.12} ${x-r*.12} ${y+r*.12} ${x-r} ${y}C${x-r*.12} ${y-r*.12} ${x-r*.12} ${y-r*.12} ${x} ${y-r}Z`,{c:['#FFF1A6','#FFB21E','#D97A0A'],sh:r/90,ho:.7});
const badge=(x,y,h,t)=>{const w=t.length*h*0.5+h*0.6;return `<rect x="${x-w/2+4}" y="${y-h/2+10}" width="${w}" height="${h}" rx="${h/2}" fill="#000" opacity=".35" filter="url(#b6)"/>`+vol(rr(x-w/2,y-h/2,w,h,h/2),{c:['#FFE27A','#F29A12','#B8600A'],sh:h/150,hx:.3,hy:.1,hr:.7,ho:.7})+`<text x="${x}" y="${y+h*0.24}" text-anchor="middle" font-family="FR" font-weight="700" font-size="${h*0.68}" fill="#fff" stroke="#A85808" stroke-width="${h*0.08}" paint-order="stroke" stroke-linejoin="round">${t}</text>`};
const GOLD=['#FFE27A','#F5A623','#B8600A'];
const I={};
// Creative: grass block + hammer
I.creative=ground(250,450,170,30)+
vol('M256 120L410 196L256 272L102 196Z',{c:['#9BEA6A','#4FB83C','#2F7A2A'],sh:.7,ang:0,hy:.3})+
vol('M102 196L256 272V430L102 354Z',{c:['#C98A52','#8A5530','#4A2A18'],sh:.8,ang:.6,inner:`<path d="M102 196L256 272V312Q238 330 222 306Q206 326 190 296Q172 312 160 282Q142 296 132 266Q118 274 102 252Z" fill="#5BBE45"/><path d="M102 252Q118 274 132 266Q142 296 160 282Q172 312 190 296Q206 326 222 306Q238 330 256 312" fill="none" stroke="#2F7A2A" stroke-width="8" opacity=".5"/>`})+
vol('M410 196L256 272V430L410 354Z',{c:['#A86F40','#6E4428','#3A2214'],sh:.8,ang:-.2,inner:`<path d="M410 196L256 272V312Q274 330 290 306Q306 326 322 296Q340 312 352 282Q370 296 380 266Q394 274 410 252Z" fill="#46A238"/>`})+
`<g transform="translate(366 300) rotate(36)">`+vol(rr(-18,-20,36,220,18),{c:['#C98A52','#7A4A28','#3A2214'],sh:.5})+vol(rr(-92,-112,184,92,26),{c:['#E8EEF4','#9AA8B8','#4E5A6A'],sh:.7,sp:[-40,-90,40,9]})+`</g>`+spark(118,104,46)+spark(420,120,30)+spark(80,250,20);
// Death beacon
I.beacon=`<rect x="186" y="-10" width="140" height="330" fill="url(#beam)" filter="url(#b16)"/><rect x="236" y="-10" width="40" height="300" fill="url(#beam2)" filter="url(#b3)"/>`+ground(256,452,180,26)+
vol('M112 446Q120 382 256 378Q392 382 400 446Z',{c:['#8FE266','#3E9E3A','#1E5A22'],sh:.6,hy:.1})+
vol('M164 422V240A92 92 0 0 1 348 240V422Z',{c:['#C9D2E0','#7E899E','#3E465A'],sh:1.1,hx:.3,hy:.18,inner:`<g opacity=".85"><path d="M240 214h32v44h40v32h-40v86h-32v-86h-40v-32h40z" fill="#5E687E" transform="translate(0 6)"/><path d="M240 214h32v44h40v32h-40v86h-32v-86h-40v-32h40z" fill="#E6EBF2" opacity=".55" transform="translate(3 9)"/><path d="M242 218h28v44h40v26h-40v86h-28v-86h-40v-26h40z" fill="#727D93" transform="translate(0 6)"/></g>`,sp:[214,186,34,10,-38]})+
`<path d="M150 432q14-40 26-6q8-30 20 2M330 434q10-34 22-4q10-28 22 4" fill="#4FB83C" opacity=".95"/>`+spark(150,120,28)+spark(380,96,22)+spark(400,270,14);
// Infinite worlds
I.worlds=ground(256,456,150,24)+vol(circ(256,228,160),{c:['#7FD0FF','#2F7FE0','#123E8C'],sh:1.4,ang:.4,hx:.3,hy:.25,hr:.6,
inner:`<path d="M150 140q46-46 104-22 34 16 22 50-16 34-70 30-58 4-56-58zM302 232q46-34 92 0 34 34 0 80-46 46-92 12-34-46 0-92zM160 290q36-12 46 22t-34 34q-36-12-12-56z" fill="url(#land)"/>`,sp:[180,130,40,14,-35]})+
`<g transform="translate(256 392)">${tube('M0 0C-44 -52 -122 -52 -122 0S-44 52 0 0 44 -52 122 0 44 52 0 0',['#FFF3B0','#F5A623','#A8580A'],46)}</g>`+spark(92,100,30)+spark(430,86,22);
// DNA
const hel=(()=>{const f=y=>Math.sin(y*0.021+0.5),g=y=>Math.cos(y*0.021+0.5);let back='',front='',r='';
const seg=(sgn,isFront)=>{let s='',cur=[];for(let y=64;y<=448;y+=4){const ok=(g(y)*sgn>0)===isFront;if(ok)cur.push(`${256+sgn*100*f(y)} ${y}`);else if(cur.length){s+='M'+cur.join('L');cur=[];}}if(cur.length)s+='M'+cur.join('L');return s};
for(let y=92;y<=420;y+=34){const s=f(y);if(Math.abs(s)<.28)continue;const a=256+100*s,b=256-100*s,m=(a+b)/2;r+=tube(`M${a} ${y}L${m} ${y}`,['#FFD0E4','#FF5E9E','#B21E5C'],20)+tube(`M${m} ${y}L${b} ${y}`,['#CFF6FF','#3FC4F0','#16709E'],20);}
return tube(seg(1,false),['#B9A0F0','#6A44C0','#2E1670'],42)+tube(seg(-1,false),['#B9A0F0','#6A44C0','#2E1670'],42)+r+tube(seg(1,true),['#E4D6FF','#9D6BFF','#4A24A8'],42)+tube(seg(-1,true),['#E4D6FF','#9D6BFF','#4A24A8'],42)})();
I.dna=ground(256,462,120,20)+hel+badge(378,110,104,'x2');
// Book
I.book=ground(256,458,170,24)+
vol('M146 104L384 88L398 424L160 440Z',{c:['#5B33B0','#3A1C80','#1E0C4A'],sh:.6})+
vol('M156 418L398 402L402 432L162 450Z',{c:['#FFF8E6','#E8D6AE','#9A8058'],sh:.3,inner:`<path d="M164 430L400 414M166 440L400 424" stroke="#CDB68A" stroke-width="3"/>`})+
vol('M124 96L370 78L386 410L140 428Z',{c:['#B98CFF','#7A44E0','#3A1890'],sh:1.1,ang:.5,sp:[170,120,46,8,-6]})+
vol('M106 100L146 96L162 432L122 438Z',{c:['#8A5AE8','#5A2EB8','#2A1066'],sh:.5})+
vol('M370 78V134L318 82Z',{c:GOLD.slice(0,1).concat(GOLD.slice(1)),sh:.3})+vol('M386 410L384 356L332 414Z',{c:GOLD,sh:.3})+
vol(circ(256,252,76),{c:GOLD,sh:.6,inner:`<circle cx="256" cy="252" r="58" fill="#4A22A8"/><circle cx="256" cy="252" r="58" fill="none" stroke="#2A0E70" stroke-width="10" filter="url(#b3)"/>`})+
tube('M232 210C232 240 280 240 280 252S232 264 232 294',['#FFF3B0','#F5A623','#A8580A'],14)+tube('M280 210C280 240 232 240 232 252S280 264 280 294',['#FFD0E4','#FF5E9E','#B21E5C'],14)+
vol('M304 424h36v66l-18-14-18 14z',{c:['#FF7A6E','#D8323A','#7A1020'],sh:.3})+spark(420,146,30)+spark(76,300,18);
// Auto spin: glass orb + arrows
const arc=(a0,a1,r)=>{const P=a=>[256+r*Math.cos(a*Math.PI/180),250+r*Math.sin(a*Math.PI/180)];const [x0,y0]=P(a0),[x1,y1]=P(a1);const t=a1*Math.PI/180,tx=-Math.sin(t),ty=Math.cos(t),nx=Math.cos(t),ny=Math.sin(t);
return tube(`M${x0} ${y0}A${r} ${r} 0 0 1 ${x1} ${y1}`,['#FFFFFF','#E8F2FF','#8AA4C8'],32)+vol(`M${x1+tx*50} ${y1+ty*50}L${x1+nx*44-tx*4} ${y1+ny*44-ty*4}L${x1-nx*44-tx*4} ${y1-ny*44-ty*4}Z`,{c:['#FFFFFF','#DDE8F6','#8AA4C8'],sh:.4})};
I.spin=ground(256,458,140,22)+arc(195,295,200)+arc(15,115,200)+
vol(rr(176,370,160,62,22),{c:['#FFE27A','#E08A1E','#8A4A08'],sh:.5})+
vol(circ(256,250,136),{c:['#D8C2FF','#7A44E0','#2A0E70'],sh:1.3,ang:.3,hx:.3,hy:.22,hr:.55,ho:.6,inner:`<circle cx="270" cy="270" r="70" fill="#FF8FD0" opacity=".5" filter="url(#b16)"/>`,sp:[200,170,44,16,-35]})+spark(290,220,40)+spark(222,300,22)+spark(96,96,26)+spark(426,420,20);
// Luck
const leaf=r=>`<g transform="rotate(${r} 256 236) translate(0 -14) translate(256 236) scale(.84) translate(-256 -236)">`+vol('M256 228C210 190 140 160 140 104C140 60 192 44 224 74Q246 94 256 118Q266 94 288 74C320 44 372 60 372 104C372 160 302 190 256 228Z',{c:['#8FF07A','#38B84A','#14602A'],sh:.8,hx:.35,hy:.3,inner:'<path d="M256 220V126" stroke="#1E7A30" stroke-width="7" stroke-linecap="round" opacity=".55" filter="url(#b2)"/>'})+`</g>`;
I.luck=ground(250,462,120,20)+tube('M262 250C266 330 300 390 330 446',['#9CF080','#38B84A','#14602A'],28)+leaf(0)+leaf(90)+leaf(180)+leaf(270)+vol(circ(256,236,20),{c:['#5FD15A','#2A8A3A','#14502A'],sh:.3})+`<ellipse cx="190" cy="104" rx="30" ry="10" transform="rotate(-40 190 104)" fill="#fff" opacity=".7" filter="url(#b3)"/>`+badge(382,392,104,'2x')+spark(92,96,26);
// Starter kit
I.kit=ground(256,458,190,26)+
`<g transform="translate(170 150) rotate(-26)">`+vol(rr(-16,-60,32,250,16),{c:['#C98A52','#7A4A28','#3A2214'],sh:.4})+vol('M-12 -64Q-110 -80 -120 10Q-70 -24 -12 -16Z',{c:['#FF8A7A','#E0403A','#7A1020'],sh:.4,sp:[-60,-50,20,6,-10]})+`</g>`+
`<g transform="translate(338 150) rotate(24)">`+vol(rr(-16,-70,32,250,16),{c:['#C98A52','#7A4A28','#3A2214'],sh:.4})+vol('M-130 -40Q0 -150 130 -40L112 -14Q0 -110 -112 -14Z',{c:['#E8EEF4','#9AA8B8','#4E5A6A'],sh:.4})+`</g>`+
vol(rr(80,228,352,206,30),{c:['#FF7A8A','#E0304A','#7A0E24'],sh:1.1,ang:.1,hy:.05,inner:`<rect x="80" y="292" width="352" height="20" fill="#9A1430" opacity=".6"/><rect x="140" y="350" width="232" height="14" rx="7" fill="#FFD0D8" opacity=".9"/><rect x="140" y="380" width="232" height="14" rx="7" fill="#FFD0D8" opacity=".9"/>`,sp:[150,248,60,9]})+
`<path d="M206 228V196a20 20 0 0 1 20-20h60a20 20 0 0 1 20 20v32" fill="none" stroke="#5A4A6A" stroke-width="20" stroke-linecap="round"/>`+
vol(rr(150,284,48,36,10),{c:['#E8EEF4','#9AA8B8','#4E5A6A'],sh:.3})+vol(rr(314,284,48,36,10),{c:['#E8EEF4','#9AA8B8','#4E5A6A'],sh:.3})+spark(430,120,28);
const defs=`<defs>${[2,3,4,6,16].map(s=>`<filter id="b${s}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${s}"/></filter>`).join('')}
<linearGradient id="beam" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFE9A0" stop-opacity="0"/><stop offset="1" stop-color="#FFD25A" stop-opacity=".95"/></linearGradient>
<linearGradient id="beam2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFBE6" stop-opacity="0"/><stop offset="1" stop-color="#FFFBE6"/></linearGradient>
<linearGradient id="land" x1="0" y1="0" x2=".3" y2="1"><stop offset="0" stop-color="#A8F07A"/><stop offset="1" stop-color="#2F9A3A"/></linearGradient></defs>`;
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512}});
for(const [n,body] of Object.entries(I)){await p.setContent(`<html><head><style>@font-face{font-family:FR;font-weight:700;src:url(${FONT})}body{margin:0;background:transparent}</style></head><body><svg width="512" height="512" viewBox="0 0 512 512">${defs}<g transform="translate(256 256) scale(.92) translate(-256 -256)">${body}</g></svg></body></html>`);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(120);await p.screenshot({path:n+'.png',omitBackground:true});}
await b.close();})();
