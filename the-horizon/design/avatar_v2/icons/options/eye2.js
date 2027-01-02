const W=7;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
// iris: filled with a shine hole
const iris=(cx,cy,r,clip)=>`<defs><clipPath id="${clip}"><path d="CLIP"/></clipPath></defs>`;
const eyeA='M6 54 C18 38 34 30 52 30 C68 30 82 36 94 46 C82 64 66 72 50 72 C32 72 18 66 6 54 Z';
const eyeB='M6 52 C16 42 30 36 48 36 C64 36 80 38 94 42 C84 60 68 70 50 70 C32 70 18 64 6 52 Z';
const irisF=(cx,cy,r,clip)=>`<g clip-path="url(#${clip})"><path fill="#fff" fill-rule="evenodd" d="M${cx} ${cy-r} A${r} ${r} 0 1 0 ${cx} ${cy+r} A${r} ${r} 0 1 0 ${cx} ${cy-r} Z M${cx+5} ${cy-8} A4.5 4.5 0 1 0 ${cx+5} ${cy+1} A4.5 4.5 0 1 0 ${cx+5} ${cy-8} Z"/></g>`;
const clip=(id,d)=>`<defs><clipPath id="${id}"><path d="${d}"/></clipPath></defs>`;
module.exports={Eyes:{
 // almond: pointed corners, outer corner lifted, iris cut by the lids
 Almond:clip('ca',eyeA)+S(eyeA)+irisF(50,51,15,'ca'),
 // hunter: flat heavy upper lid (hooded), sharp tilt, iris tucked under the lid
 Hunter:clip('ch',eyeB)+S(eyeB)+S('M4 46 C20 30 60 26 96 38',7)+irisF(50,50,15,'ch'),
 // almond + one lash flick at the outer corner
 Flick:clip('cf',eyeA)+S(eyeA)+S('M92 46 L99 39',6)+irisF(50,51,15,'cf'),
}};
