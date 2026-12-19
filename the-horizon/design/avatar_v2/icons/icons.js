// Outline style like the originals: one stroke weight (8/100), round caps, every icon fills the same ~76x76 box, centred.
const W=8;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const F=d=>`<path d="${d}" fill="#fff"/>`;
const I={
Skin:S('M50 12 C50 12 22 44 22 62 A28 28 0 0 0 78 62 C78 44 50 12 50 12 Z')+S('M36 64 A14 14 0 0 0 48 76',6),
Hair:S('M24 52 C24 72 36 86 50 86 C64 86 76 72 76 52')+
 F('M50 12 C30 12 18 26 18 46 C18 54 20 60 22 64 L26 64 C26 58 27 52 30 49 C42 47 52 40 58 30 C62 40 68 46 74 49 C75 54 74 59 74 64 L78 64 C80 60 82 54 82 46 C82 26 70 12 50 12 Z'),
Beard:S('M22 18 V44 C22 70 34 86 50 86 C66 86 78 70 78 44 V18')+S('M34 54 C40 46 46 48 50 52 C54 48 60 46 66 54 C60 60 40 60 34 54 Z',7),
Eyebrows:S('M14 42 C20 30 34 28 44 36')+S('M86 42 C80 30 66 28 56 36')+`<circle cx="30" cy="62" r="7" fill="#fff"/><circle cx="70" cy="62" r="7" fill="#fff"/>`,
Eyes:S('M10 50 C20 32 34 24 50 24 C66 24 80 32 90 50 C80 68 66 76 50 76 C34 76 20 68 10 50 Z')+`<circle cx="50" cy="50" r="14" fill="none" stroke="#fff" stroke-width="${W}"/><circle cx="50" cy="50" r="5" fill="#fff"/>`,
Mouth:S('M12 50 C20 40 30 32 38 32 C43 32 46 35 50 38 C54 35 57 32 62 32 C70 32 80 40 88 50 C80 62 66 70 50 70 C34 70 20 62 12 50 Z')+S('M18 50 C30 54 40 55 50 55 C60 55 70 54 82 50',6),
Dice:S('M28 14 H72 C79.7 14 86 20.3 86 28 V72 C86 79.7 79.7 86 72 86 H28 C20.3 86 14 79.7 14 72 V28 C14 20.3 20.3 14 28 14 Z')+[[34,34],[66,34],[50,50],[34,66],[66,66]].map(p=>`<circle cx="${p[0]}" cy="${p[1]}" r="6.5" fill="#fff"/>`).join(''),
};
module.exports=I;
