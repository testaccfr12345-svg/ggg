const W=8;
// same recipe as the set: one 8-wide round outline + solid iris with a shine; hunter shape = flat hooded top lid, sharp lifted outer corner
const shape='M10 56 C24 44 40 40 56 40 C68 40 80 40 90 42 C82 60 68 70 52 70 C34 70 20 64 10 56 Z';
const iris=`<g clip-path="url(#ch4)"><path fill="#fff" fill-rule="evenodd" d="M52 39 A16 16 0 1 0 52 71 A16 16 0 1 0 52 39 Z M58 46 A4.5 4.5 0 1 0 58 55 A4.5 4.5 0 1 0 58 46 Z"/></g>`;
module.exports={Eyes:{
 Hunter:`<defs><clipPath id="ch4"><path d="${shape}"/></clipPath></defs><path d="${shape}" fill="none" stroke="#fff" stroke-width="${W}" stroke-linejoin="round"/>`+iris,
}};
