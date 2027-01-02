const fs=require('fs'),{chromium}=require('playwright');const S='/tmp/claude-0/s/616169558719/scratchpad/spin/';const b=(f,m)=>`data:${m};base64,${fs.readFileSync(f).toString('base64')}`;
const F=b('/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf','font/ttf'),SH=b(S+'sharp.jpg','image/jpeg'),BK=b('/home/user/ggg/the-horizon/design/gift/back.png','image/png');
const I=k=>b(S+'ic/'+k+'.png','image/png');const Y='#E9B949',C='#EDE8DC',D='#1B1A14',G='#9CCB86';
const K=['snap_reflex','quick_recovery','deep_breath','power_swim','night_eye','iron_lunge','primal_cry','adrenaline_surge'];const IC={};K.concat(['plus']).forEach(k=>IC[k]=I(k));
const P=[[1,25],[5,99],[10,179],[25,399],[50,699],[100,1199]];const sv=p=>Math.round((1-p[1]/(p[0]*25))*100);
const css=`@font-face{font-family:PH;src:url(${F})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${C};width:1040px;padding:20px}
.cap{font-size:25px;line-height:30px;margin:0 0 8px 2px}.cap b{font-weight:400;color:${Y};margin-right:9px}.v{position:relative;width:1000px;height:562px;overflow:hidden;border-radius:12px;margin-bottom:22px}.s{position:absolute;left:0;top:0;width:1280px;height:720px;transform-origin:0 0;transform:scale(.78125)}
.a,.t{position:absolute}.t{white-space:nowrap}.m{position:absolute;white-space:nowrap;transform:translateX(-50%);text-align:center}
.p{position:absolute;background:rgba(16,21,19,.68);border-radius:14px;overflow:hidden}.r{position:absolute;background:rgba(255,255,255,.06);border-radius:10px;overflow:hidden}
.on:before{content:'';position:absolute;inset:0;background:linear-gradient(0deg,rgba(237,232,220,.34),rgba(237,232,220,0) 75%)}
.btn{position:absolute;border-radius:10px;display:flex;align-items:center;justify-content:center;background:${Y};color:${D}}
.ball{position:absolute;border-radius:50%;background:linear-gradient(135deg,#F3DC96,#E9B949 48%,#B07E10);box-shadow:0 0 46px rgba(233,185,73,.4);color:${D}}`;
const t=(x,y,s,str,o='')=>`<div class="t" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;${o}">${str}</div>`;
const m=(x,y,s,str,o='')=>`<div class="m" style="left:${x}px;top:${y}px;font-size:${s}px;line-height:${s}px;${o}">${str}</div>`;
const ic=(k,x,y,d,col,op=1)=>`<div class="a" style="left:${x-d/2}px;top:${y-d/2}px;width:${d}px;height:${d}px;opacity:${op};background:${col};-webkit-mask:url(${IC[k]}) center/contain no-repeat;mask:url(${IC[k]}) center/contain no-repeat"></div>`;
const ring=(cx)=>`<svg class="a" style="left:0;top:0" width="1280" height="720"><ellipse cx="${cx}" cy="330" rx="296" ry="176" fill="none" stroke="${C}" stroke-opacity=".2" stroke-width="2" stroke-dasharray="7 9"/></svg>`;
const wheel=(cx,op=.75)=>ring(cx)+K.map((k,i)=>{const a=-Math.PI/2+i*Math.PI/4;return ic(k,cx+296*Math.cos(a),330+176*Math.sin(a),62,C,op)}).join('');
const scene=(dim,body)=>`<div class="v"><div class="s"><div class="a" style="inset:0;background:url(${SH}) center/cover"></div><div class="a" style="inset:0;background:rgba(6,9,8,${dim})"></div>${t(40,88,72,'Genetics')}<div class="t" style="right:62px;top:8px;font-size:28px;line-height:36px"><span style="color:${Y}">25</span> spins</div>${ic('plus',1240,26,30,Y)}<div class="p" style="left:13px;top:649px;width:160px;height:48px;border-radius:11px;border:1px solid rgba(237,232,220,.16)"><img src="${BK}" class="a" style="left:13px;top:11px;width:26px">${t(46,12,22,'Back')}</div>${body}</div></div>`;

const cx=640,cy=350,RX=338,RY=214,A=[152,200,248,292,340,388],R=[86,94,102,110,120,134];
const at=d=>[cx+RX*Math.cos(d*Math.PI/180),cy+RY*Math.sin(d*Math.PI/180)];
const path=(d0,d1)=>{let o='';for(let d=d0;d<=d1;d+=2){const q=at(d);o+=(o?'L':'M')+q[0].toFixed(1)+' '+q[1].toFixed(1)}return o};
const shop=(sel)=>{const p=P[sel],n=p[0];let o=`<svg class="a" style="left:0;top:0" width="1280" height="720" fill="none" stroke-linecap="round"><path d="${path(A[0],A[5])}" stroke="${C}" stroke-opacity=".16" stroke-width="5"/>${sel?`<path d="${path(A[0],A[sel])}" stroke="${Y}" stroke-width="5"/>`:''}</svg>`;
P.forEach((q,i)=>{const [x,y]=at(A[i]),d=R[i],on=i==sel,f=Math.round(d*.44),save=sv(q)>0;
o+=`<div class="a" style="left:${x-d/2}px;top:${y-d/2}px;width:${d}px;height:${d}px;border-radius:50%;background:rgb(22,27,24);overflow:hidden">${on?`<div class="a" style="inset:0;background:linear-gradient(0deg,rgba(237,232,220,.42),rgba(237,232,220,0) 78%)"></div>`:''}</div>`;
o+=m(x,y-f*.5-(save?f*.2:f*.22),f,q[0],on?`color:${Y}`:'')+m(x,y+f*.36,Math.round(d*.17),save?'Save '+sv(q)+'%':'spin',save?`color:${G}`:'opacity:.6');
const tag=i==5?'BEST VALUE':i==2?'POPULAR':'';if(tag)o+=`<div class="m" style="left:${x}px;top:${y+(i==5?d/2+9:-d/2-29)}px;font-size:15px;line-height:21px;height:21px;padding:0 10px;border-radius:6px;background:rgb(22,27,24);color:${Y}">${tag}</div>`});
o+=`<div class="ball" style="left:${cx-122}px;top:${cy-122}px;width:244px;height:244px"></div>`+m(cx,cy-92,92,n,`color:${D}`)+m(cx,cy-2,27,n==1?'spin':'spins',`color:${D}`)+`<div class="m" style="left:${cx}px;top:${cy+36}px;height:46px;line-height:46px;font-size:27px;padding:0 20px;border-radius:12px;background:${D};color:${Y}">Buy R$ ${p[1]}</div>`;
if(n>1)o+=m(cx,cy+146,23,`<span style="opacity:.5;text-decoration:line-through">R$ ${n*25}</span>&nbsp; <span style="color:${G}">Save ${sv(p)}%</span>`);
o+=`<div class="m" style="left:${cx}px;top:656px;font-size:23px;line-height:23px"><span style="opacity:.6">You have 25, after this</span> <span style="color:${Y}">${25+n} spins</span></div>`;return o};
const sc=(b)=>scene(.7,b).replace('>Genetics<','>Get spins<');
const html=`<!doctype html><meta charset=utf-8><style>${css}</style><div class="cap"><b>1</b>Opens with the best deal picked</div>${sc(shop(5))}<div class="cap"><b>2</b>Tap another amount: the gold line and the ball change</div>${sc(shop(2))}`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:1040,height:600},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);await p.screenshot({path:S+'wheel_v2.png',fullPage:true});await br.close()})();
