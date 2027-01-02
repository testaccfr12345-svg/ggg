const {b,t,shot,SP,C,Y,D}=require('../admin/lib.js');const BL=b(SP+'pins/blur.jpg','image/jpeg');
const W=900,H=540,X0=(1558-W)/2,Y0=(720-H)/2;
const box=(x,y,w,h,i='',k='',o='')=>`<div class="c ${k}" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;${o}">${i}</div>`;
const btn=(x,y,w,h,txt,o={})=>box(x,y,w,h,`<span style="font-size:${o.fs||28}px;line-height:1">${txt}</span>`,'f '+(o.y?'y ':'')+(o.k||''),`border-radius:12px;background:${o.y?Y:o.r?'rgba(196,85,63,.24)':'rgba(255,255,255,.085)'};${o.o||''}`);
const line=(x,y,w)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:1px;background:rgba(237,232,220,.1)"></div>`;
const pages=['Items','Animals','World','Me'];
const win=(sel,body)=>`<div class="w" style="left:${X0}px;top:${Y0}px;width:${W}px;height:${H}px">${btn(18,18,136,64,'Back')}
<div class="a" style="left:166px;top:18px;width:716px;height:64px;border-radius:12px;background:rgba(0,0,0,.42)">${pages.map((n,i)=>`<div class="a f" style="left:${4+i*177}px;top:4px;width:177px;height:56px;border-radius:10px;font-size:29px;${i==sel?`background:${Y};color:${D}`:'opacity:.75'}">${n}</div>`).join('')}</div>${body}</div>`;
const view=(cap,inner,dim=.25)=>`<div class="cap">${cap}</div><div class="v"><div class="s"><div class="a" style="inset:0;background:url(${BL}) center/cover"></div><div class="a" style="inset:0;background:rgba(6,9,8,${dim})"></div>${inner}</div></div>`;
const chips=(x,y,L,s)=>{let X=x,o='';L.forEach(([n,w],i)=>{o+=box(X,y,w,52,`<span style="font-size:24px;${i==s?'':'opacity:.72'}">${n}</span>`,'f'+(i==s?' on':''));X+=w+8});return o};
const search=(x,y,w,p)=>box(x,y,w,52,t(18,11,25,p,'opacity:.45'),'in');
const tile=(x,y,n,s)=>box(x,y,118,104,`<span style="font-size:27px">${n}</span>`,'f'+(s?' on':''));
const amount=(x,y,w)=>btn(x,y,64,64,'−',{fs:36})+box(x+72,y,w-144,64,`<span style="font-size:32px">100</span>`,'in f')+btn(x+w-64,y,64,64,'+',{fs:36});
const seg=(x,y,w,h,L,s)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:12px;background:rgba(0,0,0,.42)">${L.map((n,i)=>`<div class="a f ${i==s?'on':''}" style="left:${4+i*(w-8)/L.length}px;top:4px;width:${(w-8)/L.length}px;height:${h-8}px;border-radius:9px;overflow:hidden;font-size:25px;${i==s?'background:rgba(255,255,255,.07)':'opacity:.6'}">${n}</div>`).join('')}</div>`;
const tog=(x,y,w,h,n,on)=>box(x,y,w,h,t(22,h/2-17,28,n,on?'':'opacity:.75')+`<div class="t" style="right:22px;top:${h/2-14}px;font-size:23px;line-height:28px;opacity:${on?1:.42}">${on?'On':'Off'}</div>`,on?'on':'');
const sld=(x,y,w,n,v,p)=>`${t(x,y,26,n)}<div class="t" style="left:${x}px;width:${w}px;text-align:right;top:${y}px;font-size:26px;line-height:31px">${v}</div><div class="a" style="left:${x}px;top:${y+48}px;width:${w}px;height:8px;border-radius:4px;background:rgba(0,0,0,.6)"><div style="width:${p}%;height:8px;border-radius:4px;background:${Y}"></div><div class="a" style="left:calc(${p}% - 14px);top:-10px;width:28px;height:28px;border-radius:50%;background:${C}"></div></div>`;
const mid=(x,y,w,s,txt,o='')=>`<div class="t" style="left:${x}px;top:${y}px;width:${w}px;text-align:center;font-size:${s}px;line-height:${s*1.2}px;${o}">${txt}</div>`;
const RX=590,RW=292;
const items=win(0,search(18,96,560,'Search items')+chips(18,158,[['All',58],['Tools',76],['Weapons',104],['Armor',82],['Food',70],['Parts',74],['Builds',82]].map(q=>[q[0],q[1]*(560-48)/546]),0)+tile(18,222,'SON',1)
 +box(RX,96,RW,426,mid(0,24,RW,40,'SON')+mid(0,76,RW,22,'You have 12','opacity:.5')+amount(16,126,RW-32)+[1,100,999,9999].map((n,i)=>btn(16+i*66.6,202,60,54,n,{fs:23,k:n==100?'on':'',o:'border-radius:10px;'})).join('')+btn(16,272,RW-32,66,'Take',{y:1,fs:32})+btn(16,348,RW-32,62,'Clear inventory',{r:1,fs:25})));
const animals=win(1,search(18,96,560,'Search animals')+chips(18,158,[['All',60],['Land',80],['Sea',72],['Birds',84],['Zombies',106]],0)+tile(18,222,'SON',1)
 +tog(18,458,274,64,'All friendly',1)+btn(304,458,274,64,'Remove all',{r:1,fs:27})
 +box(RX,96,RW,426,mid(0,24,RW,40,'SON')+seg(16,98,RW-32,64,['Tiny','Normal','Giant'],1)+amount(16,184,RW-32).replace('>100<','>5<')+btn(16,272,RW-32,66,'Spawn 5',{y:1,fs:32})+btn(16,348,RW-32,62,'Be this animal',{fs:26})));
const world=win(2,box(18,96,864,142,t(24,20,46,'7:20 PM')+t(25,80,24,'Evening','opacity:.5')+`<div class="a" style="left:262px;top:66px;width:574px;height:10px;border-radius:5px;background:linear-gradient(90deg,#3a4668,#d99a63 24%,#a9cbd8 34%,#a9cbd8 64%,#d99a63 76%,#3a4668 86%,#262e4a)"><div class="a" style="left:calc(80.5% - 15px);top:-10px;width:30px;height:30px;border-radius:50%;background:${C}"></div></div>`+['Night','Morning','Day','Evening','Night'].map((n,i)=>`<div class="t" style="left:${262+[0,25,50,75,100][i]*5.74}px;transform:translateX(${[0,-50,-50,-50,-100][i]}%);top:94px;font-size:20px;line-height:24px;opacity:.5">${n}</div>`).join(''))
 +t(20,254,26,'Weather')+['Clear','Rain','Heavy rain','Storm'].map((n,i)=>btn(18+i*219,294,207,72,n,{k:i==0?'on':'',fs:28})).join('')
 +box(18,382,864,140,sld(24,38,500,'World speed','0.5x',30)+t(572,38,24,'Slows down or speeds up','opacity:.5')+t(572,68,24,'everything except you.','opacity:.5')));
const L=[['Fly',1],['Noclip',0],['No damage',1],['No hunger',1],['One hit kill',0],['All genetics',0],['Infinite building',1],['Nothing runs out',0]];
const me=win(3,L.map(([n,o],i)=>tog(18+(i%2)*438,96+(i>>1)*74,426,66,n,o)).join('')+box(18,400,864,122,sld(26,24,376,'Walk speed','2x',34)+sld(462,24,376,'Jump height','1x',14)));
const card=(ti,na,tx,yes)=>`<div class="a" style="left:529px;top:240px;width:500px;height:240px;border-radius:14px;background:#101513">${t(26,22,34,ti)}${t(26,76,26,na)}${t(26,112,23,tx,'opacity:.55')}${btn(24,158,220,60,'Cancel',{fs:27})}<div class="c f" style="left:256px;top:158px;width:220px;height:60px;border-radius:12px;background:rgba(196,85,63,.24)"><div class="a" style="left:0;top:0;width:58%;height:60px;background:#C4553F"></div><span style="position:relative;font-size:27px">${yes}</span></div></div>`;
const dim=`<div class="a" style="inset:0;background:rgba(12,11,6,.7)"></div>`;
const note=x=>`<div class="t" style="left:0;width:1558px;text-align:center;top:10px;font-size:32px;line-height:40px;text-shadow:0 1px 2px rgba(0,0,0,.4)">${x}</div>`;
(async()=>{
 await shot(view('Items',items+note('You got 100 SON'))+view('Animals',animals)+view('World',world)+view('Me',me),__dirname+'/creative_pages.png');
 await shot(view('Clear inventory (hold the red button)',items+dim+card('Clear inventory','All your items','Items and armor are gone for good.','Hold to clear'))+view('Remove all animals (hold the red button)',animals+dim+card('Remove all animals','Every animal in this world','Zombies too.','Hold to remove')),__dirname+'/creative_popups.png');
})();
