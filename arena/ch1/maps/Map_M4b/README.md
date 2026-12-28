# Map_M4b: the ride (Mission 4, beats `ride` and `signal`)
Rosa's van stands still at 0,0,0 (front to -z). The street, the bridge and three cars move behind its open back doors. **Stage: grey with final measures and first light**, the look comes next.

![top view](top.png)

## Files
| file | what |
|---|---|
| `make_layout.py` > `layout.json` | all numbers: pieces, houses, lamps, cars, marks, uses. Change here, run, build |
| `make_meshes.py` > `assets/files/M4b_*.fbx` | bent road, bridge, heaps of salt (Blender through tools/seat.py), then `tools/assets.py add` |
| `build/54_map_m4b.lua` | builds the map · `src/shared/Look/Map_M4b.lua` light in the form of AlleyData |
| `src/shared/StreetLoop.lua` | moves everything. Flags, events and functions stand at its head |
| `tests/` | `ride_server.lua` the ride in short, `shoot_*.lua` a real AKM hits the moving cars, pause, new try, `walk_client.lua` walks to all marks while it drives · `draw_top.py` draws top.png |

## How the mission drives it
It starts by itself with the map (small client script in `Fx`). The mission only sets flags and hears events. After a fall the flags of the checkpoint bring the right street, speed and cars back, `ride:hit` counts from 0 again.
```lua
ride = {
  enter = { { "checkpoint", "VAN" }, { "ride", "on", seat = "Gunner", stand = true, limit = 70 }, { "flag", "loop", "go" } },
  on = {
    ["ride:slam"]  = { again = true, ... },                         -- Rosa calls the bend (2 s and about 34 s after "go"), doors shut for 3 s
    ["ride:open"]  = { { "flag", "loop_Car1", "near" } },           -- the doors fall open: two headlamps thirty studs behind
    ["after:38"]   = { { "flag", "loop_Car2", "side" } },           -- not with letGo. Comes out of the next side street within 6 s
    ["after:58"]   = { { "flag", "loop_road", "bridge" } },         -- event ride:bridge 3 to 8 s later
    ["ride:bridge"]= { { "checkpoint", "BRIDGE" }, { "flag", "loop_Black", "come" } },
    ["after:71"]   = { { "flag", "loop_Black", "ram" } },           -- ride:ram:Black at once, the blow 1.4 s later: HOLD the strap (use:strap)
    ["ride:rammed:Black"] = { { "shake", 0.8 }, { "wait", 2 }, { "flag", "loop", "brake" } },   -- his grille comes to 7 to 9 studs, bullets count double
    ["broke:Black"]= { { "flag", "loop", "slow" }, { "go", "signal" } },
    ["ride:hit:3"] = { ... back to the checkpoint ... },
  } }
signal = { ... { "flag", "loop_road", "streets" }, use:doors sets loop_shut, { "flag", "capfloor" } shows the cap, use:capfloor then { "flag", "capfloor", false }, { "flag", "tower" } and { "flag", "loop", "stop" } on arrival }
```
Do not spawn soldiers on this map: men stand still in the world, the street does not. Only Rosa (`VanDriver`) and the driver of the black car (seat `SeatD`, later `Stand`: the car carries him).

## The street
| piece | studs | what you see | side street |
|---|---|---|---|
| Market | 180 | closed stalls, strings of bulbs, the folded yellow awning of the square | right, u 92 |
| BendA | 168, left 62 degrees | blind wall of the old cinema square behind the bend, a red line of neon | |
| Rail | 180 | freight line over the road, 34 studs of dark with green tubes | right, u 142 |
| BendB | 168, right 62 degrees | three terraces of houses up the hill | |
| Salt | 180 | fences, pale heaps of salt, belt, cold flood lamp | left, u 24 |
| Head | 60 | two stone towers, end of the land | |
| Span1 to 4 | 180 each | steel bridge, a beam overhead every 18 studs, cold lamps, black water | |
Second round: every piece turned round, left becomes right (10 different views). 640 of 876 studs stand at a time, so no piece is ever seen twice. Speed 62 studs/s straight, about 40 in a bend.
Road 32 wide, kerb 0.5, pavement to 24.5, houses from there. Lamps every 44 to 46 studs: StreetLoop hands 5 real lights (2 to 4 on weaker phones) from lamp to lamp.
**For the look step:** a piece is a Model in `Loop`, its pivot is where it begins, all parts in it move. Better few large meshes than many parts: every part costs time each picture (now 45 to 75 per piece, 14 per span). Parts named `Light` are places for the lights. No light, no collision, no Flag in a piece.

## Places
| marks | |
|---|---|
| stand in the van (floor y 2.35) | `PlayerStart` `VAN` (checkpoint) `Gunner` `BRIDGE` (checkpoint) `GunnerDeep` `Strap` `VanIn` `VanMiddle` `SitFloor` |
| seats (mark on the seat) | `VanDriver` = `SeatDriver`, `SeatPassenger`, `SeatMiddle` (Elena later), `BenchL` `BenchL2` `BenchR` `BenchR2` |
| of the script | `RoadCar1` `RoadCar2` `RoadBlack` (only for reference: the cars drive by flags) |
| lanes | `LaneNearL` `LaneNearR` `LaneMidL` `LaneMidR` `LaneFar` `RamAt` `FallBack1` `FallBack2` `BlackStops` |
| cameras (looks along the mark) | `CamBehind` `CamRoad` `CamRam` `CamCab` `CamSide` `CamBridge` `CamInside` |

Areas: `VAN` whole cargo room, `REAR` its last 4 studs, `CAB`. Paths (only drawn lanes): `LaneL` `LaneR` `Ram`.

| use | word | |
|---|---|---|
| `doors` | PULL | sets `loop_shut` by itself |
| `strap` | HOLD | on the wall at his left hand, can be used again |
| `capfloor` | PICK UP | Marco's cap, visible while the flag `capfloor` is set |
| `window` | KNOCK | pane to the cab, spare |

| in `Moving` | |
|---|---|
| `Van` | RosaVan. Back doors and wheels belong to StreetLoop. Seats `SeatD` `SeatP` |
| `Car1` `Car2` (sedans), `Black` (no lamps) | bullet boxes `Radiator` (8 hits), `TireL` `TireR` (both = out), `Shell`, `Cabin` (stops every bullet before the men). Until its first ram the black one always keeps 3 hits |
| `Strap`, `CapFloor` (flag `capfloor`), `ChurchTower` (flag `tower`, before the windshield) | |

Lamps: `V1` = room lamp of the van (Lights). All others move and belong to the pieces.

## How a hit on a moving car counts
The cars move only on the player's screen, so the server can not know where they are, and with a Humanoid in the car the gun would draw a red puff. So the gun's own ray hits the box on the screen, `GunFx.hit` (all guns report there what is no man) and `RS.Struck "bullet"` both end in `StreetLoop.bullet`, one bullet counts once, a shell of buckshot at most twice. The director hears `shotAt:Car1`, `broke:Car1`. The boxes are 0.9 see-through and not drawn: sparks, but no bullet hole that hangs in the air.
