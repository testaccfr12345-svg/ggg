"""HitAir: the air of all places, stereo: two different stretches of one recording are left and right, so it is wide and never thin on a phone that adds both sides.
Rain, storm, town, harbour, square, rooms. No music, no words, nothing that comes back every few seconds."""
from kit import E, loop

F = "HitAir"

# ---- weather
loop("bed_rain_street", F, "rain on a street", 572340, (5.5, 56.5), 26, fx=E(("hp", 110), ("high", 7000, -4)), want=-28)
loop("bed_rain_alley", F, "rain between houses, gutters run", 455656, (61.0, 129.5), 24, fx=E(("hp", 90), ("low", 200, -5)), want=-28)
loop("bed_rain_roof", F, "rain on a tin roof, from below", 521841, (26.0, 55.5), 20, fx=E(("hp", 140), ("high", 6000, -2)), want=-27)
loop("bed_rain_in", F, "rain outside, you are in a room", 583939, (14.5, 35.0), 20, fx=E(("hp", 80), ("low", 200, -3), ("lp", 5500)), want=-33)
loop("bed_storm", F, "heavy rain and wind in big trees", 572340, (85.5, 30.0), 26, fx=E(("hp", 110), ("high", 5000, -2)), want=-25, also=[(204239, (62.0, 150.0), -1, E(("hp", 60), ("high", 7000, -4)))])
loop("bed_storm_in", F, "the storm outside, the wind howls at a window", 505479, (20.0, 120.0), 24, fx=E(("hp", 80), ("lp", 4500)), want=-31, also=[(202519, (30.0, 75.0), -5, E(("hp", 60), ("lp", 900)))])
# ---- outside
loop("bed_city", F, "a town at night, far away", 452521, (12.0, 58.0), 26, fx=E(("hp", 55)), want=-41)
loop("bed_day", F, "a town by day, heard from a roof, a few birds", 426894, (52.0, 101.5), 26, fx=E(("hp", 60)), want=-38, also=[(686069, (46.0, 8.5), -6, E(("hp", 300), ("high", 9000, -3)))])
loop("bed_square", F, "many people on a square, no word to understand", 504906, (15.5, 75.0), 22, fx=E(("hp", 120), ("lp", 1500), ("high", 900, -4)), want=-37)
loop("bed_harbour", F, "a big harbour on a windy night, far away", 342878, (11.0, 95.0), 24, fx=E(("hp", 40)), want=-35)
loop("bed_roofwind", F, "wind over the roofs, gusts", 632203, (20.0, 118.0), 24, fx=E(("hp", 60)), want=-34, even=.5)
loop("bed_garden", F, "a storm in big trees", 204239, (123.0, 33.0), 26, fx=E(("hp", 50), ("high", 8000, -3)), want=-31)
# ---- rooms
loop("bed_hall", F, "a big warehouse: air, fans far away", 427861, (10.0, 60.0), 16, fx=E(("hp", 45)), want=-41)
loop("bed_garage", F, "a garage under the ground, no fan", 387340, (1.5, 45.0), 16, fx=E(("hp", 45), ("lp", 3500)), want=-42)
loop("bed_church", F, "an empty church, wind at a window", 557380, (6.0, 73.5), 20, fx=E(("hp", 45)), want=-40)
loop("bed_house", F, "a house at night", 641306, (24.5, 87.5), 16, fx=E(("hp", 60)), want=-46)
loop("bed_van", F, "inside a van that drives", 646276, (60.5, 11.0), 20, fx=E(("hp", 45), ("high", 5000, -4)), want=-30)
