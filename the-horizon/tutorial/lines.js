// the final look: real pictures (images/) at the positions the script gives (test.py LAY lines)
const cp=require('child_process'),src=require('fs').readFileSync('/home/user/ggg/the-horizon/design/tutorial/make.js','utf8');eval(src.slice(0,src.indexOf('// ---- 1 Uncle Stone')).replace(/\bconst\b/g,'var').replace(/\blet\b/g,'var'));
const L=JSON.parse(cp.execSync('python3 test.py').toString().split('\n').find(l=>l.startsWith('LAY {"t":"bag"')).slice(4)),I=n=>u(__dirname+'/images/'+n+'.png');
const mark=(cx,cy,w,h,r,ox,oy,rw,rh,sheet=512,c=Y)=>`<div style="position:absolute;left:${cx-w/2}px;top:${cy-h/2}px;width:${w}px;height:${h}px;transform:rotate(${r}deg);background:${c};-webkit-mask:url(${I('marks')}) ${-ox*w/rw}px ${-oy*h/rh}px/${sheet*w/rw}px ${sheet*h/rh}px no-repeat"></div>`;
const bg=b=>`<img class="a" src="${u(T+b+'.png')}">`,[ux,uy]=L.uncle,X=ux-150,Z0=uy-74;
const uncle=`<img style="position:absolute;left:${X+2}px;top:${Z0+1}px;width:72px" src="${I('uncle_stone')}">`+tx(X+85,Z0+21,14,'Uncle Stone',{l:1,c:Y})+tx(X+85,Z0+43,22,'Pull plants. Make rope.',{l:1});
// painted line: the picture lies on the ground (perspective)
const H=146,EYE=4.5,FL=250,CX=396,p3=(X,Z)=>[CX+FL*X/Z,H+FL*EYE/Z],way=Z=>-.05+.0042*Z*Z;
const solve=(A,b)=>{const n=8;for(let i=0;i<n;i++){let m=i;for(let r=i+1;r<n;r++)if(Math.abs(A[r][i])>Math.abs(A[m][i]))m=r;[A[i],A[m]]=[A[m],A[i]];[b[i],b[m]]=[b[m],b[i]];for(let r=0;r<n;r++)if(r!=i){const f=A[r][i]/A[i][i];for(let c=i;c<n;c++)A[r][c]-=f*A[i][c];b[r]-=f*b[i]}}return b.map((v,i)=>v/A[i][i])};
const quad=(w,h,P)=>{const S=[[0,0],[w,0],[w,h],[0,h]],A=[],b=[];S.forEach(([x,y],i)=>{const [X,Y]=P[i];A.push([x,y,1,0,0,0,-x*X,-y*X]);b.push(X);A.push([0,0,0,x,y,1,-x*Y,-y*Y]);b.push(Y)});const q=solve(A,b);return `matrix3d(${[q[0],q[3],0,q[6],q[1],q[4],0,q[7],0,0,1,0,q[2],q[5],0,1].join(',')})`};

const TX=6.3,TZ=39,LEN=Math.hypot(TX,TZ),dir=[TX/LEN,TZ/LEN],rt=[TZ/LEN,-TX/LEN],reach=Math.min(LEN*.07,3.5);
const pt=(sh,s)=>{const t=Math.min(1,Math.max(0,s/LEN)),o=reach*(sh[0]*Math.sin(t*Math.PI)+sh[1]*.5*Math.sin(t*Math.PI*2));return [dir[0]*s+rt[0]*o,dir[1]*s+rt[1]*o]};
const line=sh=>{let r='';for(let s=9;s+2.26<LEN-1.5;s+=3.1){const A=pt(sh,s),B=pt(sh,s+2.26),d=Math.hypot(B[0]-A[0],B[1]-A[1]),nx=(B[1]-A[1])/d*.175,nz=-(B[0]-A[0])/d*.175;
r+=`<div style="position:absolute;left:0;top:0;width:64px;height:256px;transform-origin:0 0;transform:${quad(64,256,[p3(B[0]-nx,B[1]-nz),p3(B[0]+nx,B[1]+nz),p3(A[0]+nx,A[1]+nz),p3(A[0]-nx,A[1]-nz)])};opacity:.95;background:${Y};-webkit-mask:url(${I('line')}) 0 0/64px 256px"></div>`}return r};
const shapes=[['1  bends left',[-.85,-.1]],['2  small wave',[.25,.9]],['3  almost straight',[.08,.08]],['4  bends right',[.85,.1]]];
const cut=c=>`<div style="position:absolute;inset:0;clip-path:${c}">${bg('bg_day')}</div>`;
const W=560,HH=250,X0=150,Y0=66;
const html=`<style>@font-face{font-family:PH;src:url(${FONT})}*{box-sizing:border-box;margin:0;padding:0}body{background:#14161a;font-family:PH;color:${CR};width:${W+32}px;padding:12px 16px 16px}.a{position:absolute;left:0;top:0;width:896px;height:414px}.c{font-size:26px;line-height:34px;margin:8px 0 4px}</style>`+shapes.map(([n,sh])=>`<div class="c">${n}</div><div style="position:relative;width:${W}px;height:${HH}px;overflow:hidden"><div style="position:absolute;left:${-X0}px;top:${-Y0}px;width:896px;height:414px">${bg('bg_day')}${line(sh)}${cut('polygon(449.8px 250px,495.9px 224.1px,711px 272.8px,711px 317px,495.9px 317px)')}${cut('circle(3.2px at 448px 207.2px)')}${tx(446,87,22,'Pull this plant')}${mark(446,122,24,36,0,384,0,96,144)}</div></div>`).join('');
(async()=>{const {chromium}=require('playwright'),b=await chromium.launch(),p=await b.newPage({viewport:{width:W+32,height:800},deviceScaleFactor:7.2});await p.setContent(html);await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(300);await p.screenshot({path:process.argv[2],fullPage:true});await b.close()})();
