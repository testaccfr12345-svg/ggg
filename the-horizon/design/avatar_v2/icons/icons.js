const S=(d,w=9)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const I={
// open hand: fingers + thumb as fat round strokes merged into a filled palm
Skin:`<g fill="#fff"><path d="M30 52 Q30 44 38 44 H64 Q72 44 72 52 V66 Q72 90 50 92 Q30 90 28 70 Z"/></g>
 ${S('M37 50 V22',12)}${S('M49 48 V14',12)}${S('M61 48 V18',12)}${S('M71 54 V30',11)}${S('M30 62 L18 46',12)}`,
// solid hair cap with bangs, face cut out, hair falling to the shoulders
Hair:`<path fill="#fff" fill-rule="evenodd" d="M50 6 C24 6 12 26 13 50 C14 66 12 80 18 90 C22 94 28 92 30 88 C26 78 27 66 28 58 C40 56 54 46 58 34 C64 46 72 54 72 58 C73 66 74 78 70 88 C72 92 78 94 82 90 C88 80 86 66 87 50 C88 26 76 6 50 6 Z"/>
 ${S('M30 58 C30 78 38 90 50 90 C62 90 70 78 70 58',7)}`,
// head outline + full beard with mustache, mouth cut out
Beard:`${S('M22 46 V36 C22 18 34 8 50 8 C66 8 78 18 78 36 V46',7)}
 <path fill="#fff" fill-rule="evenodd" d="M18 44 C22 44 26 48 28 54 C32 60 40 58 50 56 C60 58 68 60 72 54 C74 48 78 44 82 44 C84 70 72 94 50 94 C28 94 16 70 18 44 Z M40 68 C44 72 56 72 60 68 C58 76 54 79 50 79 C46 79 42 76 40 68 Z"/>`,
// tapered thick brows + eyes
Eyebrows:`<path fill="#fff" d="M8 42 C14 24 32 18 46 26 C47 27 46 31 44 31 C32 27 20 31 12 44 C11 46 7 45 8 42 Z"/>
 <path fill="#fff" d="M92 42 C86 24 68 18 54 26 C53 27 54 31 56 31 C68 27 80 31 88 44 C89 46 93 45 92 42 Z"/>
 <ellipse cx="29" cy="62" rx="9" ry="10" fill="#fff"/><ellipse cx="71" cy="62" rx="9" ry="10" fill="#fff"/>`,
// almond eye with lashes, iris ring + pupil + highlight
Eyes:`<path fill="#fff" fill-rule="evenodd" d="M6 56 C16 38 32 30 50 30 C68 30 84 38 94 56 C84 72 68 80 50 80 C32 80 16 72 6 56 Z M50 37 A18 18 0 1 0 50 73 A18 18 0 1 0 50 37 Z"/>
 <circle cx="50" cy="55" r="11" fill="#fff"/><circle cx="55" cy="50" r="4" fill="#000" fill-opacity="0"/>
 ${S('M50 24 V12',6)}${S('M32 28 L26 17',6)}${S('M68 28 L74 17',6)}`,
// full lips with cupid's bow, line between them cut out
Mouth:`<path fill="#fff" fill-rule="evenodd" d="M4 50 C14 38 26 30 36 30 C42 30 46 34 50 36 C54 34 58 30 64 30 C74 30 86 38 96 50 C86 68 70 78 50 78 C30 78 14 68 4 50 Z M14 51 C26 56 38 58 50 58 C62 58 74 56 86 51 C74 53 62 54 50 54 C38 54 26 53 14 51 Z"/>`,
Dice:`<path fill="#fff" fill-rule="evenodd" d="M26 8h48c10 0 18 8 18 18v48c0 10-8 18-18 18H26C16 92 8 84 8 74V26C8 16 16 8 26 8z
 M31 23a8 8 0 1 0 0 16a8 8 0 1 0 0-16z M69 23a8 8 0 1 0 0 16a8 8 0 1 0 0-16z M50 42a8 8 0 1 0 0 16a8 8 0 1 0 0-16z M31 61a8 8 0 1 0 0 16a8 8 0 1 0 0-16z M69 61a8 8 0 1 0 0 16a8 8 0 1 0 0-16z"/>`,
};
module.exports=I;
