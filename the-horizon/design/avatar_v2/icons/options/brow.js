const A='M46 45 C48 47 48 56 45 58 C36 54 22 48 9 50 C3 51 2 45 7 42 C20 33 36 35 46 45 Z';
const B='M46 45 C48 47 48 56 45 58 C34 57 20 54 8 51 C3 50 3 45 8 44 C22 40 36 40 46 45 Z';
const pair=(d,dy)=>`<g transform="translate(0,${dy})"><path fill="#fff" transform="translate(-2,0)" d="${d}"/><path fill="#fff" transform="translate(102,0) scale(-1,1)" d="${d}"/></g>`;
module.exports={Eyebrows:{ Arched:pair(A,0), Straight:pair(B,-1) }};
