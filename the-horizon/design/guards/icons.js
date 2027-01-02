// every wheel icon as its own 512 picture (white, alpha only), same drawings as sheet.js. usage: node icons.js
var fs=require('fs'),{chromium}=require('playwright');process.chdir(__dirname);var s=fs.readFileSync('sheet.js','utf8').split('\n'),m=fs.readFileSync('make.js','utf8'),w=fs.readFileSync('wheel.js','utf8');
eval(m.slice(m.indexOf('const I={'),m.indexOf('const ic=')).replace('const I','var I'));for(const k of['patrol','raft','peace'])eval(w.match(new RegExp('I\\.'+k+'=.*;'))[0]);
eval(s.find(l=>l.startsWith('I.aggro=')));eval(s.find(l=>l.startsWith('I.more=')));
const N=['whistle','follow','go','attack','patrol','guard','stay','peace','raft','aggro','more'];fs.mkdirSync('icons',{recursive:true});
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:512,height:512}});
for(const n of N){await p.setContent(`<body style="margin:0;background:transparent"><svg style="display:block" width="512" height="512" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${I[n]}</svg>`);await p.screenshot({path:`icons/Guard_${n}.png`,omitBackground:true})}await b.close()})();
