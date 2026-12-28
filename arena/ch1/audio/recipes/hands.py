"""HitHands: what hands do with small things: phone, locks, a safe, keys, paper, coins, switches, a radio. Short, in the memory.
Beeps are real devices. The safe and the padlock are real locks, very near."""
from kit import E, L, clean, dry, shot

F = "HitHands"
small, click = E(("hp", 150), ("high", 8000, -3)), E(("hp", 90), ("high", 9000, -3))
lock, fine = E(("hp", 300), ("high", 10000, -3)), E(("hp", 700), ("high", 10000, -4))
paper = E(("hp", 200), ("high", 9000, -3))

# ---- phone
shot("phone_buzz", F, "a phone buzzes: 1 on wood, 2 in the hand", [[L(369839, .0, 1.6, .8, E(("hp", 120)), ms=800, fo=.05, fi=.01)], [L(515295, .0, 1.1, .5, E(("hp", 120)), ms=500, fo=.05, fi=.01)]], contact=0, want=-25, near=7, far=45, longest=1.65, crest=17, wobble=0)
shot("phone_ring", F, "a mobile phone rings once, 1.1 s", [[L(620991, .04, 1.35, .339, E(("hp", 300)), ms=300, fo=.1, fi=.005)]], contact=0, want=-23, near=9, far=80, longest=1.4, crest=16, wobble=0)
shot("phone_pick", F, "the receiver of a desk phone is lifted", [[L(559475, .10, .5, .137, small)], [L(559475, 2.09, 2.6, 2.123, small)]], want=-23, near=6, far=35, longest=.4, crest=17)
shot("phone_hang", F, "the receiver is put down", [[L(559475, 4.50, 5.0, 4.540, small)], [L(559475, 6.27, 6.8, 6.312, small)]], want=-22, near=6, far=40, longest=.4, crest=17)
shot("phone_dead", F, "the line is dead: the tone out of the receiver", [[L(610144, .46, 1.12, .60, E(("hp", 250), ("lp", 3400)), fo=.02, fi=.01)]], contact=0, want=-32, near=4, far=16, longest=.7, crest=12, wobble=0)

# ---- beeps of real devices
shot("beep_key", F, "a number pad: one key", [[L(668982, .84, 1.12, .874, E(("hp", 700)), fo=.03)], [L(668982, 3.04, 3.32, 3.066, E(("hp", 700)), fo=.03)], [L(668982, 9.63, 9.90, 9.674, E(("hp", 700)), fo=.03)]], contact=.01, want=-29, near=6, far=35, longest=.28, crest=12, wobble=0)
shot("beep_code", F, "a door panel: 1 2 one key, 3 wrong, the long buzz", [[L(610103, .60, .93, .685, E(("hp", 500), ("high", 9000, -3)), fo=.03)], [L(610103, 1.46, 1.85, 1.529, E(("hp", 500), ("high", 9000, -3)), fo=.03)], [L(610103, 1.98, 2.9, 2.029, E(("hp", 200), ("high", 7000, -5)), fo=.04)]], contact=.01, want=-28, near=6, far=45, longest=.9, crest=13, wobble=0)
shot("card_lock", F, "an electric door lock lets go: two clacks", [[L(262277, 3.96, 5.1, 4.01, small)], [L(262277, 4.85, 5.1, 4.884, small)]], contact=.02, want=-22, near=7, far=50, longest=1.0, crest=17)
shot("safe_motor", F, "the small motor of an electronic lock, bolts move, 1.6 s", [[L(612274, .26, 1.9, 1.215, small, ms=950)]], contact=0, want=-27, near=6, far=40, longest=1.65, crest=18, wobble=.02)
shot("cam_lens", F, "the lens of a camera turns", [[L(154795, .08, 1.08, .463, E(("hp", 300), ("high", 8000, -4)), ms=380, fo=.1)], [L(154795, 2.02, 3.10, 2.088, E(("hp", 300), ("high", 8000, -4)), ms=60, fo=.1)]], contact=0, want=-29, near=6, far=40, longest=1.1, crest=17)

# ---- locks
PIN = [8.883, 11.238, 19.478, 21.614, 23.739, 35.613]
shot("pick_pin", F, "a pin of a lock jumps up: one small click", [[L(595660, h - .012, h + .09, h, lock, fo=.04)] for h in PIN], contact=.01, want=-24, near=5, far=25, longest=.12, crest=19)
shot("pick_scrape", F, "a pick feels along the pins", [[L(595660, a, b, (a + b) / 2, E(("hp", 1200), ("high", 10000, -4)), ms=500 * (b - a), fo=.08, fi=.02)] for a, b in ((19.66, 20.66), (21.8, 22.74), (23.96, 25.0), (37.9, 39.0))], contact=0, want=-33, near=4, far=16, longest=1.1, crest=20)
shot("pick_slip", F, "the pick slips off, the pins fall back", [[L(595660, 23.28, 23.69, 23.4, lock, ms=120)], [L(595660, 26.42, 26.74, 26.5, lock, ms=80)]], contact=0, want=-25, near=5, far=25, longest=.42, crest=19)
shot("key_turn", F, "a key turns in a lock", [[L(574204, 10.88, 11.5, 11.1, lock, ms=220)], [L(574204, 29.2, 29.45, 29.3, lock, ms=100)], [L(574204, 31.0, 31.7, 31.3, lock, ms=300)]], contact=0, want=-23, near=6, far=35, longest=.7, crest=18)
shot("lock_open", F, "1 a key opens a padlock, 2 the padlock lands on stone", [[L(445779, 6.70, 8.2, 6.790, E(("hp", 200), ("high", 10000, -3)))], [L(265014, 16.29, 17.05, 16.328, E(("hp", 150), ("high", 8000, -4)), fo=.3)]], contact=.10, want=-20, near=7, far=60, longest=1.55, crest=17)
shot("keys", F, "a bunch of keys: 1 2 3 in the hand, 4 falls", [[L(552161, 1.1, 2.1, 1.5, small, ms=400, fo=.2)], [L(552161, 4.4, 5.3, 4.9, small, ms=500, fo=.2)], [L(552161, 6.4, 7.0, 6.6, small, ms=200, fo=.2)], [L(552161, 10.3, 11.2, 10.5, small, ms=100, fo=.2)]], contact=0, want=-26, near=6, far=35, longest=1.0, crest=19)
