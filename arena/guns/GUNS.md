# THE HIT guns

Picked by the user from the Rustudio kit "THE COMPREHENSIVE GUNK KIT, BIG UPDATE 1".

| Gun | File | Kit name | Role |
|---|---|---|---|
| USP Compact | `models/USP_Compact.lua` | H&K USP COMPACT | Starter pistol (Rookie, Mission 1) |
| AKM | `models/AKM.lua` | AKM | Main rifle (Mission 2) |
| Mini Uzi | `models/MiniUzi.lua` | MINI UZI, COLLAPSED STOCK | SMG (Mission 3) |
| Remington 870 | `models/Remington870.lua` | REMINGTON 870, PICATINNY RAIL | Shotgun (Mission 4) |
| Desert Eagle .357 | `models/DesertEagle357.lua` | DESERT EAGLE MARK XIX L5, .357 | Strong pistol (Mission 5) |
| Gold Desert Eagle | `models/DesertEagle357_Gold.lua` | same, painted gold | Vargo's gun (Mission 6) |

## Where they are saved
- Phone: `Documents/TheHit_Guns.rbxl` (workspace.TheHit_Guns, all 6 models)
- GitHub: `arena/guns/models/*.lua` = every part as data (size, position, colour, mesh id). Muzzle points -Z, up is +Y, pivot at the centre.
- Rebuild: `python3 arena/guns/models/gun_models_build.py [names]` prints a run_luau (edit) call that builds them with `gun_model_lib.lua` (`buildGunModel(data, cf, parent)`).
- Pictures: `gun_kit_options.png` (all candidates), `gun_picks.png` (the picks).
