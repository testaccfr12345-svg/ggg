const fs=require('fs'),S='/tmp/claude-0/s/616169558719/scratchpad/';const {get}=require(S+'ic2/cand.js');const {b,shot,SP}=require('../admin/lib.js');
const BL=b(SP+'pins/blur.jpg','image/jpeg'),PP=b('../player_icons/people.png','image/png');
const O=[['A','Blocks','fl','cube-multiple-24-filled'],['B','Cube','ph','cube-fill'],['C','Brush','ph','paint-brush-fill'],['D','Wand','ph','magic-wand-fill'],['E','Infinity','ph','infinity-bold'],['F','Shapes','ph','shapes-fill']];
const ic=(o,s)=>get(o[2],o[3]).replace('<svg ',`<svg width="${s}" height="${s}" style="flex:none;color:#fff" `);
const pill=(w,h,i)=>`<div style="width:${w?w+'px':'auto'};height:${h}px;border-radius:99px;background:rgba(17,18,22,.92);display:flex;align-items:center;justify-content:center;gap:6px;${w?'':'padding:0 13px 0 11px'}">${i}</div>`;
const tx=s=>`<span style="font-size:${s}px;line-height:1;color:#fff">Creative</span>`;
const players=pill(70,44,`<img src="${PP}" width="21"><span style="font-size:20px;line-height:1;color:#fff">4</span>`);
const strip=(r,cap)=>`<div style="position:relative;width:330px;height:84px;overflow:hidden;border-radius:9px;zoom:1.8"><div style="position:absolute;left:-250px;top:-10px;width:896px;height:414px;background:url(${BL}) center/cover"></div><div style="position:absolute;left:14px;top:20px;display:flex;gap:8px;align-items:center">${players}${r}</div></div>`;
const html=`<div style="display:flex;margin:0 0 8px"><div class="cap" style="width:190px"></div><div class="cap" style="width:614px">1  Icon only (smallest)</div><div class="cap">2  Icon + small text</div></div>`+
O.map(o=>`<div style="display:flex;align-items:center;margin-bottom:16px"><div class="cap" style="width:190px;margin:0"><b>${o[0]}</b>${o[1]}</div>${strip(pill(44,44,ic(o,22)))}<div style="width:20px"></div>${strip(pill(0,44,ic(o,19)+tx(14.5)))}</div>`).join('');
shot(`<style>body{width:1450px}</style>`+html,__dirname+'/icon_options.png',1450);
