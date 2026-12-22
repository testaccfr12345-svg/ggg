const fs=require('fs'),{chromium}=require('playwright');
process.chdir(__dirname);
const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const BG=b('bg_hud.png','image/png'),FONT=b('PatrickHand-Regular.ttf','font/ttf'),WOOD=b('items/planks.png','image/png');
const Y='#E9B949',CR='#EDE8DC',INK='#2A2218';
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}
body{background:#14161a;font-family:PH;color:${CR};width:940px;padding:22px}
.t{position:absolute;white-space:nowrap}.sh{text-shadow:0 1px 2.5px rgba(0,0,0,.6),0 0 6px rgba(0,0,0,.28)}
.h{font-size:30px;line-height:34px;margin:0 0 12px 2px}.h b{font-weight:400;color:${Y};margin-right:10px}
.cap{font-size:23px;line-height:28px;margin:0 0 8px 2px}
.game{position:relative;width:896px;height:414px;overflow:hidden;border-radius:10px;background:url(${BG}) 0 0/896px 414px}
.row{display:flex;gap:18px;margin-top:20px}.cell{width:286.6px}
.zoom{position:relative;overflow:hidden;border-radius:10px}.in{position:absolute;left:0;top:0;transform-origin:0 0}svg{display:block;overflow:visible}`;
const tx=(x,y,s,str,o={})=>`<div class="t ${o.sh?'sh':''}" style="${o.r!=null?`right:${o.r}px`:`left:${x}px`};top:${y}px;font-size:${s}px;line-height:${s}px;color:${o.c||CR};opacity:${o.o??1};${o.mid?'transform:translateX(-50%);':''}">${str}</div>`;
const drop=(c,k=1)=>`<svg width="${11*k}" height="${14*k}" viewBox="0 0 11 14"><path d="M5.5 13.2S.8 8.6.8 5.3a4.7 4.7 0 0 1 9.4 0c0 3.3-4.7 7.900-4.7 7.900z" fill="${c}"/><circle cx="5.5" cy="5.2" r="1.7" fill="rgba(0,0,0,.28)"/></svg>`;
function compass(q){const cx=448,top=62,HD=55,Wd=300,sp=83;let h=`<div class="t" style="left:268px;top:48px;width:360px;height:66px;background:radial-gradient(closest-side,rgba(0,0,0,.2),rgba(0,0,0,.12) 55%,transparent)"></div>`;
 for(let a=0;a<360;a+=15){const rel=((a-HD+540)%360)-180;if(Math.abs(rel)>sp/2||Math.abs(rel)<7)continue;const x=cx+rel/sp*Wd,f=Math.max(.15,1-Math.pow(Math.abs(rel)/(sp/2),4)),L={0:'N',90:'E'}[a];
  if(L)h+=tx(x,top+1,20,L,{mid:1,o:f});else if(a%45==0)h+=`<div class="t" style="left:${x}px;top:${top+6}px;width:1.5px;height:10px;background:${CR};opacity:${f*.7}"></div>`;else h+=tx(x,top+5,14,a,{mid:1,o:f*.85})}
 h+=`<div class="t" style="left:${cx-4.5}px;top:${top-3}px;border-left:4.5px solid transparent;border-right:4.5px solid transparent;border-top:6px solid ${Y}"></div>`+tx(cx,top+4,17,HD,{mid:1,c:Y});
 h+=`<div class="t" style="left:336px;top:87px;transform:translateX(-50%);text-align:center;font-size:12px;line-height:12px"><div style="display:flex;justify-content:center;margin-bottom:2px">${drop(Y)}</div>Home</div>`;return h+(q||'')}
let n=0;
function paper(w,h,col,sd,torn,shape){const i='p'+(n++),m=6;
 let pts=[];const r=(k)=>{const v=Math.sin(sd*99+k*12.9898)*43758.5453;return v-Math.floor(v)};
 pts.push(`0,1`,`${w-1},0`,`${w},${h-2}`);
 if(torn){for(let x=w;x>=0;x-=3.2)pts.push(`${x.toFixed(1)},${(h-1-r(x)*3.4-Math.sin(x/17)*1.5).toFixed(1)}`)}else pts.push(`1,${h}`);if(shape)pts=shape;
 return `<svg class="t" style="left:${-m}px;top:${-m}px;filter:drop-shadow(0 2px 3px rgba(0,0,0,.45))" width="${w+2*m}" height="${h+2*m}" viewBox="${-m} ${-m} ${w+2*m} ${h+2*m}"><defs><filter id="${i}" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".018 .026" numOctaves="3" seed="${sd}" result="n"/><feDiffuseLighting in="n" surfaceScale="2.2" lighting-color="#fff" diffuseConstant="1.12" result="l"><feDistantLight azimuth="235" elevation="62"/></feDiffuseLighting><feBlend in="SourceGraphic" in2="l" mode="multiply" result="p"/><feTurbulence type="fractalNoise" baseFrequency=".9 .25" numOctaves="2" seed="${sd+4}" result="g"/><feColorMatrix in="g" values="0 0 0 0 .25 0 0 0 0 .16 0 0 0 0 .07 0 0 0 .5 -.2" result="gg"/><feMerge result="mm"><feMergeNode in="p"/><feMergeNode in="gg"/></feMerge><feComposite in="mm" in2="SourceAlpha" operator="in"/></filter><radialGradient id="${i}g" cx="50%" cy="45%" r="75%"><stop offset=".55" stop-color="#5b3d18" stop-opacity="0"/><stop offset="1" stop-color="#5b3d18" stop-opacity=".34"/></radialGradient></defs><polygon points="${pts.join(' ')}" fill="${col}" filter="url(#${i})"/><polygon points="${pts.join(' ')}" fill="url(#${i}g)"/></svg>`}
const scrib=(x,y,w,c=INK)=>`<svg class="t" style="left:${x}px;top:${y}px" width="${w}" height="7" viewBox="0 0 100 7" preserveAspectRatio="none" fill="none"><path d="M0 4C20 1.500 33 5.500 52 3.200 70 1.500 84 5 100 2.500" stroke="${c}" stroke-width="1.500" vector-effect="non-scaling-stroke" stroke-linecap="round"/></svg>`;
// 1 torn journal page
function note(x,y,cnt,done){return `<div class="t" style="left:${x}px;top:${y}px;width:136px;height:83px;transform:rotate(-2deg)">${paper(136,83,'#E3D5B3',5,true)}
 <svg class="t" style="left:50px;top:-7px" width="36" height="13" viewBox="0 0 36 13"><path d="M1 2.500L35 .5 34 5l1.500 6L2 12.500 3 8z" fill="#cdb98a" fill-opacity=".82"/></svg>
 ${tx(11,11,17,'First steps',{c:INK})}${tx(11,34,13.5,'Collect wood',{c:INK,o:done?.6:1})}${tx(0,34,13.5,cnt+'/5',{c:done?INK:'#9A3B1E',r:12,o:done?.6:1})}${done?scrib(9,37,118):''}
 ${tx(11,54,13.5,done?'Light a fire':'Light a fire',{c:INK,o:done?1:.5})}</div>`}
// 2 tag on a string
function tag(x,y,cnt,done,rot=-3){const w=74,h=94;return `<div class="t" style="left:${x}px;top:${y-30}px;width:${w}px;height:${h+30}px;transform-origin:50% 0;transform:rotate(${rot}deg)">
 <div class="t" style="left:0;top:30px;width:${w}px;height:${h}px;">${paper(w,h,'#D2AB74',11,false,['16,0','58,0.500','74,15','73.500,94','0.500,93.500','0,15'])}</div>
 <svg class="t" style="left:0;top:0;filter:drop-shadow(0 1px 1.500px rgba(0,0,0,.4))" width="${w}" height="50"><circle cx="37" cy="41" r="5.200" fill="#8a6236"/><circle cx="37" cy="41" r="3" fill="#33281a"/><path d="M36 41C33 28 35 14 37 0M38 41C41 28 38 14 37 0" stroke="#E8DCC0" stroke-width="1.400" fill="none"/></svg>
 <div class="t" style="left:20px;top:50px;width:34px;height:34px;opacity:${done?.45:1};background:url(${WOOD}) center/contain no-repeat;filter:drop-shadow(0 1px 1px rgba(0,0,0,.35))"></div>
 ${done?`<svg class="t" style="left:19px;top:50px" width="38" height="34" viewBox="0 0 38 34" fill="none"><path d="M6 18C10 21 13 25 16 30 20 18 26 9 34 3" stroke="#7A2A14" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/></svg>`:''}
 ${tx(37,86,13,'Wood',{c:INK,mid:1})}${tx(37,101,18,cnt+'/5',{c:INK,mid:1})}</div>`}
// 3 marker in the world + line under the compass
const mark=(cnt,dist)=>`<div class="t" style="left:664px;top:62px;transform:translateX(-50%);text-align:center" ><div style="display:flex;justify-content:center;filter:drop-shadow(0 1px 2px rgba(0,0,0,.5))"><svg width="16" height="16" viewBox="0 0 16 16"><path d="M8 1L15 8 8 15 1 8z" fill="${Y}" stroke="rgba(0,0,0,.35)"/></svg></div><div class="sh" style="font-size:12px;line-height:14px;margin-top:2px">${dist}</div></div>`;
const goal=(cnt,done)=>`<div class="t sh" style="left:448px;top:${118}px;transform:translateX(-50%);font-size:17px;line-height:18px;">${done?`<span style="color:${Y}">Wood collected</span>`:`Collect wood <span style="color:${Y};margin-left:5px">${cnt}/5</span>`}</div>`;
const qp=`<div class="t" style="left:563px;top:88px;transform:translateX(-50%)"><svg width="12" height="12" viewBox="0 0 16 16"><path d="M8 1L15 8 8 15 1 8z" fill="${Y}"/></svg></div>`;
const view=(t,inner,z,bx,by,h)=>`<div class="cell"><div class="cap">${t}</div><div class="zoom" style="height:${h}px;background:url(${BG}) ${-bx*z}px ${-by*z}px/${896*z}px ${414*z}px"><div class="in" style="transform:scale(${z}) translate(${-bx}px,${-by}px)">${inner}</div></div></div>`;
const O=[
 ['1','Page from a journal',compass()+note(58,152,2),[['Now',note(58,152,2)],['Pick up wood',note(58,152,3)],['Done, crossed out',note(58,152,5,1)]],1.85,49,138,205],
 ['2','Tag on a string',compass()+tag(62,98,2),[['Now',tag(62,98,2)],['Pick up wood, it swings',tag(62,98,3,0,7)],['Done',tag(62,98,5,1)]],1.85,22,62,265],
 ['3','Marker in the world',compass(qp)+goal(2)+mark(2,'40m'),[['Now',goal(2)],['Pick up wood',goal(3)],['Done',goal(5,1)]],1.85,371,95,120],
];
(async()=>{const br=await chromium.launch();for(const o of O){const p=await br.newPage({viewport:{width:940,height:600},deviceScaleFactor:2});
 await p.setContent(`<!doctype html><meta charset=utf-8><style>${css}</style><div class="h"><b>${o[0]}</b>${o[1]}</div><div class="game">${o[2]}</div><div class="row">${o[3].map(v=>view(v[0],v[1],o[4],o[5],o[6],o[7])).join('')}</div>`);
 await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:`new_${o[0]}.png`,fullPage:true});await p.close()}await br.close()})();
