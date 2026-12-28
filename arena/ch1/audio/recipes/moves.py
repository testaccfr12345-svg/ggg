"""HitMoves: fists, bodies, cloth, shoes, the knife (guns that fall lie in HitThings). Short sounds that have to land on a frame: the file stays small, so Roblox keeps it in memory.
Foley of a gym bag, coats, shoes. No voice, no pain, nothing wet, no bones."""
from kit import E, L, dry, shot

F = "HitMoves"
# eight blows on a heavy sand bag: recording, from, to, second of the hit
BAG = [(185536, .143, .80, .180), (185537, .120, .66, .154), (185538, .034, .75, .113), (185539, .133, .80, .176), (185540, .052, .70, .094), (185541, .051, .55, .084), (185542, .050, .60, .084), (185543, .196, .74, .230)]
SWING = [(.02, .55, .214), (1.44, 1.92, 1.629), (2.84, 3.26, 3.047), (3.99, 4.50, 4.186), (5.12, 5.52, 5.335), (6.25, 6.65, 6.434)]
body, coat, leather = E(("hp", 60), ("bell", 420, 3, .8)), E(("hp", 200), ("high", 7000, -3)), E(("hp", 150), ("high", 7000, -2))
dull, fence = E(("hp", 45), ("lp", 700)), E(("hp", 70), ("high", 5000, -2))
fall = E(("hp", 50), ("bell", 450, 3, .8))

shot("fight_hit", F, "fist on the body", [[L(*BAG[k], dry(25, fx=body), fo=.15)] for k in (0, 1, 3, 5, 7)], contact=.02, want=-18, near=8, far=60, longest=.5, crest=15.5)
shot("fight_high", F, "fist on the guard or the head: higher, shorter", [[L(*BAG[k], dry(45, fx=E(("hp", 150), ("bell", 900, 4, .8))), semi=3, fo=.12)] for k in (7, 5, 1, 6)], contact=.02, want=-18.5, near=8, far=60, longest=.38, crest=16.5)
shot("fight_block", F, "fist on a forearm: dull, cloth", [[L(*BAG[k], dry(60, fx=E(("hp", 90), ("lp", 1800), ("bell", 300, 2, .8))), semi=2, fo=.1), L(555307, *c, coat, g=-9, ms=4)] for k, c in ((0, (4.65, 5.0, 4.830)), (3, (1.9, 2.4, 2.119)), (4, (4.65, 5.0, 4.830)))], contact=.02, want=-18, near=8, far=50, longest=.36, crest=17)
shot("hit_me", F, "a bullet hits me: a heavy dull thud into cloth and body, no voice", [[L(*BAG[k], dry(30, fx=E(("hp", 45), ("lp", 1100))), semi=-4, fo=.1), L(584414, .6, 1.0, .750, E(("hp", 45), ("lp", 800)), g=-1, fo=.12), L(555307, *c, coat, g=-8, ms=6, fo=.08)] for k, c in ((0, (4.65, 5.0, 4.830)), (3, (1.9, 2.4, 2.119)), (5, (4.65, 5.0, 4.830)))], contact=.015, want=-13.5, near=8, far=50, longest=.27, crest=13)
shot("fight_swing", F, "a sleeve through the air", [[L(495390, *SWING[k], E(("hp", 150), ("high", 6000, -3)))] for k in (0, 1, 2, 3, 5)], contact=.18, want=-25, near=6, far=25, longest=.5, crest=19)
shot("fight_fence", F, "somebody is pushed into a wire fence", [[L(474007, 2.86, 4.6, 2.908, fence)], [L(474007, 16.89, 18.4, 16.934, fence)], [L(474008, 11.55, 12.8, 11.594, fence)]], want=-15, near=8, far=70, longest=1.55, crest=12)
shot("slam_wall", F, "a man against a brick wall: low, no crack", [[L(*BAG[k], dry(18, fx=dull), semi=-3, fo=.2), L(555307, *c, coat, g=-11, ms=12), L(584414, .6, 1.2, .750, E(("hp", 50), ("lp", 900)), g=-3, ms=6)] for k, c in ((0, (4.65, 5.0, 4.830)), (3, (1.9, 2.4, 2.119)), (6, (4.65, 5.0, 4.830)))], want=-16.5, near=8, far=60, longest=.7, crest=13.5)
BOOM = E(("hp", 50), ("high", 4000, -5))
shot("slam_boom", F, "a man against big metal: dumpster, truck, roll door", [[L(342976, 13.69, 15.4, 13.757, BOOM, fo=.6), L(*BAG[0], dry(25, fx=dull), semi=-2, g=-4, fo=.15)], [L(342977, 28.27, 29.9, 28.323, BOOM, fo=.6), L(*BAG[5], dry(25, fx=dull), semi=-2, g=-4, fo=.15)]], want=-15.5, near=10, far=80, longest=1.6, crest=12)
shot("fight_fall", F, "a man goes down: weight, then cloth", [[L(584414, .35, 1.2, .750, fall)], [L(584414, 2.45, 3.4, 2.555, fall)], [L(389537, 1.42, 2.0, 1.686, fall), L(555307, 14.6, 15.4, 14.9, coat, g=-9, ms=60)], [L(389538, 1.54, 2.1, 1.577, fall), L(555307, 15.6, 16.6, 16.325, coat, g=-9, ms=60)]], contact=.05, want=-18, near=8, far=50, longest=.85, crest=16)
shot("hand_metal", F, "a palm on a rail, a pole, a gun", [[L(i, a, a + .42, h, E(("hp", 120), ("high", 2500, -9)), semi=-2, fo=.25), L(555307, 1.9, 2.4, 2.119, E(("hp", 150), ("lp", 2500)), g=-3, fo=.1)] for i, a, h in ((369097, .0, .026), (369132, .04, .077), (369088, .02, .056))], want=-22, near=6, far=35, longest=.45, crest=18)
AIR = E(("hp", 250), ("high", 7000, -3))
shot("breath", F, "air only, no voice: 1 in, 2 out, 3 short through the nose, 4 calm", [[L(569568, .05, 1.25, .7, AIR, ms=600, fo=.2, fi=.06)], [L(569568, 1.45, 3.0, 2.0, AIR, ms=600, fo=.3, fi=.06)], [L(251225, .05, 1.0, .5, AIR, ms=450, fo=.15, fi=.05)], [L(336531, .2, 1.9, 1.0, AIR, ms=800, fo=.3, fi=.1)]], contact=0, want=-34, near=4, far=12, longest=1.6, crest=22, wobble=.03)
WET = E(("hp", 100), ("high", 9000, -3))
shot("splash", F, "1 2 a boot or a thing in a puddle, 3 a body in water", [[L(506526, .24, 1.2, .306, WET)], [L(249911, 1.34, 2.2, 1.41, WET)], [L(249911, 1.34, 2.2, 1.41, WET, semi=-1.5), L(584414, .55, 1.2, .750, E(("hp", 50), ("lp", 700)))]], contact=.05, want=-19, near=8, far=50, longest=.9, crest=16)
shot("cloth_grab", F, "a hand closes on a jacket, quick pull", [[L(555307, 1.78, 2.5, 2.119, coat)], [L(555307, 4.65, 5.0, 4.830, coat)], [L(555307, 12.95, 13.65, 13.490, coat)], [L(234851, 31.95, 32.7, 32.364, coat)]], contact=.10, want=-24, near=6, far=25, longest=.5, crest=18)
shot("cloth_struggle", F, "jackets rub while two men wrestle, no beginning and no end", [[L(19291, .6, 2.2, 1.2, coat, ms=600, fo=.25, fi=.08)], [L(234851, 28.6, 30.2, 29.4, coat, ms=800, fo=.25, fi=.08)]], contact=0, want=-27, near=6, far=25, longest=1.6, crest=19)
shot("leather_creak", F, "a leather jacket under tension", [[L(338213, .5, 1.8, 1.2, leather, ms=700, fo=.25, fi=.08)], [L(338213, 8.6, 9.9, 9.3, leather, ms=700, fo=.25, fi=.08)]], contact=0, want=-30, near=6, far=20, longest=1.3, crest=21)
SOLE, GRIT = E(("hp", 120), ("high", 8000, -4)), E(("hp", 120))
shot("shoe_scuff", F, "a sole turns or slides on gritty ground", [[L(476697, 38.4, 38.98, 38.70, SOLE)], [L(476697, 41.4, 41.9, 41.629, SOLE)], [L(452633, 4.7, 5.36, 5.222, GRIT)], [L(452633, 1.4, 2.0, 1.659, GRIT)]], contact=.05, want=-27, near=6, far=30, longest=.45, crest=19)

# ---- the knife
KN, STEEL, SMALL = E(("hp", 700), ("high", 9000, -3)), E(("hp", 500), ("high", 9000, -3)), E(("hp", 700), ("high", 9000, -3))
WOOD = E(("hp", 90), ("high", 5000, -5))
shot("knife_out", F, "a knife leaves its sheath: one short slide of steel, no ringing", [[L(473087, .14, .46, .270, KN)], [L(473087, 2.0, 2.46, 2.313, KN)], [L(615789, .0, .37, .102, KN)]], contact=.12, want=-24, near=6, far=25, longest=.4, crest=18)
shot("knife_in", F, "the knife goes back", [[L(329365, .0, .3, .15, SMALL)], [L(473087, 15.68, 16.0, 15.794, E(("hp", 600), ("high", 7000, -6)))]], contact=.10, want=-27, near=6, far=25, longest=.32, crest=19)
shot("knife_grip", F, "the knife is picked up or turned in the hand", [[L(473087, 17.9, 18.35, 17.989, SMALL)], [L(473087, 22.4, 22.9, 22.463, E(("hp", 500), ("high", 7000, -5)))]], contact=.05, want=-28, near=6, far=20, longest=.45, crest=19)
shot("knife_pull", F, "arm and sleeve pull away: cloth and air", [[L(495390, 3.99, 4.50, 4.186, E(("hp", 150), ("high", 4000, -8))), L(555307, 4.65, 5.0, 4.830, E(("hp", 200), ("high", 4000, -8)), g=-2, ms=20)]], contact=.12, want=-27, near=6, far=25, longest=.45, crest=19)
SW, SL = E(("hp", 250), ("high", 8000, -3)), E(("hp", 150), ("high", 5000, -4))
shot("knife_swish", F, "slash or stab in the air: sleeve, a little blade", [[L(471097, 1.74, 2.17, 1.862, SW), L(495390, 1.44, 1.92, 1.629, SL, g=-3)], [L(389690, .42, .73, .539, E(("hp", 250), ("high", 8000, -4))), L(495390, 2.84, 3.26, 3.047, SL, g=-1)], [L(471097, 1.74, 2.17, 1.862, SW, semi=-2), L(495390, 5.12, 5.52, 5.335, SL, g=-2)]], contact=.12, want=-26, near=6, far=25, longest=.45, crest=20)
shot("knife_metal", F, "blade on metal", [[L(234864, .48, .97, .559, STEEL)], [L(234864, 4.29, 4.76, 4.320, STEEL)]], want=-20, near=8, far=60, longest=.6, crest=17)
shot("knife_stone", F, "blade scrapes on brick", [[L(375101, .0, .8, .10, E(("hp", 150), ("high", 9000, -3)))], [L(375102, .0, .8, .082, E(("hp", 150), ("high", 9000, -3)))]], contact=.08, want=-22, near=6, far=45, longest=.8, crest=18)
shot("knife_wood", F, "the knife goes into the lid of a crate: one dull knock", [[L(531877, .03, .5, .09, WOOD)], [L(531877, .62, 1.05, .698, WOOD)], [L(531877, 1.80, 2.25, 1.88, WOOD)], [L(59884, 1.83, 2.21, 1.868, WOOD), L(531877, 1.80, 2.2, 1.88, E(("hp", 60), ("lp", 500)), g=-3)]], want=-21, near=14, far=130, longest=.45, crest=16)
shot("knife_wood_out", F, "the knife is pulled out of wood", [[L(615789, .0, .37, .102, E(("hp", 400), ("high", 7000, -5)), semi=-1)], [L(231438, 16.0, 16.5, 16.2, E(("hp", 300), ("high", 7000, -4))), L(473087, .14, .46, .270, KN, g=-6, ms=60)]], contact=.10, want=-26, near=6, far=30, longest=.5, crest=20)
shot("knife_body", F, "blade on a jacket: dull knock and cloth", [[L(496187, .01, .3, .074, E(("hp", 60), ("lp", 3000)), semi=s), L(*BAG[k], dry(60, fx=dull), g=-3, fo=.12), L(555307, *c, coat, g=-9, ms=20)] for s, k, c in ((0, 4, (1.9, 2.4, 2.119)), (-2, 6, (4.65, 5.0, 4.830)))], contact=.02, want=-19, near=8, far=45, longest=.4, crest=16)
ROPE = E(("hp", 250), ("high", 8000, -3))
shot("rope_cut", F, "the knife saws through a rope, three strokes, it lets go at .96", [[L(349847, 3.0, 3.86, 3.02, ROPE, g=-5, ms=40, fo=.05, fi=.01), L(349847, 11.70, 12.15, 11.789, E(("hp", 90), ("high", 8000, -3)), ms=860), L(231438, 85.6, 86.3, 85.9, ROPE, g=-8, ms=940)]], contact=.10, want=-21, near=8, far=40, longest=1.5, crest=18, wobble=0)
# ---- guns that fall
FLOOR = E(("hp", 70), ("high", 8000, -4))
shot("rifle_fall", "HitThings", "a rifle falls on concrete", [[L(675009, .13, .75, .159, FLOOR, fo=.15)], [L(675009, 1.46, 2.1, 1.51, FLOOR, fo=.15)], [L(675009, 3.03, 3.68, 3.065, FLOOR, fo=.15)]], want=-17, near=9, far=80, longest=.65, crest=15)
shot("pistol_fall", "HitThings", "a pistol falls on a hard floor", [[L(677157, .07, .6, .097, FLOOR, fo=.15)], [L(677157, 3.12, 3.8, 3.148, FLOOR, fo=.15)], [L(677157, 6.15, 6.75, 6.179, FLOOR, fo=.15)]], want=-19, near=8, far=70, longest=.65, crest=16)
