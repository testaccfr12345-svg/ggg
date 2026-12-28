"""HitWork: doors, drawers, gates, chains, what breaks and falls, a switch box that dies, small things that move by themselves. Short, in the memory."""
from kit import E, L, dry, shot

F = "HitWork"
wood, iron = E(("hp", 60), ("high", 8000, -3)), E(("hp", 70), ("high", 8000, -3))
small, big = E(("hp", 150), ("high", 8000, -3)), E(("hp", 45), ("high", 7000, -3))
glass, stone = E(("hp", 250), ("high", 9000, -3)), E(("hp", 80), ("high", 8000, -4))

# ---- doors and furniture
shot("door_handle", F, "a door handle goes down", [[L(583219, .15, .6, .326, small)], [L(583219, 2.45, 2.75, 2.523, small)], [L(583219, 3.44, 3.8, 3.599, small)]], contact=.05, want=-26, near=6, far=35, longest=.45, crest=18)
shot("door_locked", F, "somebody pushes a door that is locked: it hits its frame twice", [[L(509537, 9.38, 10.25, 9.711, wood)], [L(509537, 13.3, 14.4, 13.65, wood)], [L(509537, 17.47, 18.4, 17.825, wood)]], contact=.33, want=-19, near=8, far=60, longest=1.05, crest=15)
shot("door_wood", F, "wooden door: 1 2 open, 3 4 shut, 5 slams", [[L(342873, 1.2, 1.95, 1.237, wood)], [L(342873, 5.38, 5.9, 5.433, wood)], [L(342873, 6.85, 7.4, 7.109, wood)], [L(342873, 19.86, 20.56, 20.213, wood)], [L(138084, 11.10, 11.6, 11.182, wood)]], contact=.10, want=-19, near=8, far=70, longest=.75, crest=16)
shot("door_creak", F, "a hinge", [[L(244425, .40, 1.06, .454, small)]], contact=.05, want=-27, near=6, far=40, longest=.7, crest=18, wobble=.08)
shot("door_fist", F, "a fist on a wooden door, twice, .33 s apart", [[L(541492, .0, .5, .034, E(("hp", 60), ("high", 4000, -4))), L(211450, 12.84, 13.25, 12.943, E(("hp", 60), ("lp", 1200)), g=-2, ms=4), L(541492, .0, .5, .034, E(("hp", 60), ("high", 4000, -4)), semi=-.6, g=1, ms=330), L(211450, 12.84, 13.25, 12.943, E(("hp", 60), ("lp", 1200)), g=-1, ms=334)]], want=-15, near=10, far=110, longest=.85, crest=14, wobble=.02)
shot("drawer", F, "wooden drawer: 1 opens, 2 shuts", [[L(364106, .03, .96, .817, wood)], [L(364106, 2.95, 4.05, 3.932, wood)]], contact=.70, want=-24, near=6, far=40, longest=1.0, crest=17)
shot("cabinet", F, "steel drawer of an office: 1 opens, 2 3 shut", [[L(581404, .18, 1.0, .243, iron)], [L(581404, 3.5, 4.2, 3.804, iron)], [L(581404, 8.35, 8.9, 8.426, iron)]], contact=.05, want=-20, near=7, far=60, longest=.8, crest=15)
shot("locker", F, "steel locker: 1 opens, 2 3 shut", [[L(442370, .30, 1.4, .332, iron)], [L(522043, 20.64, 21.15, 20.70, iron)], [L(522043, 16.12, 16.85, 16.17, iron)]], contact=.04, want=-19, near=8, far=70, longest=1.05, crest=15)
shot("gate_creak", F, "a wire gate moves by its own weight, low", [[L(593179, 3.0, 5.6, 4.6, E(("hp", 90), ("high", 6000, -4)), semi=-2, ms=1600, fo=.5, fi=.05)], [L(330522, 7.0, 9.2, 8.0, E(("hp", 90), ("high", 6000, -4)), semi=-2, ms=1000, fo=.5, fi=.05)]], contact=0, want=-26, near=8, far=70, longest=2.8, crest=18)
shot("chain", F, "a thin chain: 1 lifted, 2 let go, 3 slides through the fingers, 4 swings", [[L(431156, .9, 2.4, 1.9, E(("hp", 900), ("high", 10000, -4)), ms=1000, fo=.4, fi=.03)], [L(540852, 11.62, 12.33, 12.178, E(("hp", 900), ("high", 10000, -4)), ms=560, fo=.2, fi=.02)], [L(540852, 50.6, 52.1, 51.6, E(("hp", 900), ("high", 10000, -4)), ms=1000, fo=.3, fi=.03)], [L(540852, 56.4, 57.4, 57.127, E(("hp", 900), ("high", 10000, -4)), ms=730, fo=.2, fi=.02)]], contact=0, want=-29, near=5, far=25, longest=1.5, crest=20)

# ---- small things that move by themselves (City plays them now and then)
DROP = [3.12, 23.89, 34.30, 37.73, 86.19, 105.38]
shot("drip", F, "one heavy drop with the echo of the place", [[L(476316, h - .03, h + .55, h, E(("hp", 220), ("high", 7000, -3)), fo=.25)] for h in DROP], want=-27, near=6, far=45, longest=.6, crest=18)
