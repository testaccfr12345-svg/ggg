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

const BL=b(S+'blur.jpg','image/jpeg');const cx=640,cy=356,RX=310,RY=203,A=[126,198,270,342,54],d=134;
const marker=b(S+'ic/marker.png','image/png');
let o=`<svg class="a" style="left:0;top:0" width="1280" height="720"><ellipse cx="${cx}" cy="${cy}" rx="${RX}" ry="${RY}" fill="none" stroke="${C}" stroke-opacity=".28" stroke-width="2" stroke-dasharray="7 9"/></svg>`;
P.slice(0,5).forEach((q,i)=>{const r=A[i]*Math.PI/180,x=cx+RX*Math.cos(r),y=cy+RY*Math.sin(r),l=x-d/2,t0=y-d/2,save=sv(q)>0;
o+=`<div class="a" style="left:${l}px;top:${t0}px;width:${d}px;height:${d}px;border-radius:50%;overflow:hidden;background:url(${BL}) ${-l}px ${-t0}px/1280px 720px"><div class="a" style="inset:0;background:rgba(16,21,19,.6)"></div>${q[0]==10?'<div class="a" style="inset:0;background:linear-gradient(0deg,rgba(237,232,220,.34),rgba(237,232,220,0) 75%)"></div>':''}</div>`;
o+=m(x,y-50,50,q[0])+m(x,y+1,18,save?'Save '+sv(q)+'%':'spin',save?`color:${G}`:'opacity:.65');
o+=`<div class="btn" style="left:${x-48}px;top:${y+31}px;width:96px;height:42px;font-size:23px">R$ ${q[1]}</div>`;
if(q[0]==10)o+=m(x,y-65,0,'')});
o+=`<div class="ball" style="left:${cx-118}px;top:${cy-118}px;width:236px;height:236px"></div>`+m(cx,cy-98,18,'BEST VALUE',`color:${D};opacity:.75`)+m(cx,cy-80,88,100,`color:${D}`)+m(cx,cy+5,24,'spins',`color:${D}`)+`<div class="m" style="left:${cx}px;top:${cy+38}px;height:46px;line-height:46px;font-size:26px;padding:0 20px;border-radius:12px;background:#F6F1E4;color:${D}">R$ 1199</div>`;
o+=m(cx,cy+136,22,`<span style="opacity:.5;text-decoration:line-through">R$ 2500</span>&nbsp; <span style="color:${G}">Save 52%</span>`);
const html=`<!doctype html><meta charset=utf-8><style>${css}</style>${scene(.6,o).replace('>Genetics<','>Get spins<')}`;
(async()=>{const br=await chromium.launch(),p=await br.newPage({viewport:{width:1040,height:602},deviceScaleFactor:2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(500);await p.screenshot({path:S+'wheel_v4b.png'});await br.close()})();
