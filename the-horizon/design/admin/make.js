const {li,gi,it,head,t,box,btn,tog,act,sld,seg,srch,chips,slot,shell,fade,shot,C,Y,D,CX,CW}=require('./lib.js');
const PX=CX+650,PW=CW-650;
const card=(inner)=>box(PX,88,PW,512,inner,'','background:rgba(0,0,0,.22)');
const ctr=(y,s,str,o='')=>`<div class="t" style="left:0;width:${PW}px;text-align:center;top:${y}px;font-size:${s}px;line-height:${s*1.2}px;${o}">${str}</div>`;
const step=(y,v)=>btn(16,y,64,60,'',{i:'minus'})+box(88,y,PW-176,60,`<span style="font-size:30px">${v}</span>`,'f in')+btn(PW-80,y,64,60,'',{i:'plus'});
const cap=(n,s)=>`<div class="cap"><b>${n}</b>${s}</div>`;
// ME
const ME=[['bird','Fly',1],['ghost','Ghost',1],['brick-wall','Noclip',0],['shield','No damage',1],['drumstick','No hunger',1],['swords','One hit kill',0],['waves','Walk on water',0],['scan-eye','See through walls',0],['dna','All genetics',0],['hammer','Free building',1],['infinity','Nothing runs out',1],['eye-off','Hide UI',0]];
const tw=(CW-24)/3;let me=t(CX,28,27,'Your powers','opacity:.75');ME.forEach((m,i)=>me+=tog(CX+(i%3)*(tw+12),88+Math.floor(i/3)*92,tw,80,...m));
me+=box(CX,464,CW,136,sld(26,38,262,'footprints','Walk speed','2x',35)+sld(341,38,262,'chevrons-up','Jump height','3x',50)+sld(656,38,262,'maximize-2','Your size','Normal',30),'','background:rgba(0,0,0,.22)');
// ITEMS
const IT=['planks','stone','leaves','rope','fiber','scrap','nails','hide','cup_clean','cup_sea','stone_axe','stone_pickaxe','stone_spear','wooden_club','stone_sword','torch','wooden_shield','helmet','chest','gloves','leggings','boots','map','compass','planks','stone','leaves','rope'];
let g='';IT.forEach((n,i)=>g+=slot((i%7)*91,Math.floor(i/7)*91,83,it(n,50),'',i==11));
let items=srch(CX,20,392,'Search items')+btn(CX+404,20,232,56,'Clear inventory',{i:'trash',is:23,fs:23})+chips(CX,88,['All','Recent','Tools','Armor','Food','Parts'],0)+fade(CX,150,636,450,g+IT.slice(0,7).map((n,i)=>slot(i*91,4*91,83,it(n,50))).join(''))
+card(`<div class="a f" style="left:0;top:18px;width:${PW}px">${it('stone_pickaxe',118)}</div>`+ctr(142,31,'Stone Pickaxe')+ctr(180,21,'Tools','opacity:.55')+step(222,'100')+['1','100','999','9999'].map((q,i)=>btn(16+i*(PW-24)/4,294,(PW-24)/4-8,52,q,{fs:22,k:i==1?'on':''})).join('')
+box(16,362,PW-32,60,`<div class="a" style="left:12px;top:10px">${head(156,40)}</div>${t(64,15,24,'To you')}<div class="a" style="right:14px;top:18px">${li('chevron-right',24,.6)}</div>`)+btn(16,436,PW-32,62,'Take',{y:1,fs:30}));
const sq=(x,y,w,h,i,n,on)=>box(x,y,w,h,`<div class="a f" style="left:0;top:12px;width:${w}px">${li(i,32,on?1:.7)}</div><div class="t" style="left:0;width:${w}px;text-align:center;top:51px;font-size:23px;line-height:27px;${on?'':'opacity:.75'}">${n}</div>`,on?'on':'');
// ANIMALS
const AN=[['bear-head','Bear'],['beaver','Beaver'],['boar','Boar'],['buffalo-head','Buffalo'],['camel','Camel'],['cow','Cow'],['crab','Crab'],['deer-head','Deer'],['dolphin','Dolphin'],['eagle-head','Eagle'],['elephant','Elephant'],['goat','Goat'],['lion','Lion'],['octopus','Octopus'],['panda','Panda'],['penguin','Penguin'],['pig','Pig'],['rabbit','Rabbit']];
let ag='';AN.forEach((n,i)=>ag+=slot((i%5)*128,Math.floor(i/5)*122,120+0,gi(n[0],62,.92),'',i==12,n[1]).replace(/height:120px/,'height:114px'));
let an=srch(CX,20,392,'Search animals')+btn(CX+404,20,232,56,'Remove all',{i:'trash',is:23,fs:23})+chips(CX,88,['All','Land','Sea','Birds','Zombies'],0)+fade(CX,150,636,352,ag)
+[['heart','Friendly',1],['paw-print','Army',0],['cloud-rain','Raining',0],['skull','Zombie waves',0]].map((q,i)=>sq(CX+i*161,512,153,88,...q)).join('')
+card(`<div class="a f" style="left:0;top:14px;width:${PW}px">${gi('lion',122)}</div>`+ctr(140,31,'Lion')+seg(16,192,PW-32,60,['Tiny','Normal','Giant'],2)+step(266,'3')+btn(16,344,(PW-42)/2,66,'Be it',{i:'user',is:25})+btn(26+(PW-42)/2,344,(PW-42)/2,66,'Ride it',{i:'arrow-up',is:25})+btn(16,436,PW-32,62,'Spawn 3',{y:1,fs:30}));
// WORLD
const w4=(CW-36)/4;
const big=(x,y,i,n,on,col)=>box(x,y,w4,96,`<div class="a f" style="left:0;top:14px;width:${w4}px">${li(i,36,on?1:.75,col||C)}</div><div class="t" style="left:0;width:${w4}px;text-align:center;top:57px;font-size:24px;line-height:28px;${on?'':'opacity:.8'}">${n}</div>`,on?'on':'');
let wo=box(CX,20,CW-86,56,'','','background:none')+t(CX,28,27,'Time and weather','opacity:.75')
+box(CX,88,CW,132,`${t(26,12,50,'7:20 PM')}<div class="t" style="left:28px;top:76px;font-size:22px;line-height:26px;opacity:.6">Day 12</div><div class="a" style="left:236px;top:22px;width:${CW-262}px;height:44px">${li('sunrise',26,.65)}<div class="a" style="left:calc(50% - 13px);top:0">${li('sun',26,.65)}</div><div class="a" style="right:0;top:0">${li('moon',26,.65)}</div></div><div class="a" style="left:236px;top:84px;width:${CW-262}px;height:10px;border-radius:5px;background:linear-gradient(90deg,#3a4668,#d99a63 12%,#a9cbd8 30%,#a9cbd8 60%,#d9885a 77%,#2c3553)"><div class="a" style="left:calc(80% - 15px);top:-10px;width:30px;height:30px;border-radius:15px;background:${C}"></div></div>`,'','background:rgba(0,0,0,.22)')
+big(CX,232,'sun','Clear',0)+big(CX+w4+12,232,'cloud-rain','Rain',0)+big(CX+2*(w4+12),232,'cloud-rain-wind','Heavy rain',0)+big(CX+3*(w4+12),232,'cloud-lightning','Storm',1)
+box(CX,340,CW,98,sld(26,20,CW/2-60,'gauge','World speed','0.5x',25)+t(CW/2+20,22,22,'Slows down or speeds up<br>everything except you','opacity:.6'),'','background:rgba(0,0,0,.22)')
+big(CX,504,'zap','Lightning')+big(CX+w4+12,504,'activity','Earthquake')+big(CX+2*(w4+12),504,'package','Loot drop')+big(CX+3*(w4+12),504,'feather','Low gravity',1)
+t(CX,458,25,'Chaos','opacity:.6');
// PLAYERS
const PL=[['builderman',156,'You'],['Shedletsky',261],['Nova',2],['Milo','M'],['Jane Doe',3],['Sam','S'],['Roblox',1]];
let pl=t(CX,28,27,'7 in this world','opacity:.75')+btn(CX+296,20,196,56,'Bring everyone',{fs:23})+btn(CX+500,20,150,56,'Heal all',{i:'heart',is:23,fs:23})+btn(CX+658,20,196,56,'Big message',{i:'megaphone',is:23,fs:23});
let ps='';PL.forEach((p,i)=>ps+=box(0,i*82,290,74,`<div class="a" style="left:14px;top:12px">${head(p[1],50)}</div>${t(78,21,26,p[0])}${p[2]?`<div class="t" style="right:16px;top:24px;font-size:20px;line-height:24px;opacity:.55">${p[2]}</div>`:''}`,i==2?'on':''));
pl+=fade(CX,88,290,512,ps);
const QX=CX+306,QW=CW-306,q3=(QW-52)/3;
const A=[['map-pin','Go to'],['magnet','Bring'],['eye','Watch'],['backpack','Inventory'],['heart','Heal'],['paw-print','Make animal'],['snowflake','Freeze'],['cage','Cage'],['rocket','Launch']];
let q=`<div class="a" style="left:16px;top:14px">${head(2,56)}</div>${t(86,12,29,'Nova')}${t(86,45,20,'@novaaa22','opacity:.55')}`+btn(QW-222,14,206,56,'Send animal',{i:'crosshair',is:24,fs:24});
A.forEach((a,i)=>q+=act(16+(i%3)*(q3+10),84+Math.floor(i/3)*80,q3,72,...a,a[1]=='Inventory'?'':''));
q+=tog(16,328,(QW-42)/2,72,'bird','Can fly',0)+tog(26+(QW-42)/2,328,(QW-42)/2,72,'shield','No damage',1)+sld(26,424,(QW-92)/2,'footprints','Speed','1x',25)+sld(66+(QW-92)/2,424,(QW-92)/2,'maximize-2','Size','Tiny',6);
pl+=box(QX,88,QW,512,q,'','background:rgba(0,0,0,.22)');
// PLAYER INVENTORY
let pi=btn(CX,20,58,56,'',{i:'chevron-left'})+`<div class="a" style="left:${CX+72}px;top:24px">${head(2,48)}</div>`+t(CX+132,29,29,"Nova's inventory")+btn(CX+650,20,204,56,'Clear all',{i:'trash',is:23,fs:23});
['helmet','chest','gloves','leggings','boots'].forEach((n,i)=>pi+=slot(CX,122+i*96,88,it(n,50,i==0||i==1||i==4?1:.25)));
pi+=t(CX,88,22,'Armor','opacity:.6')+t(CX+112,88,22,'Backpack','opacity:.6')+t(CX+112,478,22,'Hotbar','opacity:.6');
const BP={0:['planks',64],1:['stone',40],2:['rope',12],3:['leaves',99],4:['nails',30],6:['hide',7],7:['fiber',55],8:['cup_clean',2],10:['stone_sword',''],13:['scrap',18],14:['map','']};
for(let i=0;i<24;i++){const p=BP[i];pi+=slot(CX+112+(i%6)*88,122+Math.floor(i/6)*88,80,p?it(p[0],46):'',p&&p[1],i==10)}
[['stone_axe'],['torch',5],['stone_spear'],['wooden_shield'],,].forEach((p,i)=>pi+=slot(CX+112+i*88,512,80,p?it(p[0],46):'',p&&p[1]));pi+=slot(CX+112+4*88,512,80,'')+slot(CX+112+5*88,512,80,'');
pi+=card(`<div class="a f" style="left:0;top:22px;width:${PW}px">${it('stone_sword',118)}</div>`+ctr(150,31,'Stone Sword')+ctr(188,21,'80 / 100','opacity:.55')+btn(16,238,PW-32,64,'Take it',{i:'hand'})+btn(16,312,PW-32,64,'Delete it',{i:'trash'})+btn(16,436,PW-32,62,'Put an item in',{y:1,fs:28}));
// SERVERS
const SV=[["Shedletsky's world",[261,3,2,'S'],8,'Survival','2h 14m'],['Iron Valley',['M',1],5,'Survival','48m'],["Milo's playground",['M',2,156],10,'Creative','5h 02m'],['Island 7',[3],3,'Survival','12m'],['Fish town',['S',2],4,'Survival','1h 30m'],['Base camp',[1],1,'Creative','3m']];
let sv=srch(CX,20,410,'Player, world or code')+t(CX+428,33,24,'<span style="color:'+Y+'">38</span> servers &nbsp; <span style="color:'+Y+'">214</span> players')+btn(CX+790,20,64,56,'',{i:'refresh-cw',is:25});
let sr='';SV.forEach((s,i)=>sr+=box(0,i*94,548,86,`${t(20,11,27,s[0])}${t(20,47,21,s[3]+' &nbsp;·&nbsp; '+s[4],'opacity:.55')}<div class="a" style="right:${106}px;top:23px;display:flex">${s[1].map((h,k)=>`<div style="margin-left:-12px;border-radius:50%;border:2px solid #20262400">${head(h,40)}</div>`).join('')}</div><div class="t" style="right:20px;top:27px;font-size:25px;line-height:30px;${s[2]==10?'opacity:.5':''}">${s[2]} / 10</div>`,i==0?'on':''));
sv+=fade(CX,88,548,512,sr);
const SX=CX+564,SW=CW-564;let sd=t(20,14,30,"Shedletsky's world")+t(20,52,21,'Survival &nbsp;·&nbsp; open 2h 14m','opacity:.55');
let sp='';[['Shedletsky',261,'Owner'],['Jane Doe',3],['Nova',2],['Sam','S'],['Milo','M'],['Roblox',1]].forEach((p,i)=>sp+=`<div class="a" style="left:20px;top:${i*58}px;width:${SW-40}px;height:50px"><div class="a" style="left:0;top:3px">${head(p[1],44)}</div>${t(58,10,25,p[0])}${p[2]?`<div class="t" style="right:0;top:13px;font-size:20px;line-height:24px;opacity:.55">${p[2]}</div>`:''}</div>`);
sd+=`<div class="a" style="left:20px;top:88px;width:${SW-40}px;height:1px;background:rgba(237,232,220,.12)"></div>`+fade(0,98,SW,262,sp)+`<div class="a f" style="left:0;top:374px;width:${SW}px;opacity:.75">${li('ghost',25)}<span style="font-size:22px;line-height:26px">Nobody can see you there</span></div>`+btn(16,414,112,82,'Join<br>normal',{fs:21,o:'text-align:center'})+btn(138,414,SW-154,82,'Join hidden',{y:1,fs:31});
sv+=box(SX,88,SW,512,sd,'','background:rgba(0,0,0,.22)');
module.exports={IT,AN};
if(require.main===module)(async()=>{
await shot(cap(1,'Me')+shell(0,me)+cap(2,'Items')+shell(1,items)+cap(3,'Animals')+shell(2,an)+cap(4,'World')+shell(3,wo),'creative_v1_a.png');
await shot(cap(5,'Players')+shell(4,pl)+cap(6,"A player's inventory")+shell(4,pi)+cap(7,'Servers, only for your team')+shell(5,sv),'creative_v1_b.png')})();
