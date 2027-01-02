const {chromium}=require('playwright'),fs=require('fs');
const O={
 A:['Trophy',`<path d="M7 2.300h10v7.300a5 5 0 0 1-10 0z"/><path d="M7 4.600H2.800v1.500a4.400 4.400 0 0 0 4.260 4.400M17 4.600h4.200v1.500a4.400 4.400 0 0 1-4.260 4.400"/><path d="M12 14.600v4.200M7.300 21.700c0-1.700 1.100-2.900 2.700-2.900h4c1.600 0 2.700 1.200 2.700 2.900z"/>`],
 B:['Trophy, round handles',`<path d="M6.900 2.300h10.200v6.400c0 3.600-2.200 6-5.100 6s-5.100-2.400-5.100-6z"/><path d="M6.900 4.300H5.100a2.700 2.700 0 0 0 0 5.400h1.820M17.100 4.300h1.800a2.700 2.700 0 0 1 0 5.400H17.080"/><path d="M12 14.700v7M7 21.700h10"/>`],
 C:['Medal',`<circle cx="12" cy="15.300" r="6.400"/><path d="M8.600 9.700 4.700 2.300h4.900L12 7l2.400-4.700h4.900l-3.900 7.400"/><path d="M12 13.300v4"/>`],
 D:['Star',`<path d="M12 2.400l2.950 6 6.600.95-4.780 4.650 1.130 6.580L12 17.480l-5.900 3.100 1.130-6.580L2.450 9.350l6.600-.95z"/>`],
};
(async()=>{const b=await chromium.launch(),p=await b.newPage({viewport:{width:512,height:512}});
for(const k in O){const svg=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="512" height="512" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${O[k][1]}</svg>`;
fs.writeFileSync(`${__dirname}/${k}.svg`,svg);await p.setContent(`<body style="margin:0;background:transparent">${svg}`);await p.screenshot({path:`${__dirname}/${k}.png`,omitBackground:true});}
await b.close();})();
