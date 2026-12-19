// medium brows: ~10 thick at the head, 8 at the peak, fine tail; inner end stays level (no droop)
const A='M47 44 C41 37 33 34 26 35 C18 36 11 40 6 45 C5 46.5 6.5 48.5 8.5 47.5 C14 44.5 20 43 27 43.5 C34 44 40 47 45 52 C47 54 49 52 49 49 C49 47 48.5 45.5 47 44 Z';
const B='M47 45 C40 40 31 38.5 23 39.5 C16 40.5 10 43 6 46 C4.5 47.5 6 49.5 8 48.8 C14 47 20 46.5 27 47 C34 47.5 40 49.5 45 53 C47 54.5 49 53 49 50 C49 48 48.5 46.5 47 45 Z';
const pair=(d,dy)=>`<g transform="translate(0,${dy})"><path fill="#fff" transform="translate(-2,0)" d="${d}"/><path fill="#fff" transform="translate(102,0) scale(-1,1)" d="${d}"/></g>`;
module.exports={Eyebrows:{ Arched:pair(A,2), Straight:pair(B,0) }};
