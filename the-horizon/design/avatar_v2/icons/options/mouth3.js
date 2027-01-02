const sm='M16 44 C15 42 17 40 19 41 C27 53 38 59 50 59 C62 59 73 53 81 41 C83 40 85 42 84 44 C77 62 64 70 50 70 C36 70 23 62 16 44 Z';
module.exports={Mouth:{
 // smirk: one corner up, tapered (character)
 Smirk:`<path fill="#fff" d="M14 52 C13 50 15 48 17 49 C28 56 40 58 52 56 C64 54 74 48 82 36 C84 34 87 36 86 38 C80 56 68 68 52 70 C36 72 22 64 14 52 Z"/>`,
 // smile with cheek creases at both ends
 Cheeks:`<path fill="#fff" d="${sm}"/><path d="M10 36 C13 39 15 42 16 46" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/><path d="M90 36 C87 39 85 42 84 46" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`,
 // big happy mouth like the avatar's grin: open D with a tongue cut
 Happy:`<path fill="#fff" fill-rule="evenodd" d="M14 38 C13 35 15 33 18 33 L82 33 C85 33 87 35 86 38 C82 60 68 72 50 72 C32 72 18 60 14 38 Z M34 62 C38 57 44 55 50 55 C56 55 62 57 66 62 C61 66 56 67 50 67 C44 67 39 66 34 62 Z"/>`,
 // closed smile + lower lip hint: line smile with a soft filled lower lip under it
 LipSmile:`<path d="M14 44 C26 54 38 58 50 58 C62 58 74 54 86 44" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path fill="#fff" d="M34 63 C40 66 45 67 50 67 C55 67 60 66 66 63 C63 70 57 74 50 74 C43 74 37 70 34 63 Z"/>`,
}};
