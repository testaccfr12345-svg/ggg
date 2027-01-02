const W=8;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
module.exports={Hair:{
 // A: caveman mop: big messy hair falling past the jaw with shaggy ends, face area cut out
 Mop:`<path fill="#fff" fill-rule="evenodd" d="M50 6 C30 6 14 18 12 40 C11 52 12 62 10 72 L16 70 L14 82 L22 76 L24 90 L30 80 L34 70 C30 62 29 54 30 46 C38 44 46 38 50 30 C54 38 62 44 70 46 C71 54 70 62 66 70 L70 80 L76 90 L78 76 L86 82 L84 70 L90 72 C88 62 89 52 88 40 C86 18 70 6 50 6 Z"/>`,
 // B: short spiky/messy hair only (top of the head), like the Messy option
 Spiky:`<path transform="translate(0,15)" fill="#fff" d="M14 64 C12 50 14 40 18 34 L14 24 L26 26 L28 12 L38 20 L46 6 L54 18 L64 8 L68 22 L80 16 L80 30 L90 32 L84 42 C88 50 88 58 86 64 C80 50 72 44 62 42 C54 46 44 46 36 42 C26 44 18 52 14 64 Z"/>`,
 // C: head outline with long filled hair framing the face down to the shoulders
 Long:S('M32 50 C32 72 40 84 50 84 C60 84 68 72 68 50',7)+`<path fill="#fff" d="M50 8 C28 8 16 24 16 46 C16 62 14 78 10 92 C18 92 24 88 28 82 C26 70 26 58 28 46 C40 44 50 36 56 26 C60 36 66 42 72 46 C74 58 74 70 72 82 C76 88 82 92 90 92 C86 78 84 62 84 46 C84 24 72 8 50 8 Z"/>`,
}};
