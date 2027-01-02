"""HitFar: long single sounds: thunder, what a town does far away, cars and the van, an explosion, bells, alarms, dogs. Read from the disk while they play."""
from kit import E, L, add, cut, long, loop, ramp, same, shot

F = "HitFar"
thu, far, carq = E(("hp", 35), ("high", 4000, -3)), E(("hp", 70), ("high", 5000, -4)), E(("hp", 45), ("high", 7000, -3))
near = E(("hp", 35), ("high", 7000, -3))

# ---- weather
long("thunder", F, "thunder far away, 3 different ones", [lambda: cut(581123, 2.0, 10.0, thu, .3, 4), lambda: cut(572443, .5, 8.5, thu, .5, 4), lambda: cut(567728, 70.0, 78.0, thu, .8, 4)], want=-25)
long("thunder_near", F, "thunder right above: a crack, then it rolls", [lambda: cut(567945, 1.72, 8.0, near, .01, 3), lambda: cut(616992, .86, 7.6, near, .01, 3), lambda: cut(354023, .5, 6.0, near, .01, 2.5)], want=-17, contact=.15)
# ---- far away in a town
long("far_dog", F, "a dog far away between houses", [lambda: cut(455742, 2.3, 6.2, far, .02, .5), lambda: cut(455742, 9.3, 11.8, far, .02, .5), lambda: cut(455742, 45.9, 48.9, far, .02, .5)], want=-38)
long("far_siren", F, "a siren passes far away", [lambda: cut(568971, 4.0, 15.0, far, 2.5, 5)], want=-41)
long("far_train", F, "the horn of a train far away", [lambda: cut(332072, 9.0, 20.5, far, 1.5, 4)], want=-38)
long("far_gust", F, "a gust of wind goes through a fence", [lambda: cut(138158, 27.5, 34.0, E(("hp", 70), ("high", 5000, -4)), 2, 3), lambda: cut(138158, 84.0, 90.5, E(("hp", 70), ("high", 5000, -4)), 2, 3)], want=-35)
long("far_plane", F, "a plane high over the clouds", [lambda: cut(509046, 19.0, 32.0, E(("hp", 45), ("high", 3000, -6)), 5, 6)], want=-40)
long("far_horn", F, "a ship in the harbour", [lambda: cut(500146, 2.5, 9.0, E(("hp", 50), ("lp", 1500), ("high", 700, -5)), .15, 1.5), lambda: cut(507471, .9, 7.4, E(("hp", 45), ("lp", 1800)), .1, 2)], want=-37)
long("far_bell", F, "a church bell far away", [lambda: cut(511681, 10.1, 18.0, E(("hp", 150), ("high", 4000, -5)), .3, 3)], want=-40)
long("far_wings", F, "pigeons fly up", [lambda: cut(616623, 1.0, 4.4, E(("hp", 150), ("high", 8000, -3)), .1, 1.5), lambda: cut(689998, .45, 2.4, E(("hp", 90), ("high", 8000, -3)), .05, .6)], want=-31, near=12, far=120)
# ---- bells and clocks (metal that is hit, one stroke each)
long("bell_stroke", F, "one stroke of the bell in the tower", [lambda: cut(554655, .405, 6.8, E(("hp", 60), ("high", 6000, -3)), .002, 3)], want=-18, near=60, far=600, contact=.10)
long("clock_strike", F, "one stroke of a tall clock", [lambda: cut(434787, 30.60, 32.6, E(("hp", 70), ("high", 7000, -4)), .005, .8), lambda: cut(434787, 34.96, 36.9, E(("hp", 70), ("high", 7000, -4)), .005, .8)], want=-24, near=14, far=120, contact=.05)
# ---- cars
long("car_pass", F, "a car goes by on a wet road, nearest at 2.6", [lambda: cut(572425, 6.6, 12.6, carq, .8, 2), lambda: cut(572425, 21.7, 27.7, carq, .8, 2)], want=-21, near=30, far=260, contact=2.6)
long("far_car", F, "a car on a wet road, a street away", [lambda: cut(572425, 33.8, 39.6, E(("hp", 70), ("lp", 2200)), 1.2, 2), lambda: cut(572425, 49.5, 55.3, E(("hp", 70), ("lp", 2200)), 1.2, 2)], want=-37)
long("car_stops", F, "a car rolls up and stands, the engine goes off at 3.2", [lambda: add((cut(628547, 43.3, 45.6, carq, .2, .2), 0, 0), (cut(628547, 67.4, 69.3, carq, .15, .3), 2.0, 0))], want=-20, near=20, far=180, contact=2.0)
long("tyres", F, "tyres squeal", [lambda: cut(71741, 5.6, 7.6, E(("hp", 90), ("high", 7000, -4)), .05, .5), lambda: cut(71738, 5.7, 7.3, E(("hp", 90), ("high", 7000, -4)), .05, .4), lambda: cut(71739, 9.8, 12.2, E(("hp", 90), ("high", 7000, -4)), .15, .5)], want=-19, near=20, far=200, wobble=.03)
long("horn", F, "a van honks: 1 twice, short, 2 long", [lambda: cut(66586, .0, 1.1, E(("hp", 90), ("high", 6000, -4)), .003, .3), lambda: cut(182474, 1.2, 2.9, E(("hp", 120), ("high", 6000, -3)), .02, .3)], want=-17, near=22, far=260, contact=.02)
long("crash", F, "a van breaks through a barrier: metal, glass", [lambda: cut(592388, .0, 2.2, E(("hp", 45), ("high", 7000, -4)), .002, .5)], want=-13, near=20, far=260, contact=.02)
wet = E(("hp", 250), ("high", 7000, -3))
long("car_arrive", F, "a car comes over wet ground, brakes and stands at 7.6, the engine goes off at 9.4", [lambda: add((ramp(cut(628547, 36.5, 45.6, carq, 1.2, .2), [(0, -12), (4, -3), (7, 0), (9.1, 0)]), 0, 0), (cut(572425, 32.5, 37.6, wet, 1.2, 1.2), 2.2, -2), (cut(628547, 66.6, 69.4, carq, .15, .3), 8.9, 0))], want=-19, near=25, far=220, contact=7.6)
long("car_start", F, "starter, the engine comes, the car drives away", [lambda: cut(628547, 16.2, 26.0, carq, .02, 4)], want=-18, near=25, far=220)
shot("car_doors", F, "door of a car: 1 2 open, 3 4 shut", [[L(558146, 2.17, 2.8, 2.305, E(("hp", 60), ("high", 8000, -3)))], [L(558146, 1.08, 1.7, 1.258, E(("hp", 60), ("high", 8000, -3)))], [L(558146, 4.72, 5.25, 4.850, E(("hp", 50), ("high", 8000, -3)))], [L(558146, 5.70, 6.2, 5.828, E(("hp", 50), ("high", 8000, -3)))]], contact=.10, want=-20, near=10, far=90, longest=.65, crest=16)
long("car_alarm", F, "the alarm of a car, 10 beeps .733 s apart, the lights blink with them", [lambda: cut(488549, 1.77, 9.1, E(("hp", 250), ("high", 6000, -4)), .004, .05)], want=-19, near=22, far=260, contact=.02)
shot("car_key", F, "the key of a car: it blinks and its locks jump, 1 open, 2 shut", [[L(581226, .33, .56, .433, E(("hp", 90), ("high", 8000, -3)), fo=.08), L(581226, .79, .95, .833, E(("hp", 90), ("high", 8000, -3)), g=-3, ms=110, fo=.08)], [L(433590, .43, .70, .464, E(("hp", 90), ("high", 8000, -3)), fo=.12)]], contact=.05, want=-20, near=10, far=120, longest=.4, crest=16)
# ---- the van
VAN = E(("hp", 45), ("high", 7000, -3))
long("van_start", F, "the van starts, runs", [lambda: cut(406885, .1, 5.0, VAN, .01, 1.2)], want=-21, near=16, far=140)
long("van_leave", F, "the van drives off", [lambda: cut(406885, 5.6, 12.0, VAN, .5, 3.5)], want=-21, near=18, far=180)
loop("van_idle", F, "the van stands with its engine on", 453995, 10.0, 5, cross=1, fx=E(("hp", 45), ("high", 6000, -4)), want=-29, near=12, far=90)
loop("car_idle", F, "a car stands with its engine on", 369053, 2.0, 6, cross=1.5, fx=E(("hp", 45), ("high", 6000, -4)), want=-30, near=11, far=80)
shot("van_door", F, "a door of the van slams: 1 2 at the back, 3 4 in front", [[L(329623, 7.1, 7.9, 7.19, E(("hp", 45), ("high", 7000, -3)), fo=.3)], [L(329623, 9.1, 9.9, 9.18, E(("hp", 45), ("high", 7000, -3)), fo=.3)], [L(329624, .3, 1.0, .42, E(("hp", 45), ("high", 7000, -3)), fo=.25)], [L(329624, 5.8, 6.5, 5.89, E(("hp", 45), ("high", 7000, -3)), fo=.25)]], contact=.05, want=-16, near=12, far=120, longest=.8, crest=14)
long("van_slide", F, "the sliding door of the van: 1 it sticks, 2 it goes and stops hard", [lambda: cut(398460, .95, 2.1, VAN, .01, .25), lambda: cut(398460, 4.2, 6.8, VAN, .08, .3)], want=-19, near=11, far=100)
# ---- machines that start and die
long("generator_start", F, "a generator starts and runs up", [lambda: cut(169940, .15, 5.2, VAN, .01, .8)], want=-21, near=13, far=120)
long("generator_die", F, "a generator or a big fan runs down", [lambda: cut(169940, 58.9, 64.6, VAN, .4, 2)], want=-21, near=13, far=120)
same("power_down", "generator_die", "the current goes, all machines of a house run down", want=-24, near=30, far=300)
long("generator_cough", F, "an engine chokes for a second", [lambda: cut(676827, 5.6, 6.9, E(("hp", 45), ("high", 5000, -4)), .02, .3), lambda: cut(676827, 11.2, 12.4, E(("hp", 45), ("high", 5000, -4)), .02, .3)], want=-21, near=13, far=120, wobble=.05)
# ---- an explosion, an alarm bell, a telephone
long("blast", F, "an explosion: near, then it rolls away over water", [lambda: add((cut(262436, 3.80, 7.8, E(("hp", 32), ("high", 7000, -3)), .001, 2), 0, 0), (cut(251401, .0, 8.0, E(("hp", 45), ("high", 5000, -4)), .001, 4), .02, -7))], want=-12, near=70, far=900, contact=.03)
long("blast_far", F, "an explosion far away", [lambda: cut(324277, .0, 6.0, E(("hp", 40), ("lp", 1800)), .01, 3)], want=-25, near=70, far=900)
long("alarm_bell", F, "an old alarm bell, 3 s", [lambda: cut(575236, .12, 3.2, E(("hp", 200), ("high", 7000, -5)), .003, .25)], want=-20, near=20, far=260, contact=.02)
long("phone_bell", F, "the bell of an old desk phone, one ring", [lambda: cut(332073, .02, 2.5, E(("hp", 200), ("high", 6000, -5)), .003, .3)], want=-19, near=12, far=120, contact=.02)
# ---- a dog behind a door
BK = [(26.60, 27.05, 26.672), (28.89, 29.25, 28.955), (32.90, 33.25, 32.970), (35.66, 36.05, 35.736), (47.18, 47.55, 47.251), (52.19, 52.6, 52.265), (55.13, 55.55, 55.200), (44.24, 44.6, 44.308)]
bark_, growl_, shut_ = E(("hp", 90), ("high", 3500, -7)), E(("hp", 90), ("lp", 6500), ("high", 3500, -5)), E(("hp", 60), ("lp", 1200))


def bark(k, ms, g=0):
    return L(204773, *BK[k], bark_, g=g, ms=ms, fo=.12)


def growl(a, b, g=-7):
    return L(427871, a, b, (a + b) / 2, growl_, g=g, ms=500 * (b - a), fo=.1, fi=.05)


def shake(ms, g=-9):
    return L(211450, 12.84, 13.35, 12.943, shut_, g=g, ms=ms, fo=.1)


def links(ms, a=.95, g=-16):
    return L(427871, a, a + .35, a + .1, E(("hp", 2500), ("lp", 6500)), g=g, ms=ms, fo=.1, fi=.01)


shot("dog_door", F, "a dog behind a door: it growls, then 3, 4, 5 barks, the door shakes. 4 only its chain: it has gone",
     [[growl(2.2, 2.85), bark(0, 740), shake(790), bark(1, 1150), links(1200), bark(3, 1560, 1), shake(1600)], [growl(5.45, 6.05), bark(5, 700, 1), shake(750), bark(2, 1060), bark(4, 1440), shake(1480), bark(7, 1900), links(1950)],
      [growl(4.0, 4.62), bark(6, 720, 1), shake(760), bark(3, 1090), links(1130), bark(0, 1480), bark(1, 1830), shake(1870), bark(5, 2330, 1)], [links(100, .6, 0), links(420, 1.4, -3), links(700, 3.2, -6)]], contact=0, want=-16, near=9, far=90, longest=3.0, crest=14, wobble=0)
long("gate_roll", F, "a big gate on rollers with a chain", [lambda: cut(410560, .0, 3.0, E(("hp", 50), ("high", 7000, -4)), .01, .6)], want=-19, near=12, far=120, contact=.05)
long("strap_slide", F, "a strap runs down a steel cable with a man on it", [lambda: cut(196403, 1.8, 4.8, E(("hp", 90), ("high", 7000, -4)), .06, .35)], want=-20, near=9, far=80)
shot("strap_on", F, "a strap is thrown over a cable and pulled tight", [[L(624485, .42, .95, .507, E(("hp", 70), ("high", 8000, -3)), fo=.2), L(369088, .02, .4, .056, E(("hp", 120), ("high", 4000, -5)), g=-8, ms=60, fo=.2)]], contact=.05, want=-20, near=8, far=60, longest=.6, crest=16)
shot("glass_rattle", F, "the panes of a window rattle in a blast", [[L(455758, 1.10, 2.2, 1.42, E(("hp", 90), ("high", 7000, -3)), fo=.4)], [L(455758, 5.62, 6.7, 5.97, E(("hp", 90), ("high", 7000, -3)), fo=.4)]], contact=.25, want=-20, near=12, far=120, longest=1.0, crest=16)
shot("umbrella_open", F, "a big umbrella: 1 opens, 2 is shaken and opens", [[L(655923, 9.52, 10.8, 9.598, E(("hp", 90), ("high", 8000, -3)), fo=.3)], [L(655923, 3.30, 4.7, 3.377, E(("hp", 90), ("high", 8000, -3)), fo=.3)]], contact=.08, want=-23, near=8, far=60, longest=1.4, crest=18)
long("blast_pop", F, "one more small explosion in the fire", [lambda: cut(262436, 1.33, 3.2, E(("hp", 40), ("high", 6000, -4)), .001, .9), lambda: cut(169014, 1.44, 2.5, E(("hp", 40), ("high", 6000, -4)), .001, .5)], want=-18, near=40, far=600, contact=.02)
# ---- the ride through the market street
CAR = E(("hp", 50), ("high", 6000, -4))
long("car_chase", F, "a car hunts you at full speed", [lambda: cut(362945, 1.0, 8.5, CAR, .5, 1.5)], want=-20, near=22, far=220)
long("uzi_far", F, "an Uzi fires a burst out of a car", [lambda a=a, b=b: cut(262436, a, b, E(("hp", 90), ("high", 5000, -5)), .002, .15) for a, b in ((11.24, 12.1), (13.93, 15.1), (20.39, 21.4))], want=-16, near=35, far=500, contact=.02)
shot("tyre_burst", F, "a tyre bursts and flaps", [[L(563015, .66, 1.3, .696, E(("hp", 60), ("lp", 3500)), fo=.3), L(265013, 23.0, 24.2, 23.1, E(("hp", 400), ("high", 8000, -3)), g=-9, ms=60, fo=.6)]], want=-13, near=18, far=200, longest=1.2, crest=12)
shot("radiator_burst", F, "a bullet opens a radiator, steam shoots out", [[L(182262, 9.35, 10.0, 9.377, E(("hp", 90), ("high", 8000, -3))), L(265013, 29.0, 31.4, 29.2, E(("hp", 300), ("high", 8000, -3)), g=-5, ms=120, fo=1.0)]], want=-16, near=14, far=160, longest=2.5, crest=13)
long("cart_roll", F, "a tool cart rolls over concrete", [lambda: cut(397994, 5.0, 8.4, E(("hp", 70), ("high", 7000, -4)), .06, .3)], want=-22, near=9, far=80)
