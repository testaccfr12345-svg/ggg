"""HitThings: what reacts to bullets, fists, boots, and doors, crates, lockers. Short, in the memory. Long falls and rolls lie in HitFar."""
from kit import E, L, shot

F = "HitThings"
glass, stone, metal = E(("hp", 250), ("high", 9000, -3)), E(("hp", 90), ("high", 9000, -3)), E(("hp", 90), ("high", 8000, -3))
box, door, big = E(("hp", 70), ("high", 7000, -3)), E(("hp", 60), ("high", 8000, -2)), E(("hp", 45), ("high", 7000, -3))
FIZZ = E(("hp", 500), ("high", 8000, -4))

# ---- glass
shot("prop_bottle", F, "a glass soda bottle is hit or kicked, stays whole", [[L(413297, 1.83, 2.45, 1.860, glass)], [L(413297, 5.70, 6.6, 5.728, glass)], [L(413285, 3.61, 4.09, 3.639, glass)], [L(413285, 14.52, 14.83, 14.553, glass)]], want=-20, near=8, far=60, longest=.9, crest=17)
shot("prop_bottle_break", F, "a soda bottle bursts on stone", [[L(483590, .0, 1.1, .037, glass)], [L(483590, 3.42, 4.35, 3.457, glass)], [L(483590, 6.0, 6.88, 6.039, glass)], [L(483590, 16.09, 17.0, 16.123, glass)]], want=-14, near=8, far=90, longest=.95, crest=12)
shot("prop_glass", F, "a window pane or lamp glass breaks, pieces land", [[L(163364, .10, .78, .138, stone), L(163364, 14.55, 15.39, 14.605, glass, g=-7, ms=320)], [L(163364, 1.64, 2.39, 1.673, stone), L(163364, 13.27, 13.91, 13.311, glass, g=-7, ms=360)], [L(155620, .985, 2.08, 1.016, stone)], [L(155620, 6.69, 7.57, 6.727, stone)]], want=-14, near=12, far=130, longest=1.1, crest=12)
shot("prop_shards", F, "a boot on broken glass", [[L(576448, 9.03, 9.55, 9.057, glass)], [L(576448, 11.86, 12.2, 11.884, glass)], [L(576448, 15.27, 15.76, 15.303, glass)], [L(576448, 47.40, 48.0, 47.439, glass)]], contact=.02, want=-27, near=6, far=30, longest=.6, crest=19)
shot("prop_lamp", F, "a lamp is shot out: the glass pops, a short fizz of current, then nothing", [[L(154468, .08, 1.0, .112, glass), L(449719, 17.13, 18.0, 17.152, FIZZ, g=-6, ms=25, fo=.4)], [L(558969, .0, 1.0, .001, glass), L(449719, 39.14, 39.6, 39.162, FIZZ, g=-6, ms=30, fo=.3)], [L(565637, .01, .86, .037, glass), L(449719, 41.81, 42.3, 41.831, FIZZ, g=-6, ms=20, fo=.3)]], want=-15, near=10, far=100, longest=1.0, crest=12)
# ---- metal
shot("prop_can", F, "a metal trash can is hit", [[L(262927, 3.65, 4.28, 3.679, metal)], [L(262927, 6.88, 7.47, 6.907, metal)], [L(262927, 24.41, 25.13, 24.445, metal)], [L(262927, 5.24, 5.82, 5.266, metal)]], want=-15, near=8, far=90, longest=.7, crest=13)
shot("prop_dumpster", F, "a big steel dumpster is hit, or its lid falls", [[L(562868, .0, 1.06, .032, big)], [L(562868, 5.23, 6.2, 5.265, big)], [L(562868, 8.87, 9.9, 8.903, big)]], want=-13, near=10, far=110, longest=1.05, crest=10)
shot("prop_drum", F, "an oil drum is hit", [[L(620223, 6.54, 7.4, 6.576, metal)], [L(620223, 16.59, 17.49, 16.626, metal)], [L(620223, 1.53, 2.37, 1.565, metal)]], want=-15, near=8, far=90, longest=.9, crest=13)
shot("hit_metal", F, "a bullet into sheet metal, a pipe, a car", [[L(182240, 2.62, 3.3, 2.644, metal)], [L(182263, .08, .75, .106, metal)], [L(182263, 4.44, 5.1, 4.462, metal)], [L(182262, 9.35, 10.0, 9.377, metal)], [L(182262, 13.60, 14.3, 13.621, metal)]], contact=.02, want=-16, near=8, far=90, longest=.65, crest=13)
shot("sheet_clang", F, "a loose metal sheet under a boot", [[L(342976, 7.33, 8.7, 7.403, E(("hp", 70), ("high", 7000, -3)), fo=.6)], [L(463650, 2.6, 4.2, 3.647, E(("hp", 70), ("high", 7000, -3)), fo=.4)]], contact=.04, want=-15, near=10, far=100, longest=1.3, crest=14)
# ---- wood, boxes
shot("prop_box", F, "a cardboard box is kicked or put down", [[L(465451, 3.58, 4.17, 3.614, box)], [L(465451, 5.93, 6.6, 5.967, box)], [L(465451, 8.57, 9.1, 8.600, box)], [L(581242, 16.05, 16.8, 16.083, box)]], want=-20, near=8, far=50, longest=.7, crest=16)
shot("prop_wood", F, "a pallet or crate is hit, planks fall", [[L(589866, 2.89, 3.9, 2.922, box)], [L(589866, 8.46, 9.12, 8.494, box)], [L(478238, .07, .9, .099, box)], [L(478238, 6.61, 7.5, 6.641, box)]], want=-17, near=8, far=70, longest=.95, crest=14)
# ---- doors
shot("prop_door", F, "metal door: 1 opens, 2 falls shut, 3 slams", [[L(566584, 19.55, 20.8, 19.70, door)], [L(566584, 2.62, 3.5, 2.765, door)], [L(566584, 32.5, 33.9, 32.75, door)]], contact=.10, want=-16, near=10, far=90, longest=1.3, crest=13, wobble=.02)
