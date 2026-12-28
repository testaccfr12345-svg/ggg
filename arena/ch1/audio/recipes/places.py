"""HitPlaces: small machines, water and rain at their places, mono. A map gives a part the attribute Noise = name, City does the rest."""
from kit import E, L, loop, pattern, same

F = "HitPlaces"

# ---- rain on things (City makes them follow the rain)
loop("spot_gutter", F, "a gutter runs over", 362063, 21.5, 9, fx=E(("hp", 170), ("high", 9000, -3)), want=-32, near=6, far=45)
loop("spot_drain", F, "water runs into a drain", 452300, 60.0, 9, fx=E(("hp", 120), ("high", 8000, -4)), want=-35, near=5, far=35)
loop("spot_trickle", F, "a thin trickle", 451158, 16.5, 9, fx=E(("hp", 200), ("high", 9000, -3)), want=-37, near=4, far=28)
loop("spot_metal", F, "rain on a metal sheet", 322579, 36.5, 9, fx=E(("hp", 110), ("high", 8000, -3)), want=-33, near=6, far=40)
loop("spot_roof", F, "rain on a small roof", 431349, 13.0, 9, fx=E(("hp", 90), ("high", 8000, -3)), want=-32, near=8, far=40)
loop("spot_canvas", F, "rain on an awning", 554577, 40.5, 9, fx=E(("hp", 110), ("high", 8000, -4)), want=-34, near=6, far=35)
# ---- light and current
loop("spot_neon", F, "a neon sign hums", 118340, 14.5, 5, cross=1, fx=E(("hp", 80)), want=-39, near=6, far=40)
loop("spot_mains", F, "a lamp or a box with current in it", 547900, 53.5, 6, cross=1, fx=E(("hp", 80), ("high", 5000, -8)), want=-41, near=5, far=25)
loop("spot_fan", F, "a fan in a wall", 18619, 4.5, 6, cross=1.5, fx=E(("hp", 90), ("bell", 1578, -26, 40), ("bell", 3155, -10, 40), ("high", 7000, -4)), want=-31, near=7, far=45)
loop("spot_steam", F, "steam comes out of a grate", 265013, 29.0, 6, fx=E(("hp", 300), ("high", 9000, -4)), want=-36, near=6, far=35)
same("steam_hiss", "spot_steam", "a cooler or a pipe has a hole", want=-24, near=9, far=80)
loop("spot_fire", F, "a small fire", 186316, 19.0, 10, fx=E(("hp", 90), ("low", 160, -6), ("high", 9000, -2)), want=-29, near=7, far=50)
loop("spot_tube", F, "a fluorescent tube", 637544, 17.5, 5, cross=.9, fx=E(("hp", 80)), want=-43, near=5, far=24)
loop("arc_loop", F, "current jumps, it crackles", 396470, 1.0, 3, cross=.5, fx=E(("hp", 250), ("high", 8000, -4)), want=-23, near=9, far=90)
# ---- water
loop("spot_water", F, "black water against a quay", 580642, 43.5, 9, fx=E(("hp", 90), ("high", 7000, -3)), want=-31, near=9, far=70)
loop("spot_pontoon", F, "a landing stage squeaks in the waves", 342875, 104.5, 10, fx=E(("hp", 90)), want=-34, near=9, far=80)
loop("spot_fountain", F, "a fountain", 169250, 39.0, 9, fx=E(("hp", 100), ("high", 8000, -4)), want=-32, near=9, far=60)
# ---- machines
loop("spot_ac", F, "an air conditioner in a wall", 637930, 22.0, 6, cross=1.2, fx=E(("hp", 60), ("high", 6000, -4)), want=-36, near=6, far=45)
loop("spot_fridge", F, "a fridge", 209148, 20.0, 5, cross=1, fx=E(("hp", 60)), want=-43, near=5, far=24)
loop("spot_dryer", F, "a tumble dryer turns, heard from its pipe", 188454, 10.0, 5.82, cross=.6, fx=E(("hp", 60), ("lp", 3000)), want=-33, near=7, far=50)
loop("spot_press", F, "an old printing press, one sheet every 1.8 s", 490547, 2.5, 8.95, cross=.4, fx=E(("hp", 45), ("high", 8000, -2)), want=-20, near=14, far=110)
loop("spot_counter", F, "a machine counts bank notes", 540135, .45, 3.6, cross=.35, fx=E(("hp", 150), ("high", 8000, -4)), want=-28, near=7, far=50)
loop("spot_generator", F, "a generator runs", 169940, 25.5, 6, cross=1, fx=E(("hp", 45), ("high", 7000, -3)), want=-24, near=12, far=110)
loop("spot_pump", F, "a water pump", 405104, 8.0, 6, cross=1, fx=E(("hp", 50), ("high", 7000, -3)), want=-31, near=9, far=70)
loop("spot_camera", F, "the small motor of a camera on a wall", 418013, .5, 6, cross=1, fx=E(("hp", 200), ("high", 8000, -4)), want=-41, near=4, far=24)
loop("spot_clock", F, "a clock, two ticks a second", 323626, 6.8, 6, cross=.3, fx=E(("hp", 120), ("high", 7000, -4)), want=-36, near=5, far=35)
loop("spot_timer", F, "an old spring timer runs, quick ticks", 468081, .45, 4.5, cross=.1, fx=E(("hp", 300), ("high", 9000, -4)), want=-33, near=5, far=40)
loop("spot_wipers", F, "the wipers of a van, from inside", 349188, 7.0, 7.02, cross=.5, fx=E(("hp", 60), ("high", 6000, -3)), want=-33, near=5, far=25)
loop("spot_radio", F, "an old radio between two stations: hiss and whistles, no word, no music", 583364, 32.5, 8, fx=E(("hp", 300), ("lp", 3200)), want=-37, near=5, far=30)
loop("radio_noise", F, "the hiss of a hand radio while somebody speaks", 154654, 5.3, 1.6, cross=.3, fx=E(("hp", 350), ("lp", 4000)), want=-38)
# ---- by day
loop("spot_birds", F, "sparrows in a gutter", 543827, 10.0, 9, fx=E(("hp", 1200), ("high", 9000, -4)), want=-35, near=9, far=70)
loop("spot_pigeons", F, "pigeons walk and coo", 661927, 46.5, 9, fx=E(("hp", 200), ("high", 8000, -3)), want=-35, near=8, far=50)
loop("spot_sheet", F, "wet sheets beat in the wind", 330639, 15.0, 9, fx=E(("hp", 60), ("high", 7000, -3)), want=-31, near=8, far=45)
loop("spot_wind", F, "wind goes through a gap: an open floor, a tin roof, an old window", 486599, 6.0, 9, fx=E(("hp", 90), ("lp", 2500)), want=-36, near=9, far=60, even=.4)
loop("spot_alarm", F, "an old alarm bell rings on and on", 575236, .7, 2, cross=.3, fx=E(("hp", 200), ("high", 7000, -5)), want=-21, near=18, far=240)
loop("spot_clock_tall", F, "a tall clock in a hall, slow", 125968, 1.0, 5.9, cross=.25, fx=E(("hp", 70), ("high", 6000, -4)), want=-32, near=8, far=70)
same("spot_laptop", "spot_fan", "the fan of a laptop, near", want=-45, near=4, far=18)
pattern("hum", F, "a man hums four notes at his work, then he is quiet for a while, again and again", 7.5, [(.1, L(368817, .10, 3.36, .15, E(("hp", 90), ("high", 5000, -5)), fo=.3, fi=.04))], want=-28, near=7, far=55)
