# All sounds of THE HIT, Chapter 1

Made by `audio/tools/build.py`, do not type in here. Play one: `Mix.at(where, "name", { take = 1 })`, one that keeps sounding: `Mix.loop(where, "name")`, in a map: attribute `Noise = "name"`.
Start and length in seconds inside the file. Loud = measured in the finished file: short ones the loudest tenth of a second, long ones LUFS. Peak = true peak in dB, nothing over 0. At the ear = how loud it is when you stand beside it (that is where `volume` comes from). Near / far in studs, empty = in your own hands or in your head.

| file | seconds | kB | sound names | what |
|---|---|---|---|---|
| `HitMoves` | 60.35 | 377 | 26 | foley of a gym bag, coats, shoes, a blade on wood and metal, stays in the memory, mono |
| `HitThings` | 43.84 | 370 | 13 | doors, glass, metal, wood, boxes, bottles, stays in the memory, mono |
| `HitSteps` | 76.8 | 421 | 12 | footsteps, uploaded on 22 December: `step_concrete` tile wood metal gravel water grass dirt sand snow carpet gear, 8 takes each |

## HitMoves

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `fight_hit` | fist on the body | 0 / 0.5 · 0.65 / 0.5 · 1.3 / 0.5 · 1.95 / 0.47 · 2.6 / 0.5 | -18.8 | -3.1 | -18 | 8 / 6 |
| `fight_high` | fist on the guard or the head: higher, shorter | 3.25 / 0.38 · 3.8 / 0.38 · 4.35 / 0.38 · 4.9 / 0.38 | -19.9 | -3.1 | -18.5 | 8 / 6 |
| `fight_block` | fist on a forearm: dull, cloth | 5.45 / 0.36 · 6 / 0.36 · 6.55 / 0.36 | -20.1 | -2.8 | -18 | 8 / 5 |
| `fight_swing` | a sleeve through the air | 7.1 / 0.5 · 7.75 / 0.48 · 8.4 / 0.4 · 8.95 / 0.49 · 9.6 / 0.39 | -22.2 | -3.2 | -25 | 6 / 25 |
| `fight_fence` | somebody is pushed into a wire fence | 10.15 / 1.55 · 11.85 / 1.5 · 13.5 / 1.24 | -15.1 | -2.9 | -15 | 8 / 7 |
| `slam_wall` | a man against a brick wall: low, no crack | 14.9 / 0.7 · 15.75 / 0.7 · 16.6 / 0.61 | -16.6 | -2.9 | -16.5 | 8 / 6 |
| `slam_boom` | a man against big metal: dumpster, truck, roll door | 17.4 / 1.59 · 19.15 / 1.5 | -15.2 | -2.9 | -15.5 | 1 / 8 |
| `fight_fall` | a man goes down: weight, then cloth | 20.85 / 0.49 · 21.5 / 0.85 · 22.5 / 0.62 · 23.3 / 0.56 | -19.8 to -19.1 | -3 | -18 | 8 / 5 |
| `hand_metal` | a palm on a rail, a pole, a gun | 24.05 / 0.45 · 24.65 / 0.45 · 25.25 / 0.45 | -14.7 | -3 | -22 | 6 / 35 |
| `breath` | air only, no voice: 1 in, 2 out, 3 short through the nose, 4 calm | 25.85 / 1.15 · 27.2 / 1.56 · 28.95 / 0.95 · 30.1 / 1.6 | -15.3 | -3.7 | -34 | 4 / 12 |
| `splash` | 1 2 a boot or a thing in a puddle, 3 a body in water | 31.85 / 0.9 · 32.9 / 0.83 · 33.9 / 0.86 | -19.7 | -3.3 | -19 | 8 / 5 |
| `cloth_grab` | a hand closes on a jacket, quick pull | 34.95 / 0.49 · 35.6 / 0.26 · 36.05 / 0.27 · 36.5 / 0.45 | -19.7 | -3 | -24 | 6 / 25 |
| `cloth_struggle` | jackets rub while two men wrestle, no beginning and no end | 37.1 / 1.57 · 38.85 / 1.58 | -20.3 | -3.4 | -27 | 6 / 25 |
| `leather_creak` | a leather jacket under tension | 40.6 / 1.29 · 42.05 / 1.3 | -19.7 | -3.1 | -30 | 6 / 2 |
| `shoe_scuff` | a sole turns or slides on gritty ground | 43.5 / 0.33 · 44 / 0.32 · 44.5 / 0.2 · 44.85 / 0.41 | -23.6 to -22.5 | -2.5 | -27 | 6 / 3 |
| `knife_out` | a knife leaves its sheath: one short slide of steel, no ringing | 45.45 / 0.31 · 45.95 / 0.26 · 46.4 / 0.37 | -19.5 | -2.3 | -24 | 6 / 25 |
| `knife_in` | the knife goes back | 46.95 / 0.2 · 47.3 / 0.3 | -21.1 | -3 | -27 | 6 / 25 |
| `knife_grip` | the knife is picked up or turned in the hand | 47.8 / 0.42 · 48.4 / 0.45 | -15.5 | -3 | -28 | 6 / 2 |
| `knife_pull` | arm and sleeve pull away: cloth and air | 49 / 0.43 | -16.5 | -3.4 | -27 | 6 / 25 |
| `knife_swish` | slash or stab in the air: sleeve, a little blade | 49.6 / 0.42 · 50.2 / 0.34 · 50.7 / 0.45 | -17.1 | -3.4 | -26 | 6 / 25 |
| `knife_metal` | blade on metal | 51.3 / 0.44 · 51.9 / 0.46 | -15.5 | -3 | -20 | 8 / 6 |
| `knife_stone` | blade scrapes on brick | 52.55 / 0.8 · 53.5 / 0.8 | -20.3 | -2.9 | -22 | 6 / 45 |
| `knife_wood` | the knife goes into the lid of a crate: one dull knock | 54.45 / 0.33 · 54.95 / 0.37 · 55.5 / 0.37 · 56.05 / 0.36 | -19.6 to -19 | -3 | -21 | 14 / 13 |
| `knife_wood_out` | the knife is pulled out of wood | 56.6 / 0.37 · 57.15 / 0.39 | -23.4 | -4.4 | -26 | 6 / 3 |
| `knife_body` | blade on a jacket: dull knock and cloth | 57.7 / 0.4 · 58.25 / 0.4 | -19.2 | -3.1 | -19 | 8 / 45 |
| `rope_cut` | the knife saws through a rope, three strokes, it lets go at .96 | 58.8 / 1.45 | -21.2 | -3.4 | -21 | 8 / 4 |

## HitThings

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `prop_bottle` | a glass soda bottle is hit or kicked, stays whole | 0 / 0.61 · 0.8 / 0.88 · 1.85 / 0.47 · 2.5 / 0.3 | -20.4 | -3.2 | -20 | 8 / 6 |
| `prop_bottle_break` | a soda bottle bursts on stone | 2.95 / 0.95 · 4.05 / 0.91 · 5.15 / 0.67 · 6 / 0.9 | -13.6 | -2.5 | -14 | 8 / 9 |
| `prop_glass` | a window pane or lamp glass breaks, pieces land | 7.1 / 1.1 · 8.35 / 0.97 · 9.5 / 1.08 · 10.75 / 0.86 | -15.4 | -2.2 | -14 | 12 / 13 |
| `prop_shards` | a boot on broken glass | 11.8 / 0.49 · 12.45 / 0.3 · 12.95 / 0.44 · 13.55 / 0.56 | -23 to -22.3 | -3.3 | -27 | 6 / 3 |
| `prop_lamp` | a lamp is shot out: the glass pops, a short fizz of current, then nothing | 14.3 / 0.89 · 15.35 / 1 · 16.5 / 0.84 | -15.5 | -2.9 | -15 | 1 / 1 |
| `prop_can` | a metal trash can is hit | 17.5 / 0.63 · 18.3 / 0.58 · 19.05 / 0.7 · 19.9 / 0.59 | -16.5 | -2.7 | -15 | 8 / 9 |
| `prop_dumpster` | a big steel dumpster is hit, or its lid falls | 20.65 / 1.05 · 21.85 / 0.97 · 23 / 1.04 | -13.1 | -2.8 | -13 | 1 / 11 |
| `prop_drum` | an oil drum is hit | 24.2 / 0.83 · 25.2 / 0.89 · 26.25 / 0.83 | -14.8 | -3.4 | -15 | 8 / 9 |
| `hit_metal` | a bullet into sheet metal, a pipe, a car | 27.25 / 0.65 · 28.05 / 0.65 · 28.85 / 0.65 · 29.65 / 0.65 · 30.45 / 0.65 | -16.4 | -3.2 | -16 | 8 / 9 |
| `sheet_clang` | a loose metal sheet under a boot | 31.25 / 1.28 · 32.7 / 0.56 | -15 | -2.8 | -15 | 1 / 1 |
| `prop_box` | a cardboard box is kicked or put down | 33.45 / 0.37 · 34 / 0.63 · 34.8 / 0.49 · 35.45 / 0.64 | -19.3 | -3 | -20 | 8 / 5 |
| `prop_wood` | a pallet or crate is hit, planks fall | 36.25 / 0.86 · 37.3 / 0.63 · 38.1 / 0.8 · 39.1 / 0.89 | -17.4 | -2.8 | -17 | 8 / 7 |
| `prop_door` | metal door: 1 opens, 2 falls shut, 3 slams | 40.15 / 1.12 · 41.45 / 0.86 · 42.5 / 1.24 | -16.1 | -2.9 | -16 | 1 / 9 |
