"""HitPlaces: small machines, water and rain at their places, mono. A map gives a part the attribute Noise = name, City does the rest."""
from kit import E, loop, same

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
loop("spot_fan", F, "a fan in a wall", 18619, 15.0, 6, fx=E(("hp", 90), ("bell", 1578, -26, 40), ("bell", 3155, -10, 40), ("high", 7000, -4)), want=-31, near=7, far=45)
loop("spot_steam", F, "steam comes out of a grate", 265013, 29.0, 6, fx=E(("hp", 300), ("high", 9000, -4)), want=-36, near=6, far=35)
same("steam_hiss", "spot_steam", "a cooler or a pipe has a hole", want=-24, near=9, far=80)
loop("spot_fire", F, "a small fire", 186316, 19.0, 10, fx=E(("hp", 90), ("low", 160, -6), ("high", 9000, -2)), want=-29, near=7, far=50)
