"""Beds that make a place tense, in HitPlaces: real machines and wind of that place, no melody, no instrument, no heart. Mix puts them under everything: `low` = steady, `beat` = has a pulse.
A small speaker has nothing under 200 Hz, so every one of them also has something in the middle."""
from kit import E, loop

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
