# The Horizon

Open-world survival game (R6, first person, PC + mobile). Full notes: `the-horizon/CLAUDE.md` (read it before any Horizon work).
- Test game "egg" = place 18893238298, owned by the OLD account, suspended for "Violent Content and Gore". Publishing blocked until the ban ends.
- All fixes are patched into roblox-test `base/Base.rbxl`, not published. Don't put Base.rbxl into The Hit.
- No comments or prints in the user's Horizon game scripts.
- 2026-12-18: old account UNBANNED. Blood images still on it (Arena_blood_*: 98652254464916, 109190174798130, 73186654107611, 118631068029218, 75243223671962, 98018097043368, 137714416698976, 92955927832731). Open Cloud cannot archive Images (400) -> user must archive them by hand in Creator Dashboard. Blood PNGs removed from the ggg repo (arena/blood).
- Horizon BowClient uses blood images 96646303894008 / 90380207856235: not owned by the old account key (403).
- 2026-12-19 user showed the avatar creator from another chat (branch claude/yo-yz28eq: design/avatar/Avatar.html + AvatarCustomization/AvatarCustomization.client.lua) and asked to upgrade it if possible. Upgraded mockup: the-horizon/design/avatar_v2/ (Avatar2.html + pngs): new Skin tab (6 tones), new Outfit tab (8 shirt + 6 pants colors), option thumbnails show only that part (no beard on hair picks), idle breathing preview + 'Drag to turn', Randomize covers skin/outfit. Waiting for OK before changing the Roblox script.
- 2026-12-19 user: REMOVE the Outfit tab, KEEP the Skin tab. Mockup updated (avatar_v2).
- 2026-12-19 user: avatar tab icons look bad, wants them upgraded (Skin, Hair, Beard, Eyebrows, Eyes, Mouth, Dice). White single-colour PNGs 512 for ImageColor3 tint.
- 2026-12-19 new avatar icons v2 (filled, chunky, white 512 PNG): the-horizon/design/avatar_v2/icons/ (Skin hand, Hair, Beard, Eyebrows, Eyes with lashes, Mouth lips, Dice) + Avatar_Icons_Preview.png. Not uploaded.
- 2026-12-19 user: NO to the filled style. Keep the ORIGINAL outline style, just make it better (better positions/proportions).
- 2026-12-19 avatar icons v3 (original outline style, one stroke 8/100, all centred in the same ~76 box, + new Skin drop icon) replaced v2 in the-horizon/design/avatar_v2/icons/.
- 2026-12-19 icons v3 shown on the customize screen: the-horizon/design/avatar_v2/w_both.png (Avatar3.html).
- 2026-12-19 user: Mouth, Eyes and Skin icons need to be better (rest OK).
- 2026-12-19 sent options for Eyes (A lashes, B two eyes, C filled iris+shine), Mouth (A open grin, B smile curve, C lips), Skin (A hand, B half-filled circle, C 3 swatch circles): the-horizon/design/avatar_v2/icons/options/opts.png. Waiting for pick.
- 2026-12-19 user picks: Eyes C (filled iris + shine), Mouth B (smile curve), Skin B (half-filled circle). Final icons in the-horizon/design/avatar_v2/icons/ (Avatar_*.png 512 white + icons.js), mockup Avatar4.html / x_man.png.
- 2026-12-19 user: Beard icon needs to be better.
- 2026-12-19 beard icon options sent: A outline beard + mustache line, B head + solid beard (matches Eyes C), C mustache + goatee. options/beard_opts_c.png. Waiting.
- 2026-12-19 user rejected beard options A/B/C ('none, better ones').
- 2026-12-19 beard options round 2 sent: D solid beard + handlebar mustache, E face circle + eyes + solid beard, F outline beard + mustache stroke. options/beard_opts2_c.png. Waiting.
- 2026-12-19 user: beard icon = JUST the beard, no mustache.
- 2026-12-19 user: beard icon should look like the beard of the caveman on the Horizon loading screen: full, bushy, shaggy jagged bottom (tufts), covering the mouth.
- 2026-12-19 user picked the BUSHY filled beard icon (caveman style). Applied: icons/Avatar_Beard.png + icons.js + Avatar4.html. Final set: Skin B, Hair v3, Beard Bushy, Eyebrows v3, Eyes C, Mouth B, Dice v3.
- 2026-12-19 user: Hair icon needs to be better.
- 2026-12-19 hair icon options sent: Mop (caveman, shaggy ends), Spiky (messy top), Long (face outline + long hair). options/hair_opts_c.png. Waiting.
- 2026-12-19 user: hair icon must look like the caveman's hair in the loading screen image (wild, big, shaggy, to the shoulders).
- 2026-12-19 user: caveman hair icon still not good enough ('better idk').
- 2026-12-19 hair icon round 3 sent: Wild (bumpy dome, shaggy shoulder ends, fringe, chin outline) / Flowing (smooth, rounded ends). options/hair_opts4_c.png. Waiting.
