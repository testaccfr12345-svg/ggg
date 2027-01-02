"""What only the intro film has (names of the lines: Cues.lua), in HitHands. Workshop, street, fire, the ruin in the morning. No voice, no instrument."""
from kit import E, L, cut, long, loop, shot

F = "HitHands"
sm, coat, me = E(("hp", 150), ("high", 8000, -3)), E(("hp", 200), ("high", 7000, -3)), E(("hp", 90), ("high", 8000, -3))
rk, rope, low60 = E(("hp", 300), ("high", 9000, -5)), E(("hp", 250), ("high", 8000, -3)), E(("hp", 60))
TAP = E(("hp", 150), ("high", 8000, -3))

shot("film_ratchet", F, "a ratchet, one pull", [[L(399012, 16.28, 16.80, 16.33, rk)], [L(399012, 21.17, 21.70, 21.22, rk)], [L(399012, 24.38, 24.85, 24.43, rk)]], contact=.05, want=-22, near=7, far=50, longest=.55, crest=17)
shot("film_metal", F, "1 a wrench slips, 2 a knife is laid on steel, 3 4 5 a ring taps on steel, 6 a nail touches a ring, 7 8 something slides over steel, 9 a wrench rattles on a nut",
     [[L(422431, .30, 1.0, .60, low60, g=-2, fo=.2), L(410362, .45, 1.1, .596, sm, g=-1, ms=130)], [L(418522, 2.55, 2.95, 2.670, sm)], [L(191489, .0, .45, .03, TAP)], [L(191489, .0, .45, .03, TAP, semi=-.5)], [L(191489, .0, .45, .03, TAP, semi=.4)],
      [L(410363, .0, .2, .004, sm)], [L(422431, .30, 1.30, .625, low60, ms=280, fo=.3)], [L(405666, 4.1, 5.0, 4.396, low60, ms=250, fo=.2)], [L(454590, .0, 1.5, .4, low60, ms=350, fo=.1)]], contact=.05, want=-20, near=7, far=60, longest=1.5, crest=16)
shot("film_click", F, "1 a zip tie is cut, 2 the clasp of a thin chain", [[L(349847, 11.70, 12.15, 11.789, E(("hp", 300)), semi=1)], [L(475195, 2.98, 3.2, 3.029, sm)]], contact=.05, want=-24, near=6, far=40, longest=.5, crest=18)
shot("film_creak", F, "a lamp cord creaks", [[L(231438, a, a + 1.2, a + .6, rope, semi=-1, ms=600, fo=.3, fi=.1)] for a in (16.0, 86.0, 120.5, 122.0)], contact=0, want=-30, near=6, far=35, longest=1.25, crest=19)
shot("film_door", F, "roll door: 1 is thrown up, bang at .45, 2 comes down and stops", [[L(593200, 2.52, 3.9, 2.941, E(("hp", 45), ("high", 8000, -3)), fo=.5)], [L(403715, 12.6, 15.0, 13.9, E(("hp", 50), ("high", 8000, -3)), ms=900, fo=.3, fi=.05), L(566584, 2.45, 3.3, 2.60, E(("hp", 50), ("high", 5000, -4)), semi=-2, g=-2, ms=1900)]], contact=.45, want=-14, near=12, far=120, longest=2.9, crest=12, wobble=0)
shot("shutter_up", F, "a roll shutter goes up by hand", [[L(403715, 2.75, 6.0, 2.95, E(("hp", 50), ("high", 8000, -3)), fo=.4)]], contact=.05, want=-17, near=12, far=110, longest=3.2, crest=15, wobble=.01)
shot("film_small", F, "1 an envelope on steel, 2 a rag on hands, 3 a cup rattles, 4 a hood goes up, 5 a wet paper bag falls, 6 a car window goes down",
     [[L(344369, 10.0, 10.7, 10.3, E(("hp", 200), ("high", 9000, -3)), g=-4), L(410362, 2.72, 3.1, 2.784, sm, g=-2, ms=200)], [L(19291, .6, 2.2, 1.6, coat, ms=950, fo=.3, fi=.05)], [L(343029, .02, .31, .107, low60), L(343029, .02, .31, .107, low60, g=-7, ms=170)],
      [L(555307, 12.95, 13.65, 13.490, coat, ms=500), L(234851, 31.95, 32.7, 32.364, coat, g=-2, ms=1000)], [L(495910, .0, .95, .4, E(("hp", 80)), ms=300, fo=.2, fi=.01)], [L(50890, .05, 1.25, .6, E(("hp", 120), ("high", 7000, -5)), ms=550, fo=.05, fi=.02)]], contact=.05, want=-26, near=6, far=40, longest=1.7, crest=19)
shot("film_cans", F, "a can falls and rolls", [[L(556384, .18, 1.9, .231, me)], [L(556384, 2.36, 4.1, 2.417, me)]], contact=.05, want=-20, near=7, far=60, longest=1.75, crest=17)
shot("film_ash", F, "1 2 3 steps on rubble and ash, 4 a chain comes out of the ash", [[L(207372, 1.0, 1.72, 1.10, low60)], [L(207372, 7.28, 8.0, 7.40, low60)], [L(207372, 14.0, 14.72, 14.1, low60)], [L(431156, .9, 1.7, 1.0, E(("hp", 900)), ms=20), L(207372, 3.58, 4.1, 3.63, E(("hp", 120), ("high", 9000, -3)), g=-8)]], contact=.05, want=-24, near=6, far=40, longest=.8, crest=18)
LETTER = ((.55, .72, .58), (.80, 1.03, .86), (2.17, 2.35, 2.20), (2.62, 2.72, 2.66), (4.18, 4.40, 4.21), (5.35, 5.5, 5.40), (6.44, 6.8, 6.5), (7.27, 7.6, 7.32), (2.17, 2.46, 2.20))
shot("film_letter", F, "one letter of a neon sign dies", [[L(572431, a, b, h, E(("hp", 900), ("high", 10000, -4)))] for a, b, h in LETTER], contact=.02, want=-26, near=8, far=60, longest=.38, crest=19)
# ---- what lies under it
loop("film_garage", F, "a quiet workshop, birds outside", 520467, 22.0, 9, fx=E(("hp", 50), ("high", 9000, -4)), want=-40)
loop("film_breath", F, "a man breathes through the nose", 336531, .5, 8, cross=1, fx=E(("hp", 250), ("high", 6000, -4)), want=-38)
loop("film_evening", F, "a warm evening street, crickets", 135444, 26.0, 8, fx=E(("hp", 70), ("high", 5000, -4)), want=-36)
loop("film_fire", F, "a big fire, only its roar", 483313, 3.0, 8, fx=E(("hp", 40), ("lp", 900), ("low", 90, 3)), want=-22)
loop("film_morning", F, "the ruin in the morning: drops, soft wind", 451158, 14.5, 8, fx=E(("hp", 300), ("high", 8000, -3)), want=-38, also=[(138158, 57.0, -4, E(("hp", 60), ("lp", 900)))])
loop("film_room", F, "rain on a window, a fridge", 583939, 8.0, 8, fx=E(("hp", 80), ("lp", 5500)), want=-36, also=[(209148, 24.0, -7, E(("hp", 60), ("lp", 900)))])
long("film_gust", F, "heat pushes out of a door", [lambda: cut(244926, .1, 3.3, E(("hp", 35), ("high", 5000, -6)), .05, 1.2)], want=-18, near=20, far=160)
