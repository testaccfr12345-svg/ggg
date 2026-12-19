const W=7;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
// shared: face (chin) outline + forehead fringe; hair mass differs
const face=S('M33 50 C33 70 40 84 50 84 C60 84 67 70 67 50');
module.exports={Hair:{
 // A: wild caveman hair: bumpy messy dome, thick sides to the shoulders, shaggy ends, low messy fringe
 Wild:face+`<path fill="#fff" d="M50 5 C44 5 40 8 35 8 C29 8 24 12 21 17 C15 20 12 26 12 33 C10 40 11 47 10 54 C9 62 11 70 9 78 L15 76 L13 86 L20 82 L21 92 L27 84 L30 76 C28 68 28 60 29 52
 C30 44 34 38 38 40 C42 36 46 40 50 36 C54 40 58 36 62 40 C66 38 70 44 71 52 C72 60 72 68 70 76 L73 84 L79 92 L80 82 L87 86 L85 76 L91 78 C89 70 91 62 90 54 C89 47 90 40 88 33 C88 26 85 20 79 17 C76 12 71 8 65 8 C60 8 56 5 50 5 Z"/>`,
 // B: same but smooth flowing hair (less spiky ends, rounded)
 Flowing:face+`<path fill="#fff" d="M50 5 C30 5 14 18 13 36 C12 48 12 62 10 74 C9 84 14 90 21 89 C26 88 29 84 29 78 C28 68 28 58 29 50
 C31 42 36 38 42 40 C46 36 54 36 58 40 C64 38 69 42 71 50 C72 58 72 68 71 78 C71 84 74 88 79 89 C86 90 91 84 90 74 C88 62 88 48 87 36 C86 18 70 5 50 5 Z"/>`,
}};
