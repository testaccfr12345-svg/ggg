// the whistle wheel with his 8 orders: everyone / one guard. usage: node wheel.js <out.jpg> <background>
var src=require('fs').readFileSync(__dirname+'/make.js','utf8');eval(src.slice(0,src.indexOf('// ---- A wheel')).replace(/\bconst\b/g,'var').replace(/\blet\b/g,'var'));
I.patrol='<circle cx="6" cy="19" r="2.700"/><path d="M8.700 19h8.800a3.500 3.500 0 0 0 0-7h-11a3.500 3.500 0 0 1 0-7h8.800"/><circle cx="18" cy="5" r="2.700"/>';
I.raft='<path d="M11 2.500v13.500"/><path d="M11 3.500c4.200 1.800 6.700 5 7.200 9.300H11"/><path d="M3.700 16.300h16.600a2.200 2.200 0 0 1 0 4.400H3.700a2.200 2.200 0 0 1 0-4.400Z"/>';
I.peace='<path d="M12 2v9"/><path d="M12 10.500l3 3.700-3 6.800-3-6.800Z"/><path d="M10 8h4M3.500 21h5M15.500 21h5"/>';
const L=[['follow','Follow me'],['go','Go there'],['attack','Attack that'],['patrol','Patrol'],['guard','Guard here'],['stay','Stay'],['peace',"Don't fight"],['raft','Get on raft']];
const cx=448,cy=195,r1=141,r0=54,RM=100,P=(r,a)=>[cx+r*Math.sin(a),cy-r*Math.cos(a)];
function wheel(id,sel,a,b,h){let s='',l='';L.forEach(([n,t],i)=>{const m=i*Math.PI/4,H=Math.PI/8,q=[P(r1,m-H),P(r1,m+H),P(r0,m+H),P(r0,m-H)],d0=P(r0+6,m-H),d1=P(r1-8,m-H),c=P(RM,m);
if(i==sel)s+=`<path d="M${q[0]}A${r1} ${r1} 0 0 1 ${q[1]}L${q[2]}A${r0} ${r0} 0 0 0 ${q[3]}Z" fill="url(#g${id})"/>`;s+=`<path d="M${d0}L${d1}" stroke="rgba(237,232,220,.15)"/>`;
l+=`<div class="t" style="left:${c[0]}px;top:${c[1]-9.5}px;transform:translate(-50%,-50%)">${ic(n,26)}</div>`+tx(c[0],c[1]+15,15,t)});
return `<div class="a full" style="background:rgba(12,11,6,.30)"></div><div class="a" style="left:${cx-r1}px;top:${cy-r1}px;width:${r1*2}px;height:${r1*2}px;border-radius:50%;backdrop-filter:blur(9px);background:rgba(16,21,19,.68)"></div>
<svg class="a full" viewBox="0 0 896 414"><defs><radialGradient id="g${id}" gradientUnits="userSpaceOnUse" cx="${cx}" cy="${cy}" r="${r1}"><stop offset=".5" stop-color="${C}" stop-opacity=".02"/><stop offset="1" stop-color="${C}" stop-opacity=".35"/></radialGradient></defs>${s}</svg>${l}
<div class="a" style="left:${cx-r0}px;top:${cy-r0}px;width:${r0*2}px;height:${r0*2}px;border-radius:50%;background:rgba(8,11,10,.55)"></div>${tx(cx,cy-(h?14:9),24,a)}${tx(cx,cy+(h?8:14),14.5,b,{o:.6})}${h?hp(cx-30,cy+23,60,h):''}${round(W.x,W.y,W.d,'whistle',32,1)}`}
const css=src.slice(src.indexOf('const css=`')+11,src.indexOf('`;',src.indexOf('const css=`'))).replace('${F}',F).replace('${C}',C);
const v=b=>`<div class="v"><img class="a full" src="${BG}">${fix}${dot}${b}</div>`;
const html=`<style>${css}</style><h1>1 &nbsp;Order everyone</h1>${v(wheel('a',4,'Everyone','3 guards'))}<h1>2 &nbsp;Tap the middle: order one guard</h1>${v(wheel('b',2,'Moss','Following',.62))}`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:936,height:600},deviceScaleFactor:1.6});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:process.argv[2],type:'jpeg',quality:93,fullPage:true});await b.close()})();
