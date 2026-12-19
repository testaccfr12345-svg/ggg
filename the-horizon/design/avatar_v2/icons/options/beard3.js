const W=8;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
module.exports={Beard:{
 // solid beard only: sideburns down to a full rounded chin, smooth inner edge where the face is
 Solid:`<path fill="#fff" d="M14 18 C16 16 22 16 24 20 C26 40 32 54 50 56 C68 54 74 40 76 20 C78 16 84 16 86 18 C90 60 76 92 50 92 C24 92 10 60 14 18 Z"/>`,
 // outline beard only, same shape
 Outline:S('M18 20 C20 42 28 58 50 60 C72 58 80 42 82 20 C86 60 74 88 50 88 C26 88 14 60 18 20 Z'),
}};
