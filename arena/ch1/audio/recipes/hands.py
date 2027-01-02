"""What hands do with small things: phone, locks, a safe, keys, paper, coins, switches, a radio.
HitClicks (in the memory) = what has to land on a frame. HitHands (read from the disk, good quality) = what may come a few hundredths late.
Beeps are real devices. The safe and the padlock are real locks, very near."""
from kit import E, L, clean, dry, shot

F, QUICK = "HitHands", "HitClicks"
small, click = E(("hp", 150), ("high", 8000, -3)), E(("hp", 90), ("high", 9000, -3))
lock, fine = E(("hp", 300), ("high", 10000, -3)), E(("hp", 700), ("high", 10000, -4))
paper = E(("hp", 200), ("high", 9000, -3))

# ---- phone
shot("phone_buzz", F, "your phone buzzes in the hand or in the pocket", [[L(515295, .0, 1.1, .5, E(("hp", 120)), ms=500, fo=.05, fi=.01)]], contact=0, want=-25, near=6, far=35, longest=1.1, crest=17, wobble=0)
shot("phone_buzz_wood", F, "a phone buzzes on wood", [[L(369839, .36, 1.6, .8, E(("hp", 120)), ms=440, fo=.05, fi=.01)]], contact=0, want=-23, near=8, far=60, longest=1.3, crest=17, wobble=0)
shot("phone_ring", F, "a mobile phone rings once, 1.1 s", [[L(620991, .04, 1.35, .339, E(("hp", 300)), ms=300, fo=.1, fi=.005)]], contact=0, want=-23, near=9, far=80, longest=1.4, crest=16, wobble=0)
shot("phone_pick", QUICK, "the receiver of a desk phone is lifted", [[L(559475, .10, .5, .137, small)], [L(559475, 2.09, 2.6, 2.123, small)]], want=-23, near=6, far=35, longest=.4, crest=17)
shot("phone_hang", QUICK, "the receiver is put down", [[L(559475, 4.50, 5.0, 4.540, small)], [L(559475, 6.27, 6.8, 6.312, small)]], want=-22, near=6, far=40, longest=.4, crest=17)
shot("phone_dead", F, "the line is dead: the tone out of the receiver", [[L(610144, .862, 1.50, .89, E(("hp", 250), ("lp", 3400)), fo=.02, fi=.01)]], contact=0, want=-32, near=4, far=16, longest=.7, crest=12, wobble=0)

# ---- beeps of real devices
shot("beep_key", QUICK, "a number pad: one key", [[L(668982, .84, 1.12, .874, E(("hp", 700)), fo=.03)], [L(668982, 3.04, 3.32, 3.066, E(("hp", 700)), fo=.03)], [L(668982, 9.63, 9.90, 9.674, E(("hp", 700)), fo=.03)]], contact=.01, want=-29, near=6, far=35, longest=.28, crest=12, wobble=0)
shot("beep_code", QUICK, "a door panel: 1 2 one key, 3 wrong, the long buzz", [[L(610103, .60, .93, .685, E(("hp", 500), ("high", 9000, -3)), fo=.03)], [L(610103, 1.46, 1.85, 1.529, E(("hp", 500), ("high", 9000, -3)), fo=.03)], [L(610103, 1.98, 2.9, 2.029, E(("hp", 200), ("high", 7000, -5)), fo=.04)]], contact=.01, want=-28, near=6, far=45, longest=.9, crest=13, wobble=0)
shot("card_lock", QUICK, "an electric door lock lets go: two clacks", [[L(262277, 3.96, 5.1, 4.01, small)], [L(262277, 4.85, 5.1, 4.884, small)]], contact=.02, want=-22, near=7, far=50, longest=1.0, crest=17)
shot("safe_motor", F, "the small motor of an electronic lock, bolts move, 1.6 s", [[L(612274, .26, 1.9, 1.215, small, ms=950)]], contact=0, want=-27, near=6, far=40, longest=1.65, crest=18, wobble=.02)
shot("cam_lens", F, "the lens of a camera turns", [[L(154795, .08, 1.08, .463, E(("hp", 300), ("high", 8000, -4)), ms=380, fo=.1)], [L(154795, 2.02, 3.10, 2.088, E(("hp", 300), ("high", 8000, -4)), ms=60, fo=.1)]], contact=0, want=-29, near=6, far=40, longest=1.1, crest=17)

# ---- locks
PIN = [8.883, 11.238, 19.478, 21.614, 23.739, 35.613]
shot("pick_pin", QUICK, "a pin of a lock jumps up: one small click", [[L(595660, h - .012, h + .09, h, lock, fo=.04)] for h in PIN], contact=.01, want=-24, near=5, far=25, longest=.12, crest=19)
shot("pick_scrape", F, "a pick feels along the pins", [[L(115528, a, b, (a + b) / 2, E(("hp", 900), ("high", 9000, -4)), ms=500 * (b - a), fo=.08, fi=.02)] for a, b in ((2.95, 3.9), (9.3, 10.4), (11.62, 12.6), (19.5, 20.6))], contact=0, want=-32, near=4, far=16, longest=1.1, crest=20)
shot("pick_slip", QUICK, "the pick slips off, the pins fall back", [[L(595660, 23.28, 23.69, 23.4, lock, ms=120)], [L(595660, 26.42, 26.74, 26.5, lock, ms=80)]], contact=0, want=-25, near=5, far=25, longest=.42, crest=19)
shot("key_turn", QUICK, "a key turns in a lock", [[L(574204, 10.88, 11.5, 11.1, lock, ms=220)], [L(574204, 29.2, 29.45, 29.3, lock, ms=100)], [L(574204, 31.0, 31.7, 31.3, lock, ms=300)]], contact=0, want=-23, near=6, far=35, longest=.7, crest=18)
shot("lock_open", F, "1 a key opens a padlock, 2 the padlock lands on stone", [[L(445779, 6.70, 8.2, 6.790, E(("hp", 200), ("high", 10000, -3)))], [L(265014, 16.29, 17.05, 16.328, E(("hp", 150), ("high", 8000, -4)), fo=.3)]], contact=.10, want=-20, near=7, far=60, longest=1.55, crest=17)
shot("keys", F, "a bunch of keys: 1 2 3 in the hand, 4 falls", [[L(552161, 1.1, 2.1, 1.5, small, ms=400, fo=.2)], [L(552161, 4.4, 5.3, 4.9, small, ms=500, fo=.2)], [L(552161, 6.4, 7.0, 6.6, small, ms=200, fo=.2)], [L(552161, 10.3, 11.2, 10.5, small, ms=100, fo=.2)]], contact=0, want=-26, near=6, far=35, longest=1.0, crest=19)

DIAL = [1.853, 4.470, 8.090, 10.989, 14.985, 16.028, 21.976]
dial, behind = E(("hp", 500), ("high", 9000, -4)), E(("hp", 90), ("low", 600, 7), ("high", 4000, -6))
shot("dial_tick", QUICK, "the dial of a safe goes one mark further", [[L(115528, h - .012, h + .075, h, dial, fo=.04)] for h in DIAL], contact=.01, want=-31, near=4, far=16, longest=.1, crest=20)
shot("dial_deep", QUICK, "the right number: the same mark, deeper, something heavy moves behind it", [[L(115528, h - .012, h + .09, h, behind, semi=-6, fo=.06), L(574204, 10.89, 11.0, 10.912, E(("hp", 60), ("lp", 1100)), semi=-3, g=2, fo=.06)] for h in (4.470, 14.985, 21.976)], contact=.02, want=-24, near=5, far=20, longest=.18, crest=18)
shot("safe_open", F, "the handle goes round, the bolts come out of the wall of the safe", [[L(184843, .55, 2.2, 1.517, E(("hp", 50), ("high", 8000, -3)), ms=950, fo=.15)]], contact=0, want=-19, near=7, far=70, longest=1.65, crest=15)
shot("safe_door", F, "a heavy steel door: 1 swings open, 2 falls shut", [[L(445099, 1.05, 2.6, 1.669, E(("hp", 45), ("high", 6000, -4)), ms=580, fo=.3)], [L(445099, .19, 1.05, .371, E(("hp", 45), ("high", 7000, -3)), ms=130, fo=.25)]], contact=.05, want=-17, near=8, far=90, longest=1.6, crest=14)

# ---- paper, coins, a bag
shot("paper", F, "1 a sheet is unfolded, 2 folded again, 3 something is taken out of an envelope", [[L(344369, 9.75, 11.6, 10.8, paper, ms=1000, fo=.3, fi=.02)], [L(344369, 12.2, 13.7, 12.733, paper, ms=560, fo=.3, fi=.02)], [L(341805, .6, 2.4, 1.8, paper, ms=1200, fo=.3, fi=.02)]], contact=0, want=-27, near=5, far=22, longest=1.85, crest=20)
shot("coin_box", F, "a coin goes into a box: slot, fall, still", [[L(637369, .03, 1.85, .045, E(("hp", 250), ("high", 9000, -3)), fo=.3)]], contact=.02, want=-23, near=6, far=45, longest=1.85, crest=18, wobble=.02)
shot("coin_down", QUICK, "a coin on a table: 1 falls, 2 is put down", [[L(510735, .54, 1.4, .564, E(("hp", 200), ("high", 9000, -3)), fo=.25)], [L(510735, .54, .72, .564, E(("hp", 200), ("high", 8000, -4)), fo=.06)]], contact=.02, want=-26, near=5, far=30, longest=.85, crest=19)
shot("coins", F, "change falls into a tray", [[L(384700, .19, 1.68, .224, E(("hp", 200), ("high", 8000, -4)), fo=.2)]], contact=.02, want=-22, near=6, far=45, longest=1.5, crest=17)
shot("bag_down", QUICK, "a full bag is put down: 1 thrown, 2 let down", [[L(438988, 1.05, 1.6, 1.109, E(("hp", 50), ("high", 7000, -3)))], [L(272495, 2.6, 3.55, 2.669, clean(3.98, 4.12, 272495), fo=.2)]], contact=.05, want=-20, near=7, far=50, longest=.95, crest=17)
shot("bag_zip", F, "a zipper", [[L(212180, 1.64, 2.47, 2.019, E(("hp", 150), ("high", 9000, -3)), ms=370)]], contact=0, want=-25, near=5, far=30, longest=.85, crest=18)

# ---- switches, a torch, a radio
shot("switch_lamp", QUICK, "a light switch", [[L(183994, 1.42, 1.52, 1.440, click, fo=.04)], [L(183994, 3.87, 3.98, 3.892, click, fo=.04)], [L(634106, 1.47, 1.64, 1.493, click, fo=.06)], [L(634106, 7.74, 7.92, 7.759, click, fo=.06)]], contact=.015, want=-25, near=6, far=35, longest=.18, crest=20)
shot("lamp_cord", QUICK, "the cord of a lamp is pulled: click", [[L(238787, .24, .9, .332, E(("hp", 120), ("high", 8000, -3)))]], contact=.05, want=-23, near=6, far=40, longest=.7, crest=18)
shot("switch_main", QUICK, "a big switch: 1 thrown, 2 softer", [[L(131599, .12, .69, .350, E(("hp", 60))), L(583863, 1.55, 2.1, 1.744, E(("hp", 40), ("lp", 900)), g=-5)], [L(188194, 5.50, 5.95, 5.603, E(("hp", 80)))]], contact=.10, want=-17, near=10, far=110, longest=.6, crest=15)
shot("relay", QUICK, "clack: a relay lets go, the light is gone", [[L(524908, 1.0, 1.34, 1.061, E(("hp", 60), ("high", 7000, -3)))], [L(384701, .03, .5, .058, E(("hp", 60), ("high", 8000, -3)))], [L(130152, .07, .28, .10, E(("hp", 60), ("high", 7000, -3)))]], contact=.03, want=-19, near=8, far=80, longest=.45, crest=17)
shot("torch", QUICK, "a torch: 1 on, 2 off", [[L(410359, .0, .2, .034, small, fo=.05)], [L(363087, .86, 1.1, .908, small, fo=.06)]], contact=.02, want=-27, near=5, far=25, longest=.24, crest=20)
shot("radio_click", QUICK, "a hand radio: 1 somebody presses, 2 lets go", [[L(154654, 2.10, 2.34, 2.122, E(("hp", 350), ("lp", 5000)), fo=.05)], [L(154654, 8.85, 9.2, 8.869, E(("hp", 350), ("lp", 5000)), fo=.08)]], contact=.01, want=-28, near=5, far=25, longest=.35, crest=19, wobble=0)
shot("tap_mic", QUICK, "a finger taps twice on the radio at a jacket: yes", [[L(616981, 1.28, 1.5, 1.303, E(("hp", 90), ("lp", 5000)), fo=.08), L(616981, 1.71, 1.95, 1.736, E(("hp", 90), ("lp", 5000)), ms=260, fo=.1)], [L(616981, .85, 1.06, .872, E(("hp", 90), ("lp", 5000)), fo=.08), L(616981, 2.57, 2.8, 2.599, E(("hp", 90), ("lp", 5000)), g=1, ms=230, fo=.1)]], contact=.03, want=-24, near=5, far=25, longest=.5, crest=17, wobble=.02)
RING = E(("hp", 600), ("high", 8000, -4))
shot("ring_tap", QUICK, "tik: a square ring on the wood of a chair, one tap", [[L(191489, .0, .25, .007, RING, semi=s, g=-3, fo=.12), L(452621, h - .01, h + .1, h, E(("hp", 90), ("high", 3000, 6)), g=0, fo=.06)] for s, h in ((-1, 17.113), (-1.4, 14.824), (-.7, 9.038))], contact=.01, want=-20, near=9, far=90, longest=.22, crest=18, wobble=.01)
shot("coin_push", QUICK, "a coin is pushed straight on wood: a short slide, a tick", [[L(637369, .46, .70, .525, E(("hp", 900), ("high", 8000, -5)), g=-5, fi=.04, fo=.08), L(510735, .55, .68, .564, E(("hp", 200), ("high", 7000, -5)), ms=230, fo=.05)]], contact=.06, want=-28, near=5, far=30, longest=.45, crest=19, wobble=.02)
shot("phone_type", QUICK, "a thumb writes on a phone: one touch", [[L(533583, h - .012, h + .07, h, E(("hp", 120), ("high", 6000, -4)), fo=.04)] for h in (1.114, 2.143, 3.022, 3.412, 3.660)], contact=.01, want=-33, near=4, far=16, longest=.09, crest=19)
shot("keys_laptop", F, "a few keys of a laptop", [[L(511938, a, a + 1.1, a + .3, E(("hp", 120), ("high", 8000, -3)), ms=300, fo=.1, fi=.02)] for a in (2.0, 5.0, 9.0)], contact=0, want=-32, near=6, far=30, longest=1.1, crest=20)
# ---- paper and tape
shot("page", F, "a page is turned", [[L(450803, 9.05, 9.6, 9.296, paper, fo=.15)], [L(450803, 17.60, 18.15, 18.03, paper, fo=.1)], [L(450803, 20.5, 21.2, 21.004, paper, fo=.1)]], contact=.25, want=-27, near=5, far=22, longest=.75, crest=20)
shot("tape_peel", F, "a price tape comes off a tool: 1 slowly, 2 with a pull", [[L(618541, 1.15, 2.25, 1.221, E(("hp", 200), ("high", 8000, -3)), fo=.15)], [L(618541, 2.70, 3.15, 2.97, E(("hp", 200), ("high", 8000, -3)), fo=.06)]], contact=.08, want=-25, near=5, far=25, longest=1.1, crest=18)
shot("paper_fly", F, "a pile of paper flies up", [[L(389441, .30, 1.2, .474, E(("hp", 120), ("high", 9000, -3)), fo=.2)], [L(389441, .30, 1.2, .474, E(("hp", 120), ("high", 9000, -3)), semi=-2, fo=.2), L(344369, 12.2, 13.0, 12.733, paper, g=-5, ms=250, fo=.2)]], contact=.10, want=-23, near=7, far=50, longest=1.0, crest=16)
shot("money_fly", F, "bank notes fly out of a bundle", [[L(389441, .30, 1.2, .474, E(("hp", 200), ("high", 9000, -3)), semi=2.5, g=-3, fo=.2), L(40952, 1.40, 2.2, 1.43, paper, ms=40, fo=.2), L(40952, 3.95, 4.5, 3.974, paper, g=-2, ms=210, fo=.15)], [L(389441, .83, 1.6, 1.391, E(("hp", 200), ("high", 9000, -3)), semi=3, g=-4, fo=.2), L(40952, .42, 1.13, .443, paper, ms=30, fo=.2), L(40952, 2.76, 3.4, 2.777, paper, g=-2, ms=180, fo=.15)]], contact=.10, want=-24, near=7, far=50, longest=.95, crest=16)
shot("cutters", QUICK, "1 2 a wire of a fence is cut, 3 a chain", [[L(513944, 8.05, 8.45, 8.087, E(("hp", 200), ("high", 9000, -3)), fo=.2), L(371791, 4.08, 4.24, 4.163, small, g=-7, ms=-12)], [L(513944, 9.14, 9.7, 9.268, E(("hp", 200), ("high", 9000, -3)), fo=.2), L(371791, 5.0, 5.14, 5.05, small, g=-7, ms=-12)], [L(516591, .0, .95, .004, E(("hp", 60), ("high", 8000, -3)), fo=.2)]], contact=.05, want=-18, near=8, far=80, longest=.95, crest=16)
shot("charge_set", QUICK, "a heavy box with a magnet is put on wood and clicks", [[L(559475, 7.10, 7.5, 7.152, E(("hp", 60), ("high", 7000, -3))), L(584414, .6, .95, .750, E(("hp", 50), ("lp", 700)), g=-4), L(183994, 6.68, 6.76, 6.701, click, g=-6, ms=170)], [L(559475, 5.33, 5.7, 5.381, E(("hp", 60), ("high", 7000, -3))), L(584414, .6, .95, .750, E(("hp", 50), ("lp", 700)), g=-4), L(183994, 9.05, 9.14, 9.076, click, g=-6, ms=190)]], want=-21, near=7, far=50, longest=.5, crest=16)
shot("pen", F, "a pen writes", [[L(376705, a, a + 1.2, a + .3, E(("hp", 250), ("high", 8000, -3)), ms=300, fo=.15, fi=.03)] for a in (1.0, 6.0)], contact=0, want=-33, near=5, far=22, longest=1.2, crest=20)
shot("cam_notice", QUICK, "a camera on a wall has seen something: its motor stops, one short tone", [[L(154795, .10, .46, .20, E(("hp", 300), ("high", 8000, -4)), g=-6, ms=80, fo=.05), L(668982, .84, 1.06, .874, E(("hp", 700)), semi=-3, ms=430, fo=.02)]], contact=.02, want=-24, near=10, far=70, longest=.75, crest=13, wobble=0)
