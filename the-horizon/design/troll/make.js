const S='/tmp/claude-0/s/616169558719/scratchpad/';const {get}=require(S+'ic2/cand.js'),{b,t,head,shot,SP,C,Y,D}=require('../admin/lib.js');const BL=b(SP+'pins/blur.jpg','image/jpeg'),PP=b('../player_icons/people.png','image/png');
const W=900,H=540,X0=329,Y0=90,CORAL='#E07A6E';
const box=(x,y,w,h,i='',k='',o='')=>`<div class="c ${k}" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;${o}">${i}</div>`;
const btn=(x,y,w,h,txt,o={})=>box(x,y,w,h,`<span style="font-size:${o.fs||28}px;line-height:1">${txt}</span>`,'f '+(o.y?'y':''),`border-radius:12px;background:${o.y?Y:o.r?'rgba(196,85,63,.24)':'rgba(255,255,255,.085)'}`);
const mid=(y,s,txt,o='')=>`<div class="t" style="left:0;width:1558px;text-align:center;top:${y}px;font-size:${s}px;line-height:${s*1.2}px;${o}">${txt}</div>`;
const row=(i,h,n,sel)=>box(18,96+i*72.4,232,64,`<div class="a" style="left:12px;top:12px">${h}</div>${t(64,16.500,26,n,sel?'':'opacity:.8')}`,sel?'on':'');
const people=[['all','Everyone'],[2,'Nova'],[261,'Shedletsky'],[3,'Jane Doe'],[1,'Sam'],[156,'Milo']];
const T=[['Slap','A giant hand'],['Banana','They slip and fall'],['Chicken army','Hens follow them'],['Dancing bear','Charges, then dances'],['Zombie hug','Runs up and hugs'],['Fake pirates','Surround, then dance'],['Fake death','Just kidding'],['Fake kick','Just kidding'],['UFO','Lifts them up'],['Jumpscare','Bear in their face'],['Shadow man','Gone when close'],['Scary sounds','Steps behind them'],["Dizzy","Can't walk straight"]];
const cw=(620-16)/3,rh=(426-32)/5;
const tile=(i,run)=>box(262+(i%3)*(cw+8),96+(i/3|0)*(rh+8),cw,rh,t(18,11,27,T[i][0])+t(18,45,19,T[i][1],'opacity:.48')+(run?`<div class="t" style="right:16px;top:12px;font-size:23px;line-height:28px;color:${Y}">${run}</div>`:''),run?'on':'');
const seg=(x,y,w,h,L,s)=>`<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:10px;background:rgba(0,0,0,.42)">${L.map((n,i)=>`<div class="a f ${i==s?'on':''}" style="left:${4+i*(w-8)/L.length}px;top:4px;width:${(w-8)/L.length}px;height:${h-8}px;border-radius:8px;overflow:hidden;font-size:22px;${i==s?'background:rgba(255,255,255,.07)':'opacity:.65'}">${n}</div>`).join('')}</div>`;
const menu=`<div class="w" style="left:${X0}px;top:${Y0}px;width:${W}px;height:${H}px">${btn(18,18,136,64,'Back')}
<div class="a f" style="left:166px;top:18px;width:560px;height:64px;border-radius:12px;background:rgba(0,0,0,.42);font-size:29px;gap:9px"><span style="opacity:.6">Trolling</span><span style="color:${Y}">Nova</span></div>${btn(738,18,144,64,'Stop all',{r:1,fs:27})}
${people.map((p,i)=>row(i,p[0]=='all'?`<div class="f" style="width:40px;height:40px;border-radius:50%;background:rgba(255,255,255,.1)"><img src="${PP}" width="21"></div>`:head(p[0],40),p[1],i==1)).join('')}
${T.map((_,i)=>tile(i,i==2?'8s':0)).join('')}
${box(262+cw+8,96+4*(rh+8),cw*2+8,rh,t(18,11,27,'Disguise')+t(18,45,19,'You look like a','opacity:.48')+seg(156,10,cw*2+8-168,rh-20,['Off','Rock','Tree','Animal'],0))}</div>`;
const bg=(d,x='')=>`<div class="a" style="inset:0;background:url(${BL}) center/cover;${x}"></div><div class="a" style="inset:0;background:rgba(6,9,8,${d})"></div>`;
const view=(cap,inner)=>`<div class="cap">${cap}</div><div class="v"><div class="s">${inner}</div></div>`;
const k=1558/896,pill=(w,i,x)=>`<div class="a f" style="left:${x*k}px;top:${12*k}px;width:${w*k}px;height:${44*k}px;border-radius:99px;background:rgba(17,18,22,.92);gap:${8*k}px">${i}</div>`;
const mask=get('ph','mask-happy-fill').replace('<svg ',`<svg width="${23*k}" height="${23*k}" style="color:#fff" `);
const closed=bg(0)+pill(70,`<img src="${PP}" width="${21*k}"><span style="font-size:${20*k}px;line-height:1;color:#fff">6</span>`,273)+pill(44,mask,351)+pill(112,`<span style="font-size:${15.500*k}px;line-height:1;color:#fff">Slap Nova</span>`,403);
const died=bg(.86)+mid(292,88,'You Died',`color:${CORAL};text-shadow:0 2px 6px rgba(0,0,0,.5)`);
const died2=bg(.86)+mid(302,72,'just kidding');
const card=(a,b2,c)=>`<div class="a" style="left:529px;top:236px;width:500px;height:248px;border-radius:14px;background:#101513">${t(26,22,34,a)}${t(26,78,26,b2)}${t(26,114,23,c,'opacity:.55')}${btn(24,164,452,60,a=='Just kidding'?'Haha':'Back to the lobby',{y:1})}</div>`;
const kick=bg(.7)+card('You got kicked','Kicked by the world owner','You can join again in 7 days.');
const kick2=bg(.7)+card('Just kidding','Nobody kicked you','You got trolled.');
(async()=>{await shot(view('The troll menu',bg(.25)+menu)+view('Menu closed: one tap does the last troll again',closed),__dirname+'/troll_menu.png');
await shot(view('Fake death: what they see',died)+view('2 seconds later',died2)+view('Fake kick: what they see',kick)+view('3 seconds later',kick2),__dirname+'/troll_screens.png')})();
