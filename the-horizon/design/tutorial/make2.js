// round 2: better spot + size for Uncle Stone (A B C), and three new ways to lead to the plant instead of footprints (1 2 3)
const src=require('fs').readFileSync(__dirname+'/make.js','utf8');eval(src.slice(0,src.indexOf('// ---- 1 Uncle Stone')).replace(/\bconst\b/g,'var').replace(/\blet\b/g,'var'));
const HEAD=u(T+'head.png'),DUSK=u(T+'bg_dusk.png'),OBJ=u('/home/user/ggg/the-horizon/design/level/hud_plate.png'),DAY=u(T+'bg_day.png');
const bg=b=>`<img class="a" src="${b}">`,head=(x,y,w)=>`<img class="t" style="left:${x}px;top:${y}px;width:${w}px;filter:brightness(1.3) drop-shadow(0 1px 2px rgba(0,0,0,.45))" src="${HEAD}">`;
// A top middle, head + words centred as one block
const A=bg(OBJ)+head(311,72,70)+tx(392,96,15,'Uncle Stone',{l:1,c:Y})+tx(392,119,24,'Pull plants. Make rope.',{l:1});
// B one block with the task, on the left, starts in line with the health icons
const dots=[0,1,2].map(i=>{const x=133+i*30,y=205;return pen([[x,y+.5],[x+8,y-.6],[x+16,y+.4],[x+24,y-.4]],4.2,i<1?Y:'rgba(237,232,220,.38)',.75)}).join('');
const B=bg(DUSK)+head(55,143,72)+tx(133,159,14,'Uncle Stone',{l:1,c:Y})+tx(133,181,21,'Pull plants',{l:1})+svg(dots)+tx(227,205,15,'1/3',{l:1});
// C big, looks up from the bottom edge between health and hotbar, words start on the hotbar edge
const C=bg(OBJ)+head(198,300,108)+tx(309,293,15,'Uncle Stone',{l:1,c:Y})+tx(309,316,23,'Pull plants. Make rope.',{l:1});
// ---- the way to the plant
const H=146,EYE=4.5,FL=250,CX=396,p3=(X,h,Z)=>[CX+FL*X/Z,H+FL*(EYE-h)/Z],way=Z=>-.05+.0042*Z*Z;
const mark=svg(arrow([448,108],[452,121],[444,140],3,Y,11),'filter:drop-shadow(0 1px 1px rgba(0,0,0,.35))')+tx(446,90,22,'Pull this plant');
// 1 painted line on the ground
let ln='';for(let i=0;i<10;i++){const z0=7.2+i*3.1,z1=z0+2.15,L=[],Q=[];for(let k=0;k<=10;k++){const z=z0+(z1-z0)*k/10,w=.125*Math.pow(Math.sin(Math.PI*(.12+.76*k/10)),.45)*(1+R()*.18);L.push(p3(way(z)-w,0,z));Q.unshift(p3(way(z)+w,0,z))}ln+=`<path d="M${[...L,...Q].map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')}Z" fill="${Y}" fill-opacity="${(.95-.02*i).toFixed(2)}"/>`}
const W1=bg(DAY)+svg(`<defs><filter id="rg" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".22" numOctaves="2" seed="4"/><feDisplacementMap in="SourceGraphic" scale="2.6" xChannelSelector="R" yChannelSelector="G"/></filter></defs><g filter="url(#rg)">${ln}</g>`)+mark;
// 2 the plant itself glows
const F=[[178,486],[240,470],[300,478],[232,428],[238,410],[330,428],[302,326],[356,334],[404,344],[416,262],[438,222],[500,216],[560,206],[640,232],[752,198],[794,216],[784,262],[734,300],[796,374],[706,336],[654,398],[584,420],[706,438],[644,490],[716,530],[560,522],[470,538],[380,532],[276,574],[286,546],[346,516],[262,496]].map(([x,y])=>[(x/6+800)/2,(y/6+250)/2]),FP='M'+F.map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')+'Z';
const W2=bg(DAY)+svg(`<defs><filter id="gl" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="3.4"/></filter></defs><path d="${FP}" fill="#FFE9A8" stroke="#FFE9A8" stroke-width="7" stroke-linejoin="round" filter="url(#gl)" opacity=".95"/><svg x="${(800+178/6)/2-4}" y="${(250+198/6)/2-4}" width="64" height="44"></svg>`)
 +`<div class="a" style="background:url(${DAY}) 0 0/896px 414px;clip-path:path('${FP}');filter:brightness(1.25) saturate(1.1)"></div>`+svg(`<path d="${FP}" fill="none" stroke="#FFF3CF" stroke-width="1.700" stroke-linejoin="round"/>`)+mark;
// 3 wind with leaves
let wd='',lv='';const G=['#7FA64B','#B4C25E','#5E8F42','#D0B550'];
const air=(ox,h,am,ph)=>t=>{const Z=4.6*Math.pow(37/4.6,t),c=1-Math.pow(t,2.2);return [...p3(way(Z)+ox*c+am*c*Math.sin(t*5+ph),h*(.3+.7*c)+.22*c*Math.sin(t*6+ph*2)+.15,Z),Z]};
// thin gusts, each one only a part of the way, all run together at the plant
[[-2.9,.5,.5,.3,.02,.40],[-2.3,1.3,.6,1.1,.16,.60],[-1.75,.35,.45,2.0,.00,.34],[-1.3,1.7,.6,.2,.26,.74],[-.95,.8,.5,3.0,.08,.50],[-.5,1.5,.5,4.0,.36,.86],[-.2,.45,.4,1.6,.14,.55],[.15,1.0,.4,.8,.42,.92],[-2.0,.8,.6,3.6,.44,.90],[.35,1.9,.4,2.6,.22,.62]].forEach(([ox,h,am,ph,t0,t1])=>{const f=air(ox,h,am,ph),N=60,L=[],Q=[];for(let i=0;i<=N;i++){const t=t0+(t1-t0)*i/N,a=f(t),b=f(t+.004),d=Math.hypot(b[0]-a[0],b[1]-a[1])||1,w=(4.6/a[2]+.22)*Math.sin(Math.PI*i/N)**.8;L.push([a[0]-(b[1]-a[1])/d*w,a[1]+(b[0]-a[0])/d*w]);Q.unshift([a[0]+(b[1]-a[1])/d*w,a[1]-(b[0]-a[0])/d*w])}
 wd+=`<path d="M${[...L,...Q].map(p=>p.map(v=>v.toFixed(2)).join(' ')).join('L')}Z" fill="#fff" fill-opacity=".72"/>`});
[[-2.4,.9,.12],[-1.5,1.4,.20],[-.6,.7,.17],[-2.0,1.5,.34],[-.2,1.6,.30],[-1.1,.5,.40],[-1.5,1.2,.52],[-.4,.9,.50],[-.9,1.5,.64],[-.1,.6,.70],[-.8,.7,.80],[.1,1.2,.84]].forEach(([ox,h,t],k)=>{const p=air(ox,h,.4,k)(t),s=40/p[2]+1.5;lv+=`<g transform="translate(${p[0].toFixed(1)} ${p[1].toFixed(1)}) rotate(${(-75+R()*110)|0}) scale(${s.toFixed(2)} ${(s*(.6+.6*Math.abs(R()*2))).toFixed(2)})"><path d="M-1.2 0C-.5-.75 .5-.65 1.2 0C.5 .6-.5 .65-1.2 0Z" fill="${G[k%4]}"/><path d="M-1.6 0L.9 0" stroke="#3E5A2A" stroke-width=".13"/></g>`});
const W3=bg(DAY)+svg(`<g fill="none" style="filter:blur(.35px)">${wd}</g>${lv}`)+mark;
const css=`@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${CR};width:944px;padding:22px 24px 28px}
.h{font-size:46px;line-height:56px;margin:4px 0 6px}.h+.c{margin-top:0}.c{font-size:36px;line-height:44px;margin:20px 0 9px}.c b{font-weight:400;color:${Y};margin-right:14px}.c i{font-style:normal;opacity:.62;font-size:25px;margin-left:12px}.sp{height:2px;background:rgba(237,232,220,.16);margin:34px 0 20px}
.v{position:relative;overflow:hidden;width:896px;border-radius:12px}.in{position:absolute;left:0;width:896px;height:414px}.a{position:absolute;left:0;top:0;width:896px;height:414px}.t{position:absolute;white-space:nowrap;text-shadow:0 1px 3px rgba(0,0,0,.6)}`;
const row=(k,t,d,h,y0=0,hh=414)=>`<div class="c"><b>${k}</b>${t}<i>${d}</i></div><div class="v" style="height:${hh}px"><div class="in" style="top:${-y0}px">${h}</div></div>`;
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:944,height:900},deviceScaleFactor:1.6});
await p.setContent(`<style>${css}</style><div class="h">Uncle Stone</div>${row('A','Top middle','nothing covers him',A)}${row('B','Left, he gives the task','one block instead of two',B)}${row('C','Big, from the bottom','next to the hotbar',C)}<div class="sp"></div><div class="h">The way to the plant</div>${row('1','Painted line','on the ground',W1,60,290)}${row('2','The plant glows','nothing on the ground',W2,60,290)}${row('3','Wind','blows leaves to the plant',W3,60,290)}`);
await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(250);await p.screenshot({path:'tutorial_v2.jpg',type:'jpeg',quality:90,fullPage:true});await b.close()})();
