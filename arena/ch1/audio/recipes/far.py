"""HitFar: long single sounds: thunder, what a town does far away, cars and the van, an explosion, bells, alarms, dogs. Read from the disk while they play."""
from kit import E, L, add, cut, long, loop, ramp, shot

F = "HitFar"
thu, far, carq = E(("hp", 35), ("high", 4000, -3)), E(("hp", 70), ("high", 5000, -4)), E(("hp", 45), ("high", 7000, -3))
near = E(("hp", 35), ("high", 7000, -3))

# ---- weather
long("thunder", F, "thunder far away, 3 different ones", [lambda: cut(581123, 2.0, 11.0, thu, .3, 4), lambda: cut(572443, .5, 9.5, thu, .5, 4), lambda: cut(567728, 70.0, 79.5, thu, .8, 4)], want=-25)
long("thunder_near", F, "thunder right above: a crack, then it rolls", [lambda: cut(567945, 1.72, 8.0, near, .01, 3), lambda: cut(616992, .86, 8.5, near, .01, 3), lambda: cut(354023, .5, 6.0, near, .01, 2.5)], want=-17, contact=.15)
# ---- far away in a town
long("far_dog", F, "a dog far away between houses", [lambda: cut(455742, 2.3, 6.2, far, .02, .5), lambda: cut(455742, 9.3, 11.8, far, .02, .5), lambda: cut(455742, 45.9, 48.9, far, .02, .5)], want=-38)
long("far_siren", F, "a siren passes far away", [lambda: cut(568971, 3.0, 17.0, far, 3, 6)], want=-41)
long("far_train", F, "the horn of a train far away", [lambda: cut(332072, 9.0, 24.0, far, 1.5, 5)], want=-38)
long("far_gust", F, "a gust of wind goes through a fence", [lambda: cut(138158, 26.5, 34.5, E(("hp", 70), ("high", 5000, -4)), 2.5, 3.5), lambda: cut(138158, 83.5, 91.5, E(("hp", 70), ("high", 5000, -4)), 2.5, 3.5)], want=-35)
long("far_plane", F, "a plane high over the clouds", [lambda: cut(509046, 16.0, 34.0, E(("hp", 45), ("high", 3000, -6)), 6, 8)], want=-40)
long("far_horn", F, "a ship in the harbour", [lambda: cut(500146, 2.5, 9.0, E(("hp", 50), ("lp", 1500), ("high", 700, -5)), .15, 1.5), lambda: cut(507471, .9, 7.4, E(("hp", 45), ("lp", 1800)), .1, 2)], want=-37)
long("far_bell", F, "a church bell far away", [lambda: cut(511681, 10.1, 18.0, E(("hp", 150), ("high", 4000, -5)), .3, 3)], want=-40)
long("far_wings", F, "pigeons fly up", [lambda: cut(616623, 1.0, 4.4, E(("hp", 150), ("high", 8000, -3)), .1, 1.5), lambda: cut(689998, .45, 2.4, E(("hp", 90), ("high", 8000, -3)), .05, .6)], want=-31, near=12, far=120)
# ---- bells and clocks (metal that is hit, one stroke each)
long("bell_stroke", F, "one stroke of the bell in the tower", [lambda: cut(554655, .32, 6.8, E(("hp", 60), ("high", 6000, -3)), .002, 3)], want=-18, near=60, far=600, contact=.10)
long("clock_strike", F, "one stroke of a tall clock", [lambda: cut(434787, 30.60, 32.6, E(("hp", 70), ("high", 7000, -4)), .005, .8), lambda: cut(434787, 34.96, 36.9, E(("hp", 70), ("high", 7000, -4)), .005, .8)], want=-24, near=14, far=120, contact=.05)
# ---- cars
long("car_pass", F, "a car goes by on a wet road, nearest at 3.2", [lambda: cut(572425, 6.0, 13.0, carq, 1, 2), lambda: cut(572425, 21.1, 28.1, carq, 1, 2)], want=-21, near=30, far=260, contact=3.2)
long("tyres", F, "tyres squeal", [lambda: cut(71741, 5.6, 7.6, E(("hp", 90), ("high", 7000, -4)), .05, .5), lambda: cut(71738, 5.7, 7.3, E(("hp", 90), ("high", 7000, -4)), .05, .4), lambda: cut(71739, 9.8, 12.2, E(("hp", 90), ("high", 7000, -4)), .15, .5)], want=-19, near=20, far=200, wobble=.03)
long("horn", F, "a van honks: 1 twice, short, 2 long", [lambda: cut(66586, .0, 1.1, E(("hp", 90), ("high", 6000, -4)), .003, .3), lambda: cut(182474, 1.2, 2.9, E(("hp", 120), ("high", 6000, -3)), .02, .3)], want=-17, near=22, far=260, contact=.02)
long("crash", F, "a van breaks through a barrier: metal, glass", [lambda: cut(592388, .0, 2.2, E(("hp", 45), ("high", 7000, -4)), .002, .5)], want=-13, near=20, far=260, contact=.02)
