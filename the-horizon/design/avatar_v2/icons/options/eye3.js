const open='M8 54 C20 48 34 45 50 45 C66 45 80 45 92 45 C82 61 66 69 50 69 C32 69 18 63 8 54 Z';
const irisF=(cx,cy,r)=>`<g clip-path="url(#co)"><path fill="#fff" fill-rule="evenodd" d="M${cx} ${cy-r} A${r} ${r} 0 1 0 ${cx} ${cy+r} A${r} ${r} 0 1 0 ${cx} ${cy-r} Z M${cx+5} ${cy-6} A4 4 0 1 0 ${cx+5} ${cy+2} A4 4 0 1 0 ${cx+5} ${cy-6} Z"/></g>`;
const defs=`<defs><clipPath id="co"><path d="${open}"/></clipPath></defs>`;
module.exports={Eyes:{
 // heavy tapered upper lid (filled), thin lower lid, iris tucked under the lid, sharp lifted outer corner
 HunterA:defs+`<path fill="#fff" d="M4 55 C18 33 52 25 97 38 L92 46 C80 45 66 45 50 45 C34 45 20 48 8 54 Z"/>`
  +`<path d="M8 54 C18 63 32 70 50 70 C66 70 82 62 92 45" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`+irisF(50,54,14),
 // same but with a short brow-like crease line above for a sharper, focused look
 HunterB:defs+`<path fill="#fff" d="M4 55 C18 33 52 25 97 38 L92 46 C80 45 66 45 50 45 C34 45 20 48 8 54 Z"/>`
  +`<path d="M8 54 C18 63 32 70 50 70 C66 70 82 62 92 45" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`
  +`<path d="M14 34 C34 22 66 18 92 28" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`+irisF(50,54,14),
}};
