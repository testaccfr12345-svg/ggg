"""Beds that make a place tense, in HitPlaces: real machines and wind of that place, no melody, no instrument, no heart. Mix puts them under everything: `low` = steady, `beat` = has a pulse.
A small speaker has nothing under 200 Hz, so every one of them also has something in the middle."""
from kit import E, L, loop, pattern

F = "HitPlaces"

loop("tone_mains", F, "Mission 1, low: a transformer at night", 641208, 10.0, 9, fx=E(("hp", 45), ("lp", 1600)), want=-31)
loop("tone_train", F, "Mission 1, pulse: a goods train on the bridge", 455775, 4.0, 10, cross=1.5, fx=E(("hp", 45), ("lp", 1300)), want=-26)
loop("tone_ship", F, "harbour, low: the engine of a ship that lies there", 454009, 13.5, 9, fx=E(("hp", 40), ("lp", 900)), want=-30)
loop("tone_screw", F, "harbour, pulse: the shaft of the ship, a knock every 1.4 s", 253606, 2.5, 9.52, cross=1, fx=E(("hp", 45), ("lp", 1600)), want=-26)
loop("tone_cables", F, "roofs, low: wind in an aerial and its wire", 147599, 103.0, 12, fx=E(("hp", 50), ("lp", 2000)), want=-30)
loop("tone_mast", F, "roofs, pulse: a rope beats on its mast", 640689, 47.0, 12, cross=1, fx=E(("hp", 90), ("high", 6000, -4)), want=-28)
loop("tone_fan", F, "garage, low: the big fan", 629933, 27.5, 9, fx=E(("hp", 40), ("lp", 1500)), want=-30)
loop("tone_hum", F, "money house, low: air shafts of a big house", 451924, 48.0, 10, fx=E(("hp", 40), ("lp", 1400)), want=-31)
loop("tone_press", F, "money house, pulse: the printing press through a wall", 490547, 11.45, 8.95, cross=.4, fx=E(("hp", 45), ("lp", 900)), want=-26)
loop("tone_counter", F, "money house, pulse: the counting machine", 595041, .3, 2.8, cross=.3, fx=E(("hp", 120), ("lp", 2200)), want=-30)
loop("tone_wind", F, "villa and church, low: the storm in an old house", 202519, 52.5, 14, fx=E(("hp", 45), ("lp", 1500)), want=-30, even=.4)
loop("tone_clock", F, "ticking, louder than it should be", 323626, 6.8, 6, cross=.3, fx=E(("hp", 90), ("lp", 4000)), want=-30)
CLANK, SHUT = E(("hp", 90), ("high", 5000, -5)), E(("hp", 50), ("high", 5000, -5))
# one blade of the fan touches its cage, once a turn
pattern("tone_blades", F, "garage, pulse: one blade of the fan touches its cage", 9.0, [(.05 + k * .6, L(545519, *((5.10, 5.34, 5.122), (7.25, 7.42, 7.359), (5.34, 5.60, 5.393))[k % 3], CLANK, g=(0, -2, -1, -3)[k % 4], fo=.08)) for k in range(15)], also=[(452291, 46.5, 2, E(("hp", 45), ("lp", 1500)))], want=-27)
BEAT = ((.10, 0, 0), (.52, 2, -3), (2.85, 1, -1), (5.30, 0, -2), (5.75, 2, -5), (7.90, 1, 0), (8.45, 2, -4), (10.60, 0, -1))
pattern("tone_shutter", F, "villa, pulse: a shutter beats in the storm", 13.0, [(t, L(407313, *((.38, 1.1, .427), (8.38, 9.2, 8.442), (4.12, 4.45, 4.166))[k], SHUT, g=g, fo=.25)) for t, k, g in BEAT], also=[(171084, 28.5, -8, E(("hp", 60), ("lp", 1200)))], want=-26)
