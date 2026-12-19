const W=8;
const S=(d,w=W)=>`<path d="${d}" fill="none" stroke="#fff" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
module.exports={Beard:{
 // A: full beard outline shape with a mustache line inside
 A:S('M18 30 C18 62 30 88 50 88 C70 88 82 62 82 30 C76 44 66 48 58 46 C55 44 52 44 50 46 C48 44 45 44 42 46 C34 48 24 44 18 30 Z')+S('M38 62 C44 58 56 58 62 62',6),
 // B: head outline top + filled beard (like Eyes C solid accent) with mouth gap
 B:S('M20 44 V34 C20 18 34 10 50 10 C66 10 80 18 80 34 V44')+`<path fill="#fff" fill-rule="evenodd" d="M16 44 C20 46 24 52 26 58 C30 62 40 58 50 56 C60 58 70 62 74 58 C76 52 80 46 84 44 C86 72 72 92 50 92 C28 92 14 72 16 44 Z M40 68 C46 72 54 72 60 68 C58 75 54 78 50 78 C46 78 42 75 40 68 Z"/>`,
 // C: mustache + goatee only (classic simple)
 C:S('M14 40 C20 52 32 54 42 46 C46 43 48 42 50 44 C52 42 54 43 58 46 C68 54 80 52 86 40')+S('M38 62 C38 78 44 88 50 88 C56 88 62 78 62 62 C56 66 44 66 38 62 Z'),
}};
