// one picture for the whole wheel: icons (128 px cells, 4 per row), the lit slice (512,0 512x432) and the thin divider (512,440 512x32). usage: node sheet.js
var fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);var m=fs.readFileSync('make.js','utf8'),w=fs.readFileSync('wheel.js','utf8');
eval(m.slice(m.indexOf('const I={'),m.indexOf('const ic=')).replace('const I','var I'));for(const k of['patrol','raft','peace'])eval(w.match(new RegExp('I\\.'+k+'=.*;'))[0]);
I.aggro='<path d="m14 12-8.381 8.380a1 1 0 0 1-3.001-3L11 9"/><path d="M15 15.500a.5.5 0 0 0 .5.5A6.500 6.500 0 0 0 22 9.500a.5.5 0 0 0-.5-.5h-1.672a2 2 0 0 1-1.414-.586l-5.062-5.062a1.205 1.205 0 0 0-1.704 0L9.352 5.648a1.205 1.205 0 0 0 0 1.704l5.062 5.062A2 2 0 0 1 15 13.828z"/>';
I.more='<path d="m9 5 7 7-7 7"/>';
const N=['whistle','follow','go','attack','patrol','guard','stay','peace','raft','aggro','more'];
const K=512/112,P=(r,a)=>[(56+r*Math.sin(a))*K,(142.5-r*Math.cos(a))*K],H=Math.PI/8,q=[P(141,-H),P(141,H),P(54,H),P(54,-H)];
const wedge=`<svg style="position:absolute;left:512px;top:0" width="512" height="432"><defs><radialGradient id="g" gradientUnits="userSpaceOnUse" cx="${56*K}" cy="${142.5*K}" r="${141*K}"><stop offset=".5" stop-color="#fff" stop-opacity=".02"/><stop offset="1" stop-color="#fff" stop-opacity=".35"/></radialGradient></defs><path d="M${q[0]}A${141*K} ${141*K} 0 0 1 ${q[1]}L${q[2]}A${54*K} ${54*K} 0 0 0 ${q[3]}Z" fill="url(#g)"/></svg>`;
const line='<div style="position:absolute;left:534px;top:452.800px;width:468px;height:6.400px;border-radius:3px;background:#fff"></div>';
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:1024,height:512}});
await p.setContent('<body style="margin:0;background:transparent">'+N.map((n,i)=>`<svg style="position:absolute;left:${i%4*128+10}px;top:${(i>>2)*128+10}px" width="108" height="108" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${I[n]}</svg>`).join('')+wedge+line);
await p.screenshot({path:'GuardSheet.png',omitBackground:true});await b.close()})();
