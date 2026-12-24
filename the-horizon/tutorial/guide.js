// the final look: real pictures (images/) at the positions the script gives (test.py LAY lines)
const cp=require('child_process'),src=require('fs').readFileSync('/home/user/ggg/the-horizon/design/tutorial/make.js','utf8');eval(src.slice(0,src.indexOf('// ---- 1 Uncle Stone')).replace(/\bconst\b/g,'var').replace(/\blet\b/g,'var'));
const L=JSON.parse(cp.execSync('python3 test.py').toString().split('\n').find(l=>l.startsWith('LAY {"t":"bag"')).slice(4)),I=n=>u(__dirname+'/images/'+n+'.png');
const mark=(cx,cy,w,h,r,ox,oy,rw,rh,sheet=512,c=Y)=>`<div style="position:absolute;left:${cx-w/2}px;top:${cy-h/2}px;width:${w}px;height:${h}px;transform:rotate(${r}deg);background:${c};-webkit-mask:url(${I('marks')}) ${-ox*w/rw}px ${-oy*h/rh}px/${sheet*w/rw}px ${sheet*h/rh}px no-repeat"></div>`;
const bg=b=>`<img class="a" src="${u(T+b+'.png')}">`,[ux,uy]=L.uncle,X=ux-150,Z0=uy-74;
const uncle=`<img style="position:absolute;left:${X+2}px;top:${Z0+1}px;width:72px" src="${I('uncle_stone')}">`+tx(X+85,Z0+21,14,'Uncle Stone',{l:1,c:Y})+tx(X+85,Z0+43,22,'Pull plants. Make rope.',{l:1});

const sayit=t=>{const w=tx(X+85,Z0+21,14,'Uncle Stone',{l:1,c:Y})+tx(X+85,Z0+43,22,t,{l:1});return `<img style="position:absolute;left:${X+2}px;top:${Z0+1}px;width:72px" src="${I('uncle_stone')}">`+w};
const GD=T+'guide/',full=n=>`<img class="a" src="${u(GD+n+'.png')}">`;
const groundRing=`<div style="position:absolute;left:${441-37}px;top:${166.5-9}px;width:74px;height:18px;background:${Y};opacity:.95;-webkit-mask:url(${I('marks')}) 0 0/148px 36px no-repeat"></div>`;
const PNL=[['1','Smoke over the closest one, seen from far away',bg('bg_day')+full('smoke')+sayit('See smoke? Go there.')],
['2','Arrow next to the dot, always turns to the closest one',bg('bg_day')+tx(545,176,22,'Stone')+mark(545,207,42,84,-90,256,0,128,256)+sayit('Need stone. Follow arrow.')],
['3','Big arrow in the sky + painted ring around it',bg("bg_day")+groundRing+full('plant')+mark(445,92,56,112,0,256,0,128,256)+sayit('Big arrow. Go there.')]];
const html=`<style>@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${CR};width:928px;padding:12px 16px 16px}.c{font-size:35px;line-height:46px;margin:10px 0 6px}.c b{font-weight:400;color:${Y};margin-right:14px}.a{position:absolute;left:0;top:0;width:896px;height:414px}.t{position:absolute;white-space:nowrap;text-shadow:0 1px 3px rgba(0,0,0,.6)}</style>`+PNL.map(([n,t,h])=>`<div class="c"><b>${n}</b>${t}</div><div style="position:relative;width:896px;height:414px;overflow:hidden">${h}</div>`).join('');
(async()=>{const {chromium}=require('playwright'),b=await chromium.launch(),p=await b.newPage({viewport:{width:928,height:900},deviceScaleFactor:1.6});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:__dirname+'/../design/tutorial/guide_v1.jpg',type:'jpeg',quality:92,fullPage:true});await b.close()})();
