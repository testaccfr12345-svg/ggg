const W=8;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
module.exports={Beard:{
 // D: solid beard silhouette (sideburns -> chin) with a handlebar mustache on top, mouth gap cut out
 D:`<path fill="#fff" fill-rule="evenodd" d="M14 22 C14 22 20 22 22 26 C22 44 26 56 34 60 C40 62 46 60 50 60 C54 60 60 62 66 60 C74 56 78 44 78 26 C80 22 86 22 86 22 C88 58 76 92 50 92 C24 92 12 58 14 22 Z
 M41 70 C45 73 55 73 59 70 C58 77 55 81 50 81 C45 81 42 77 41 70 Z"/>
 <path fill="#fff" d="M50 42 C56 34 66 34 74 40 C78 43 82 42 84 38 C84 46 78 52 70 52 C62 52 56 48 50 46 C44 48 38 52 30 52 C22 52 16 46 16 38 C18 42 22 43 26 40 C34 34 44 34 50 42 Z"/>`,
 // E: face outline with eyes + solid beard (an avatar face)
 E:`<circle cx="50" cy="50" r="38" fill="none" stroke="#fff" stroke-width="${W}"/><circle cx="37" cy="40" r="5" fill="#fff"/><circle cx="63" cy="40" r="5" fill="#fff"/>
 <path fill="#fff" fill-rule="evenodd" d="M12 50 C18 52 22 58 28 60 C36 62 44 56 50 58 C56 56 64 62 72 60 C78 58 82 52 88 50 C88 72 72 88 50 88 C28 88 12 72 12 50 Z M42 68 C46 71 54 71 58 68 C57 74 54 77 50 77 C46 77 43 74 42 68 Z"/>`,
 // F: outline beard with sideburns + handlebar mustache stroke + small mouth
 F:S('M18 20 V40 C18 70 32 90 50 90 C68 90 82 70 82 40 V20')+S('M24 50 C32 42 42 42 50 48 C58 42 68 42 76 50',7)+S('M44 66 C47 68 53 68 56 66',6),
}};
