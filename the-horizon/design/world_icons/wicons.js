const {chromium}=require('playwright');const D='/home/user/ggg/the-horizon/design/world_icons/';
const palm=(x,y,s,trunk,leaf,leaf2)=>`<g transform="translate(${x} ${y}) scale(${s})">
<path d="M0 0 C-4 -40 -2 -80 14 -118" stroke="${trunk}" stroke-width="13" fill="none" stroke-linecap="round"/>
<path d="M0 0 C-4 -40 -2 -80 14 -118" stroke="#000" stroke-opacity=".18" stroke-width="5" fill="none" stroke-linecap="round" transform="translate(4 0)"/>
<g transform="translate(14 -118)">
<path d="M0 0 C-30 -22 -70 -16 -92 10 C-64 -6 -34 -6 0 6Z" fill="${leaf}"/>
<path d="M0 0 C30 -26 74 -22 96 6 C66 -8 34 -6 0 6Z" fill="${leaf}"/>
<path d="M0 0 C-12 -36 -44 -54 -74 -50 C-46 -40 -24 -22 -4 4Z" fill="${leaf2}"/>
<path d="M0 0 C14 -38 48 -56 80 -50 C50 -38 26 -20 4 4Z" fill="${leaf2}"/>
<path d="M0 0 C-2 -30 10 -58 30 -72 C20 -50 14 -26 6 4Z" fill="${leaf}"/>
<circle cx="-4" cy="6" r="8" fill="#6B4423"/><circle cx="8" cy="8" r="7" fill="#5A3A1E"/></g></g>`;
const island=(sand,sand2,grass,grass2)=>`<path d="M70 372 C120 312 200 292 262 292 C330 292 400 314 446 372 Z" fill="${sand}"/>
<path d="M70 372 C120 330 200 316 262 316 C330 316 400 332 446 372 Z" fill="${sand2}" opacity=".55"/>
<path d="M120 330 C160 300 220 290 266 292 C316 294 360 306 392 330 C340 318 300 314 262 314 C210 314 160 320 120 330Z" fill="${grass}"/>
<path d="M150 322 C190 304 236 298 270 300 C250 306 200 312 150 322Z" fill="${grass2}" opacity=".7"/>`;
const wave=(y,c,o,amp=6)=>`<path d="M-10 ${y} q32 -${amp} 64 0 t64 0 t64 0 t64 0 t64 0 t64 0 t64 0 t64 0 t64 0" stroke="${c}" stroke-opacity="${o}" stroke-width="5" fill="none" stroke-linecap="round"/>`;
const cloud=(x,y,s,c,o=1)=>`<g transform="translate(${x} ${y}) scale(${s})" opacity="${o}"><ellipse cx="0" cy="0" rx="46" ry="22" fill="${c}"/><circle cx="-20" cy="-12" r="22" fill="${c}"/><circle cx="14" cy="-20" r="28" fill="${c}"/><circle cx="40" cy="-4" r="18" fill="${c}"/></g>`;
const I={
easy:`<defs><linearGradient id="sk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4FA8E8"/><stop offset=".75" stop-color="#A9DCF8"/><stop offset="1" stop-color="#DDF3FF"/></linearGradient>
<linearGradient id="se" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3CC4D8"/><stop offset="1" stop-color="#1A7FB8"/></linearGradient>
<radialGradient id="sun"><stop offset="0" stop-color="#FFF9D6"/><stop offset=".5" stop-color="#FFE680"/><stop offset="1" stop-color="#FFE680" stop-opacity="0"/></radialGradient></defs>
<rect width="512" height="512" fill="url(#sk)"/><circle cx="392" cy="112" r="120" fill="url(#sun)"/><circle cx="392" cy="112" r="44" fill="#FFF4B8"/>
${cloud(120,120,1.3,'#ffffff',.95)}${cloud(300,190,.8,'#ffffff',.85)}
<rect y="350" width="512" height="162" fill="url(#se)"/>${wave(390,'#ffffff',.35)}${wave(432,'#ffffff',.25)}${wave(474,'#ffffff',.2)}
<ellipse cx="258" cy="372" rx="210" ry="14" fill="#BFF3F2" opacity=".6"/>
${island('#F3D9A0','#E2BE7A','#6CCB52','#A6E87A')}${palm(250,322,1.25,'#9A6638','#4FB04A','#3A9440')}`,
medium:`<defs><linearGradient id="sk2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5A3E8E"/><stop offset=".45" stop-color="#E0708A"/><stop offset=".8" stop-color="#FFA86A"/><stop offset="1" stop-color="#FFD08A"/></linearGradient>
<linearGradient id="se2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#D27A6A"/><stop offset="1" stop-color="#5A3A6E"/></linearGradient>
<radialGradient id="sun2"><stop offset="0" stop-color="#FFE9B0"/><stop offset=".45" stop-color="#FFB45A" stop-opacity=".9"/><stop offset="1" stop-color="#FF8A5A" stop-opacity="0"/></radialGradient>
<clipPath id="hz"><rect width="512" height="352"/></clipPath></defs>
<rect width="512" height="512" fill="url(#sk2)"/><circle cx="340" cy="350" r="160" fill="url(#sun2)"/><circle cx="340" cy="352" r="62" fill="#FFE1A0" clip-path="url(#hz)"/>
${cloud(110,110,1.2,'#F4A0A8',.55)}${cloud(380,170,.9,'#FFC08A',.5)}
<rect y="350" width="512" height="162" fill="url(#se2)"/>
<g opacity=".8"><rect x="300" y="362" width="80" height="6" rx="3" fill="#FFD89A"/><rect x="312" y="384" width="56" height="5" rx="2.5" fill="#FFD89A" opacity=".8"/><rect x="322" y="404" width="36" height="4" rx="2" fill="#FFD89A" opacity=".6"/><rect x="330" y="424" width="20" height="4" rx="2" fill="#FFD89A" opacity=".4"/></g>
${wave(452,'#FFD8B0',.25)}
${island('#B8705A','#8A4E4A','#5C6A3A','#7A8A44')}${palm(220,322,1.25,'#4A2E2A','#3E4A2A','#2E3A22')}`,
hard:`<defs><linearGradient id="sk3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0E1230"/><stop offset=".7" stop-color="#2A2F5E"/><stop offset="1" stop-color="#3E4470"/></linearGradient>
<linearGradient id="se3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#232A52"/><stop offset="1" stop-color="#0C1028"/></linearGradient>
<radialGradient id="fl"><stop offset="0" stop-color="#CFE0FF" stop-opacity=".6"/><stop offset="1" stop-color="#CFE0FF" stop-opacity="0"/></radialGradient></defs>
<rect width="512" height="512" fill="url(#sk3)"/><circle cx="330" cy="140" r="170" fill="url(#fl)"/>
${cloud(110,90,1.6,'#3A3F6A')}${cloud(300,70,1.5,'#454B7A')}${cloud(440,120,1.2,'#3A3F6A')}${cloud(200,150,1.1,'#2E3360',.9)}
<path d="M318 120 L286 210 L314 210 L282 300 L356 186 L326 186 L356 120 Z" fill="#FFF2B0"/><path d="M318 120 L286 210 L314 210 L282 300 L356 186 L326 186 L356 120 Z" fill="none" stroke="#FFFFFF" stroke-width="3" opacity=".7"/>
<g stroke="#9AA8E0" stroke-opacity=".45" stroke-width="3" stroke-linecap="round">${Array.from({length:22},(_,i)=>{const x=(i*53)%520-10,y=150+(i*37)%200;return `<path d="M${x} ${y} l-10 26"/>`}).join('')}</g>
<rect y="350" width="512" height="162" fill="url(#se3)"/>${wave(372,'#9AA8E0',.5,12)}${wave(410,'#9AA8E0',.4,14)}${wave(452,'#9AA8E0',.3,14)}
<path d="M40 372 q20 -24 44 -6 q-16 2 -20 10z M420 372 q20 -26 46 -8 q-16 2 -22 12z" fill="#C8D2F4" opacity=".7"/>
${island('#4A4A62','#33354E','#2A3A36','#3A4E44')}${palm(270,322,1.25,'#2A2230','#22302C','#1A2622')}`,
};
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:512,height:512}});
for(const [n,body] of Object.entries(I)){await p.setContent(`<html><body style="margin:0"><svg width="512" height="512" viewBox="0 0 512 512">${body}</svg></body></html>`);await p.screenshot({path:D+n+'.png'});}
await b.close();})();
