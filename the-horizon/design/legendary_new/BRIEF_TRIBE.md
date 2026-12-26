# VERSION 2 IS NOW "THE ANCESTORS" (folder tribe/). Overrules everything about the old man in BRIEF.md; all other rules of BRIEF.md stay.

The owner stopped the realistic old man: "we use roblox models ... the avatar for male is there, take it and adjust it by just making the beard color
different, but like a few ancestors with it, different hair and shit, make it cool with stick". He saw the first pictures (show/ancestors_first.jpg,
show/ancestors_mood.jpg: flint flash, fire light, gold moment). This composition is the base. It is his favourite version ("excited for the ancestors").

## The scene
Five ancestors of the player, OUR Roblox characters (classic blocky R6 bodies, round head, simple serious drawn face), stand shoulder to shoulder in a dark
cave in front of the old wall with the hand prints. Behind them, above the head of the elder in the middle, the trait icon is carved into the wall. A small
fire burns in front of them, low, between them and you. Each holds his own stick, the end on the ground.
What happens (seconds after the black; the rhythm matters more than exact numbers; whole thing at most 8.3):
 0.00 flint strike 1, poor and short, at the left: ONE big man with a stick stands there. Black.
 0.65 strike 2, right side: two others, one of them bald with the club. Black, a bit longer than expected.
 1.30 strike 3: all five, quite still, looking at you. Sparks fall, one keeps glowing.
 1.7 to 2.3 somebody blows, the fire rises, warm light from below. They do not move. Slow push in. Low drone.
 2.65 the elder lifts his staff, 2.90 STOMP (he alone): a deep dry boom, dust jumps from the ground, the carving behind him glints for a moment.
 3.50 all five STOMP together, much bigger. Gold starts to run in the carving. Then faster: 4.00, 4.40, 4.70, 4.92. With every stomp the gold jumps further
      through the carving, the wall light pulses, dust, a small kick of the camera, the fire flickers. They stay calm, only arms, sticks and a small dip of the body move.
 5.05 all sticks are up. Silence. The fire ducks. Nothing. 0.35 to 0.4 s.
 5.45 THE HIT: all five sticks at once. The gold closes, white hot, the light floods over them from behind (they become dark shapes with golden edges),
      the fire shoots up, dust from the ceiling, the hand prints light up one after the other from the middle to the outside.
 5.75 LEGENDARY, 6.10 the trait name, over the dark bodies in the lower part of the picture.
 until 8.2 alive: gold breathes slowly, fire light comes back on their faces, embers, the elder slowly nods once.
Traits: Primal Cry: at the hit dust and embers are thrown outwards in pulses, low animal horn, a short deep "huh" of the group only if a CC0 recording exists and it
sounds strong and not funny. Iron Lungs: before the hit everything (embers, dust, the flame) is drawn to the icon with a long inhale, then let out.

## The men
Start from tribe/man.py (builds the characters from the real meshes and textures of the game, see avatar/): kinds male, cave2 (bald, black beard, dark skin,
leather with white edge), mc2 and mc (leopard fur, their funny faces must NOT be used, take male_face or cave2_face). man(kind, hair_rgb, skin, pose, hat, face ...).
There is also a cavewoman (woman_hat, woman_body in avatar/mesh, texture ids in avatar/): one woman among them is welcome if she looks good.
Elder in the middle: male avatar, white-grey hair and beard, a bit more impressive than the others (fur over the shoulders or a wider hair mane, bone necklace), kind but strong.
The others: clearly different at first glance as shapes: bald, wild spiky hair, long hair, red-brown full beard, grey; different heights (up to 8 percent), skin tones, scars, two or three
strokes of red or white earth paint on some faces. Same world as the game: leather, fur, teeth, stone.
Sticks ("make it cool with stick"): the elder: a tall twisted old root staff, wrapped with leather cord, with hanging teeth, small bones and one bird or goat skull; others: the stone spear of the game (mesh
spear), the heavy club (mesh club, held upright, thick end on the ground or on the shoulder), a long bone or antler staff, a spear with feathers. Real materials, no fantasy glow, no gems.
Feet and sticks stand on the ground; every stick is clearly held by the hand (the arm block of an R6 body wraps around it). Our characters stay blocky: no realistic hands or faces.

## Pictures: a puppet made of real renders
The camera and the place of the men are fixed: take the composition of t2.py and improve it (low camera, heroic, elder in the middle a bit further back, big ones at the sides nearer; nobody important
is cut at 1280 wide; the icon free above the elder). Render each man in parts, all parts in full light with the shadows of the other parts and neighbours, but only this part visible, transparent background:
body with legs, head with hair and beard (looking down a little, and looking at you), the arm with the stick, the stick, whatever is behind them. The stomp must work with moving and turning these parts:
let the stick arm stand a bit to the side so that lifting it is a turn at the shoulder in the picture plane and the stick just goes straight up and down (about 35 to 45 units), or render a second arm picture if that looks better.
Light groups: front (fire height, neutral white, so that the code can tint it warm for the fire and cold for the flint), a second front light from the other side if it helps the flicker, back (the gold light of the wall, strong rim).
Denoise every light group on its own (my first test was grainy), no orange soup: skin must still look like skin.
Pack all parts of all men into atlases, 1024 x 1024, about 1.3 pixels per unit or better, at most 5 atlases for all men and light states. tribe/parts.json: for each man and part: atlas, rectangle in pixels, size and place in canvas units
(relative to the middle of 1642 x 759), pivot (shoulder), draw order, depth (for parallax). Plus a ground strip, the fire place (stones, wood) and a soft shadow/smoke layer if needed. tribe/art.json as in BRIEF.md.
The wall behind: use the finished pictures of the version WALL (folder wall/, wall/art.json, wall/hands.json, wall/HOWTO.md or the report of its maker), scaled so that the icon has about 290 units and its centre lies about 145 units above the middle;
the wall is a bit out of focus and darker than in the other version, the men are the sharpest thing.
All pictures of this version together at most 18.
