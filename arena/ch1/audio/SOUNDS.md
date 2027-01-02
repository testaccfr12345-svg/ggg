# All sounds of THE HIT, Chapter 1

Made by `audio/tools/build.py`, do not type in here. Play one: `Mix.at(where, "name", { take = 1 })`, one that keeps sounding: `Mix.loop(where, "name")`, in a map: attribute `Noise = "name"`.
Start and length in seconds inside the file. Loud = measured in the finished file: short ones the loudest tenth of a second, long ones LUFS. Peak = true peak in dB, nothing over 0. At the ear = how loud it is when you stand beside it (that is where `volume` comes from). Near / far in studs, empty = in your own hands or in your head.
A new sound: `audio/tools/fetch.py search "two words"` (only CC0 is shown), `fetch.py get ID=AUTHOR`, `look.py ID` (what lies where in it), one line in `audio/recipes/*.py`, `build.py NAME`, then `build.py --add FILE` and `prove.py FILE`. Needs python with numpy, scipy, pillow (and sherpa-onnx for the listening model), ffmpeg.
Numbers of the files: `assets/ids.json`, the build puts them into `ReplicatedStorage.SoundIds`. After an upload nothing else has to be done.

| file | seconds | kB | sound names | what |
|---|---|---|---|---|
| `HitMoves` | 61.7 | 375 | 28 | foley of a gym bag, coats, shoes, a blade on wood and metal, stays in the memory, mono |
| `HitThings` | 52.8 | 369 | 25 | glass, metal, wood, boxes, bottles, steel doors, guns that fall, stays in the memory, mono |
| `HitClicks` | 60.15 | 374 | 53 | switches, locks, beeps of real devices, coins, radio, what bursts, a rifle, stays in the memory, mono |
| `HitHands` | 219.1 | 1633 | 69 | phone, paper, keys, wooden doors, drawers, a safe, gates, chains, the intro film: what may come a few hundredths late, read from the disk while it plays, mono |
| `HitAir` | 389.6 | 5596 | 17 | rain, storm, town, harbour, square and rooms, read from the disk while it plays, stereo |
| `HitPlaces` | 403.82 | 3249 | 53 | small machines and water at their places, low beds of machines and wind, read from the disk while it plays, mono |
| `HitFar` | 333.1 | 2421 | 54 | thunder, dogs, trains, bells, cars, a van, alarms, read from the disk while it plays, mono |
| `HitNewA` | 56.67 | 365 | 42 | made with ElevenLabs: hands, feet, locks, the screen, stays in the memory, mono |
| `HitNewB` | 29.95 | 248 | 18 | made with ElevenLabs: levers, crates, what falls and breaks, stays in the memory, mono |
| `HitNewC` | 50.49 | 320 | 12 | made with ElevenLabs: doors, shutters, the power, a dog, read from the disk while it plays, mono |
| `HitSteps` | 76.8 | 421 | 12 | footsteps, uploaded on 22 December: `step_concrete` tile wood metal gravel water grass dirt sand snow carpet gear, 8 takes each |

## HitMoves

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `fight_hit` | fist on the body | 0 / 0.5 · 0.65 / 0.5 · 1.3 / 0.5 · 1.95 / 0.47 · 2.6 / 0.5 | -18.9 | -2.8 | -18 | 8 / 60 |
| `fight_high` | fist on the guard or the head: higher, shorter | 3.25 / 0.38 · 3.8 / 0.38 · 4.35 / 0.38 · 4.9 / 0.38 | -20 | -3.1 | -18.5 | 8 / 60 |
| `fight_block` | fist on a forearm: dull, cloth | 5.45 / 0.36 · 6 / 0.36 · 6.55 / 0.36 | -20 | -2.9 | -18 | 8 / 50 |
| `hit_me` | a bullet hits me: a heavy dull thud into cloth and body, no voice | 7.1 / 0.27 · 7.55 / 0.27 · 8 / 0.27 | -16.3 | -2.9 | -13.5 | 8 / 50 |
| `fight_swing` | a sleeve through the air | 8.45 / 0.5 · 9.1 / 0.48 · 9.75 / 0.4 · 10.3 / 0.49 · 10.95 / 0.39 | -22.2 | -3.2 | -25 | 6 / 25 |
| `fight_fence` | somebody is pushed into a wire fence | 11.5 / 1.55 · 13.2 / 1.5 · 14.85 / 1.24 | -15.3 | -2.8 | -15 | 8 / 70 |
| `slam_wall` | a man against a brick wall: low, no crack | 16.25 / 0.7 · 17.1 / 0.7 · 17.95 / 0.61 | -16.7 | -3 | -16.5 | 8 / 60 |
| `slam_boom` | a man against big metal: dumpster, truck, roll door | 18.75 / 1.59 · 20.5 / 1.5 | -15.1 | -3 | -15.5 | 10 / 80 |
| `fight_fall` | a man goes down: weight, then cloth | 22.2 / 0.49 · 22.85 / 0.85 · 23.85 / 0.62 · 24.65 / 0.56 | -19.5 | -2.8 | -18 | 8 / 50 |
| `hand_metal` | a palm on a rail, a pole, a gun | 25.4 / 0.45 · 26 / 0.45 · 26.6 / 0.45 | -14.6 | -2.9 | -22 | 6 / 35 |
| `breath` | air only, no voice: 1 in, 2 out, 3 short through the nose, 4 calm | 27.2 / 1.15 · 28.55 / 1.56 · 30.3 / 0.95 · 31.45 / 1.6 | -15.3 | -3.7 | -34 | 4 / 12 |
| `splash` | 1 2 a boot or a thing in a puddle, 3 a body in water | 33.2 / 0.9 · 34.25 / 0.83 · 35.25 / 0.86 | -19.8 | -3.6 | -19 | 8 / 50 |
| `cloth_grab` | a hand closes on a jacket, quick pull | 36.3 / 0.49 · 36.95 / 0.26 · 37.4 / 0.27 · 37.85 / 0.45 | -19.7 | -3.1 | -24 | 6 / 25 |
| `cloth_struggle` | jackets rub while two men wrestle, no beginning and no end | 38.45 / 1.57 · 40.2 / 1.58 | -20.3 | -3.1 | -27 | 6 / 25 |
| `leather_creak` | a leather jacket under tension | 41.95 / 1.29 · 43.4 / 1.3 | -19.7 | -3.1 | -30 | 6 / 20 |
| `shoe_scuff` | a sole turns or slides on gritty ground | 44.85 / 0.33 · 45.35 / 0.32 · 45.85 / 0.2 · 46.2 / 0.41 | -25 to -23.9 | -3.3 | -27 | 6 / 30 |
| `knife_out` | a knife leaves its sheath: one short slide of steel, no ringing | 46.8 / 0.31 · 47.3 / 0.26 · 47.75 / 0.37 | -20 | -3.5 | -24 | 6 / 25 |
| `knife_in` | the knife goes back | 48.3 / 0.2 · 48.65 / 0.3 | -21.7 | -3.7 | -27 | 6 / 25 |
| `knife_grip` | the knife is picked up or turned in the hand | 49.15 / 0.42 · 49.75 / 0.45 | -16.2 | -2.6 | -28 | 6 / 20 |
| `knife_pull` | arm and sleeve pull away: cloth and air | 50.35 / 0.43 | -16.4 | -3 | -27 | 6 / 25 |
| `knife_swish` | slash or stab in the air: sleeve, a little blade | 50.95 / 0.42 · 51.55 / 0.34 · 52.05 / 0.45 | -17.3 | -3.2 | -26 | 6 / 25 |
| `knife_metal` | blade on metal | 52.65 / 0.44 · 53.25 / 0.46 | -15.5 | -2.5 | -20 | 8 / 60 |
| `knife_stone` | blade scrapes on brick | 53.9 / 0.8 · 54.85 / 0.8 | -20.2 | -3 | -22 | 6 / 45 |
| `knife_wood` | the knife goes into the lid of a crate: one dull knock | 55.8 / 0.33 · 56.3 / 0.37 · 56.85 / 0.37 · 57.4 / 0.36 | -19.7 | -3.5 | -21 | 14 / 130 |
| `knife_wood_out` | the knife is pulled out of wood | 57.95 / 0.37 · 58.5 / 0.39 | -24.2 | -4.7 | -26 | 6 / 30 |
| `knife_body` | blade on a jacket: dull knock and cloth | 59.05 / 0.4 · 59.6 / 0.4 | -19.1 | -2.9 | -19 | 8 / 45 |
| `rope_cut` | the knife saws through a rope, three strokes, it lets go at .96 | 60.15 / 1.45 | -21.2 | -4 | -21 | 8 / 40 |
| `breath_out` | he lets his breath go (the same piece as `breath`) | 28.55 / 1.56 | -14.9 | -4.5 | -34 | 4 / 12 |

## HitThings

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `rifle_fall` | a rifle falls on concrete | 0 / 0.53 · 0.7 / 0.31 · 1.2 / 0.45 | -17 | -3 | -17 | 9 / 80 |
| `pistol_fall` | a pistol falls on a hard floor | 1.8 / 0.51 · 2.5 / 0.56 · 3.25 / 0.54 | -19.5 | -3.2 | -19 | 8 / 70 |
| `prop_bottle` | a glass soda bottle is hit or kicked, stays whole | 3.95 / 0.61 · 4.75 / 0.88 · 5.8 / 0.47 · 6.45 / 0.3 | -20.4 | -2.7 | -20 | 8 / 60 |
| `prop_bottle_break` | a soda bottle bursts on stone | 6.9 / 0.95 · 8 / 0.91 · 9.1 / 0.67 · 9.95 / 0.9 | -13.4 | -3.2 | -14 | 8 / 90 |
| `prop_glass` | a window pane or lamp glass breaks, pieces land | 11.05 / 1.1 · 12.3 / 0.97 · 13.45 / 1.08 · 14.7 / 0.86 | -15.4 | -3.2 | -14 | 12 / 130 |
| `prop_shards` | a boot on broken glass | 15.75 / 0.49 · 16.4 / 0.3 · 16.9 / 0.44 · 17.5 / 0.56 | -23.4 | -3.2 | -27 | 6 / 30 |
| `prop_lamp` | a lamp is shot out: the glass pops, a short fizz of current, then nothing | 18.25 / 0.89 · 19.3 / 1 · 20.45 / 0.84 | -15.4 | -3.4 | -15 | 10 / 100 |
| `prop_can` | a metal trash can is hit | 21.45 / 0.63 · 22.25 / 0.58 · 23 / 0.7 · 23.85 / 0.59 | -16.4 | -3.1 | -15 | 8 / 90 |
| `prop_dumpster` | a big steel dumpster is hit, or its lid falls | 24.6 / 1.05 · 25.8 / 0.97 · 26.95 / 1.04 | -13 | -2.4 | -13 | 10 / 110 |
| `prop_drum` | an oil drum is hit | 28.15 / 0.83 · 29.15 / 0.89 · 30.2 / 0.83 | -14.8 | -3.3 | -15 | 8 / 90 |
| `hit_metal` | a bullet into sheet metal, a pipe, a car | 31.2 / 0.65 · 32 / 0.65 · 32.8 / 0.65 · 33.6 / 0.65 · 34.4 / 0.65 | -16.7 | -3.3 | -16 | 8 / 90 |
| `sheet_clang` | a loose metal sheet under a boot | 35.2 / 1.28 · 36.65 / 0.56 | -15 | -3.2 | -15 | 10 / 100 |
| `prop_box` | a cardboard box is kicked or put down | 37.4 / 0.37 · 37.95 / 0.63 · 38.75 / 0.49 · 39.4 / 0.64 | -19.4 | -2.8 | -20 | 8 / 50 |
| `prop_wood` | a pallet or crate is hit, planks fall | 40.2 / 0.86 · 41.25 / 0.63 · 42.05 / 0.8 · 43.05 / 0.89 | -17.5 | -2.9 | -17 | 8 / 70 |
| `prop_door` | metal door: 1 opens, 2 falls shut, 3 slams | 44.1 / 1.12 · 45.4 / 0.8 · 46.35 / 1.24 | -16.1 | -2.8 | -16 | 10 / 90 |
| `door_fist` | a fist on a wooden door, twice, .33 s apart | 47.75 / 0.85 | -17.2 | -3.3 | -15 | 10 / 110 |
| `knock_door` | a knuckle on a wooden door, one knock | 48.75 / 0.15 · 49.1 / 0.15 · 49.4 / 0.15 · 49.75 / 0.15 | -17.1 | -2.9 | -20 | 9 / 80 |
| `bang_door` | a fist on a wooden door, one blow | 50.1 / 0.5 · 50.75 / 0.5 | -17.1 | -3.3 | -15 | 10 / 110 |
| `crate_open` | an iron bar lifts the lid of a crate: it bites, the nails give | 51.4 / 1.3 | -17.4 | -2.9 | -18 | 9 / 80 |
| `door_steel` | a steel door opens (the same piece as `prop_door`) | 44.1 / 1.12 | -16.1 | -4.3 | -18 | 10 / 90 |
| `door_steel_shut` | a steel door falls shut (the same piece as `prop_door`) | 45.4 / 0.8 | -16.1 | -2.8 | -16 | 10 / 90 |
| `door_bang` | a door flies shut (the same piece as `prop_door`) | 46.35 / 1.24 | -16.1 | -4.4 | -14 | 10 / 90 |
| `sheet_fall` | a sheet of metal lands (the same piece as `sheet_clang`) | 35.2 / 1.28 · 36.65 / 0.56 | -15 | -3.2 | -15 | 10 / 100 |
| `car_ram` | a car rams the van (the same piece as `prop_dumpster`) | 24.6 / 1.05 · 25.8 / 0.97 · 26.95 / 1.04 | -13 | -2.4 | -11 | 20 / 220 |
| `van_hit` | a bullet hits the van (the same piece as `hit_metal`) | 31.2 / 0.65 · 32 / 0.65 · 32.8 / 0.65 · 33.6 / 0.65 · 34.4 / 0.65 | -16.7 | -3.3 | -14 | 8 / 90 |

## HitClicks

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `phone_pick` | the receiver of a desk phone is lifted | 0 / 0.19 · 0.35 / 0.23 | -21.3 | -3.1 | -23 | 6 / 35 |
| `phone_hang` | the receiver is put down | 0.75 / 0.21 · 1.15 / 0.24 | -20.6 | -3.8 | -22 | 6 / 40 |
| `beep_key` | a number pad: one key | 1.55 / 0.27 · 2 / 0.27 · 2.45 / 0.25 | -5.4 | -3 | -29 | 6 / 35 |
| `beep_code` | a door panel: 1 2 one key, 3 wrong, the long buzz | 2.85 / 0.27 · 3.3 / 0.34 · 3.8 / 0.89 | -15.4 | -3.4 | -28 | 6 / 45 |
| `card_lock` | an electric door lock lets go: two clacks | 4.85 / 1 · 6 / 0.25 | -20.5 | -3.6 | -22 | 7 / 50 |
| `pick_pin` | a pin of a lock jumps up: one small click | 6.4 / 0.12 · 6.7 / 0.12 · 7 / 0.12 · 7.3 / 0.12 · 7.6 / 0.12 · 7.9 / 0.12 | -24.7 to -23.7 | -3.1 | -24 | 5 / 25 |
| `pick_slip` | the pick slips off, the pins fall back | 8.2 / 0.42 · 8.8 / 0.34 | -24.3 | -3.9 | -25 | 5 / 25 |
| `key_turn` | a key turns in a lock | 9.3 / 0.62 · 10.1 / 0.25 · 10.5 / 0.7 | -22.8 | -2.5 | -23 | 6 / 35 |
| `dial_tick` | the dial of a safe goes one mark further | 11.35 / 0.1 · 11.6 / 0.1 · 11.85 / 0.1 · 12.1 / 0.1 · 12.35 / 0.1 · 12.6 / 0.1 · 12.85 / 0.1 | -25.2 to -24 | -3.2 | -31 | 4 / 16 |
| `dial_deep` | the right number: the same mark, deeper, something heavy moves behind it | 13.1 / 0.16 · 13.45 / 0.16 · 13.8 / 0.16 | -21.5 | -3.4 | -24 | 5 / 20 |
| `coin_down` | a coin on a table: 1 falls, 2 is put down | 14.15 / 0.81 · 15.15 / 0.18 | -21.6 | -3.7 | -26 | 5 / 30 |
| `bag_down` | a full bag is put down: 1 thrown, 2 let down | 15.5 / 0.5 · 16.2 / 0.9 | -16.8 | -3.2 | -20 | 7 / 50 |
| `switch_lamp` | a light switch | 17.3 / 0.1 · 17.6 / 0.11 · 17.9 / 0.17 · 18.25 / 0.18 | -26.7 to -24.7 | -3.8 | -25 | 6 / 35 |
| `lamp_cord` | the cord of a lamp is pulled: click | 18.6 / 0.62 | -19.8 | -3.6 | -23 | 6 / 40 |
| `switch_main` | a big switch: 1 thrown, 2 softer | 19.4 / 0.47 · 20.05 / 0.43 | -20 to -19 | -4.8 | -17 | 10 / 110 |
| `relay` | clack: a relay lets go, the light is gone | 20.65 / 0.32 · 21.15 / 0.45 · 21.75 / 0.21 | -17.7 | -3.2 | -19 | 8 / 80 |
| `torch` | a torch: 1 on, 2 off | 22.15 / 0.19 · 22.5 / 0.23 | -27.1 to -26.1 | -3.7 | -27 | 5 / 25 |
| `radio_click` | a hand radio: 1 somebody presses, 2 lets go | 22.9 / 0.24 · 23.3 / 0.34 | -22.4 | -3.3 | -28 | 5 / 25 |
| `tap_mic` | a finger taps twice on the radio at a jacket: yes | 23.8 / 0.5 · 24.45 / 0.47 | -18 | -3.1 | -24 | 5 / 25 |
| `ring_tap` | tik: a square ring on the wood of a chair, one tap | 25.1 / 0.22 · 25.5 / 0.22 · 25.9 / 0.22 | -22.9 | -5 | -20 | 9 / 90 |
| `coin_push` | a coin is pushed straight on wood: a short slide, a tick | 26.3 / 0.42 | -20.2 | -3.6 | -28 | 5 / 30 |
| `phone_type` | a thumb writes on a phone: one touch | 26.9 / 0.09 · 27.15 / 0.09 · 27.4 / 0.09 · 27.65 / 0.09 · 27.9 / 0.09 | -24.5 to -23.1 | -3.6 | -33 | 4 / 16 |
| `cutters` | 1 2 a wire of a fence is cut, 3 a chain | 28.15 / 0.41 · 28.75 / 0.47 · 29.4 / 0.8 | -12.9 | -3.2 | -18 | 8 / 80 |
| `charge_set` | a heavy box with a magnet is put on wood and clicks | 30.35 / 0.32 · 30.85 / 0.29 | -19.3 | -3 | -21 | 7 / 50 |
| `cam_notice` | a camera on a wall has seen something: its motor stops, one short tone | 31.3 / 0.69 | -10.4 | -4 | -24 | 10 / 70 |
| `door_handle` | a door handle goes down | 32.15 / 0.32 · 32.65 / 0.28 · 33.1 / 0.25 | -22.4 to -21.6 | -2.8 | -26 | 6 / 35 |
| `car_glass` | a car window bursts into crumbs | 33.5 / 1.08 · 34.75 / 1.25 | -15.8 | -2.6 | -14 | 12 / 130 |
| `crate_break` | a wooden crate bursts | 36.15 / 0.94 · 37.25 / 1.35 | -14.4 | -3 | -13.5 | 12 / 120 |
| `wood_fall` | planks land | 38.75 / 0.94 · 39.85 / 0.58 · 40.6 / 0.84 | -16.8 | -3 | -19 | 8 / 70 |
| `stone_fall` | pieces of a wall land | 41.6 / 0.49 · 42.25 / 1.02 · 43.45 / 0.77 | -18.7 | -3.2 | -19 | 8 / 70 |
| `plaster_hit` | a bullet into plaster or brick, dust runs down | 44.4 / 0.75 · 45.3 / 0.66 · 46.15 / 0.66 | -21.1 to -20.1 | -4.6 | -16 | 9 / 90 |
| `fuse_blow` | a fuse box dies: a bang, the current crackles and is gone | 47 / 0.79 · 47.95 / 0.76 | -14.8 | -2.3 | -13 | 12 / 130 |
| `prop_can_fall` | a trash can goes over, the lid clatters | 48.9 / 1.47 · 50.55 / 1.26 | -14.9 | -2.9 | -14 | 10 / 120 |
| `phone_crush` | a phone breaks in a vise: glass, then plastic | 52 / 0.51 | -18.2 | -3.7 | -18 | 8 / 60 |
| `case_click` | the lock of a case snaps | 52.7 / 0.15 · 53 / 0.14 · 53.3 / 0.15 | -22.5 to -21.9 | -3.5 | -23 | 6 / 40 |
| `awm_bolt` | the bolt of a big rifle: up, back, forward, down | 53.6 / 1.7 | -15.6 | -3 | -22 | 7 / 60 |
| `awm_shot` | the big rifle over the roofs: crack, boom, the houses give it back | 55.45 / 2.48 | -13.9 | -2.6 | -10 | 60 / 900 |
| `pistol_out` | a pistol comes out of a belt or a coat | 58.1 / 0.5 | -16.6 | -3.8 | -25 | 6 / 35 |
| `pistol_in` | a pistol goes back into a belt | 58.75 / 0.5 | -18.4 | -3.1 | -26 | 6 / 35 |
| `hand_wood` | a flat hand on a table | 59.4 / 0.25 · 59.8 / 0.25 | -20.9 | -4 | -23 | 7 / 45 |
| `lever` | a lever (the same piece as `switch_main`) | 20.05 / 0.43 | -20 | -4.8 | -19 | 10 / 110 |
| `lever_heavy` | a heavy lever (the same piece as `switch_main`) | 19.4 / 0.47 | -19 | -6.2 | -17 | 10 / 110 |
| `wood_drop` | a board falls (the same piece as `wood_fall`) | 38.75 / 0.94 · 39.85 / 0.58 · 40.6 / 0.84 | -16.8 | -3 | -19 | 8 / 70 |
| `handset_up` | the receiver is lifted (the same piece as `phone_pick`) | 0 / 0.19 · 0.35 / 0.23 | -21.3 | -3.1 | -23 | 6 / 35 |
| `handset_down` | the receiver is put down (the same piece as `phone_hang`) | 0.75 / 0.21 · 1.15 / 0.24 | -20.6 | -3.8 | -22 | 6 / 40 |
| `phone_key` | one key of the phone (the same piece as `phone_type`) | 26.9 / 0.09 · 27.15 / 0.09 · 27.4 / 0.09 · 27.65 / 0.09 · 27.9 / 0.09 | -24.5 to -23.1 | -3.6 | -33 | 4 / 16 |
| `phone_sent` | a message goes off (the same piece as `phone_type`) | 27.4 / 0.09 | -24.1 | -4 | -29 | 4 / 16 |
| `switch_click` | a light switch (the same piece as `switch_lamp`) | 17.3 / 0.1 · 17.6 / 0.11 · 17.9 / 0.17 · 18.25 / 0.18 | -26.7 to -24.7 | -3.8 | -25 | 6 / 35 |
| `cord_click` | the cord of a lamp is pulled (the same piece as `lamp_cord`) | 18.6 / 0.62 | -19.8 | -3.6 | -23 | 6 / 40 |
| `shop_cord` | the cord of the work lamp is pulled (the same piece as `lamp_cord`) | 18.6 / 0.62 | -19.8 | -3.6 | -23 | 6 / 40 |
| `cam_off` | the lamp of a camera goes out (the same piece as `switch_lamp`) | 17.9 / 0.17 · 18.25 / 0.18 | -26.7 to -25.7 | -4.9 | -27 | 8 / 50 |
| `key_click` | a button on the key of a car (the same piece as `switch_lamp`) | 17.3 / 0.1 · 17.6 / 0.11 · 17.9 / 0.17 · 18.25 / 0.18 | -26.7 to -24.7 | -3.8 | -29 | 6 / 35 |
| `torch_click` | a torch (the same piece as `torch`) | 22.15 / 0.19 · 22.5 / 0.23 | -27.1 to -26.1 | -3.7 | -27 | 5 / 25 |

## HitHands

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `phone_buzz` | your phone buzzes in the hand or in the pocket | 0 / 1.08 | -13 | -3.1 | -25 | 6 / 35 |
| `phone_buzz_wood` | a phone buzzes on wood | 1.4 / 1.25 | -10.3 | -3 | -23 | 8 / 60 |
| `phone_ring` | a mobile phone rings once, 1.1 s | 2.95 / 1.21 | -11.4 | -3.4 | -23 | 9 / 80 |
| `phone_dead` | the line is dead: the tone out of the receiver | 4.5 / 0.62 | -6.9 | -3 | -32 | 4 / 16 |
| `safe_motor` | the small motor of an electronic lock, bolts move, 1.6 s | 5.45 / 1.65 | -18.5 | -4.4 | -27 | 6 / 40 |
| `cam_lens` | the lens of a camera turns | 7.4 / 1 · 8.75 / 1.07 | -19.4 | -3.1 | -29 | 6 / 40 |
| `pick_scrape` | a pick feels along the pins | 10.15 / 0.96 · 11.45 / 1.1 · 12.85 / 0.99 · 14.15 / 1.1 | -22.4 | -3.4 | -32 | 4 / 16 |
| `lock_open` | 1 a key opens a padlock, 2 the padlock lands on stone | 15.55 / 1.51 · 17.4 / 0.75 | -21.7 to -20.8 | -3.1 | -20 | 7 / 60 |
| `keys` | a bunch of keys: 1 2 3 in the hand, 4 falls | 18.5 / 1 · 19.8 / 0.9 · 21 / 0.58 · 21.9 / 0.76 | -20.2 | -4.3 | -26 | 6 / 35 |
| `safe_open` | the handle goes round, the bolts come out of the wall of the safe | 23 / 1.6 | -16.8 | -3.5 | -19 | 7 / 70 |
| `safe_door` | a heavy steel door: 1 swings open, 2 falls shut | 24.9 / 1.54 · 26.75 / 0.84 | -11.2 | -3 | -17 | 8 / 90 |
| `paper` | 1 a sheet is unfolded, 2 folded again, 3 something is taken out of an envelope | 27.9 / 1.77 · 30 / 1.49 · 31.8 / 1.79 | -24 | -3.1 | -27 | 5 / 22 |
| `coin_box` | a coin goes into a box: slot, fall, still | 33.9 / 1.81 | -21.9 | -3.6 | -23 | 6 / 45 |
| `coins` | change falls into a tray | 36.05 / 1.43 | -15.8 | -1.2 | -22 | 6 / 45 |
| `bag_zip` | a zipper | 37.8 / 0.8 | -16.6 | -3.9 | -25 | 5 / 30 |
| `keys_laptop` | a few keys of a laptop | 38.9 / 1.1 · 40.3 / 1.1 · 41.7 / 1.1 | -21.1 | -3.9 | -32 | 6 / 30 |
| `page` | a page is turned | 43.1 / 0.49 · 43.9 / 0.37 · 44.6 / 0.45 | -24.2 to -23.5 | -3.2 | -27 | 5 / 22 |
| `tape_peel` | a price tape comes off a tool: 1 slowly, 2 with a pull | 45.4 / 1.09 · 46.8 / 0.27 | -21.6 | -3.2 | -25 | 5 / 25 |
| `paper_fly` | a pile of paper flies up | 47.4 / 0.82 · 48.55 / 0.91 | -18.7 | -3 | -23 | 7 / 50 |
| `money_fly` | bank notes fly out of a bundle | 49.8 / 0.9 · 51 / 0.92 | -20.1 | -3.7 | -24 | 7 / 50 |
| `pen` | a pen writes | 52.25 / 1.2 · 53.75 / 1.2 | -15.6 | -2.8 | -33 | 5 / 22 |
| `door_locked` | somebody pushes a door that is locked: it hits its frame twice | 55.25 / 0.86 · 56.45 / 1.05 · 57.8 / 0.9 | -17.9 | -2.9 | -19 | 8 / 60 |
| `door_wood` | wooden door: 1 2 open, 3 4 shut, 5 slams | 59 / 0.75 · 60.05 / 0.57 · 60.95 / 0.39 · 61.65 / 0.45 · 62.45 / 0.49 | -18.2 | -3.1 | -19 | 8 / 70 |
| `door_creak` | a hinge | 63.25 / 0.67 | -21.1 | -3.8 | -27 | 6 / 40 |
| `drawer` | wooden drawer: 1 opens, 2 shuts | 64.25 / 0.85 · 65.4 / 0.83 | -20.5 | -3.6 | -24 | 6 / 40 |
| `cabinet` | steel drawer of an office: 1 opens, 2 3 shut | 66.55 / 0.8 · 67.65 / 0.45 · 68.4 / 0.53 | -15.7 | -3 | -20 | 7 / 60 |
| `locker` | steel locker: 1 opens, 2 3 shut | 69.25 / 1.05 · 70.6 / 0.5 · 71.4 / 0.73 | -18.3 | -3.3 | -19 | 8 / 70 |
| `gate_creak` | a wire gate moves by its own weight, low | 72.45 / 2.72 · 75.5 / 2.18 | -12.2 | -3.7 | -26 | 8 / 70 |
| `chain` | a thin chain: 1 lifted, 2 let go, 3 slides through the fingers, 4 swings | 78 / 1.47 · 79.8 / 0.68 · 80.8 / 1.47 · 82.6 / 0.99 | -26.7 | -4.3 | -29 | 5 / 25 |
| `drip` | one heavy drop with the echo of the place | 83.9 / 0.57 · 84.8 / 0.57 · 85.7 / 0.56 · 86.6 / 0.57 · 87.5 / 0.57 · 88.4 / 0.57 | -21.5 | -3.5 | -27 | 6 / 45 |
| `wood_creak` | a board or a beam gives a sound | 89.3 / 1.11 · 90.75 / 0.78 · 91.85 / 1.08 | -19.5 | -3.4 | -29 | 6 / 45 |
| `sign_knock` | a crooked metal sign knocks against its wall | 93.25 / 0.46 · 94.05 / 0.36 · 94.75 / 0.25 | -16.8 | -2.7 | -24 | 9 / 80 |
| `shutter_knock` | a shutter beats once in the wind | 95.3 / 0.64 · 96.25 / 0.73 · 97.3 / 0.3 | -17.7 | -3.7 | -20 | 12 / 110 |
| `chain_big` | a heavy chain moves | 97.95 / 0.64 · 98.9 / 0.78 · 100 / 0.66 | -17.4 | -3 | -20 | 10 / 90 |
| `light_fall` | a torch lands on stone and rolls | 101 / 2.03 | -18.5 | -3.6 | -20 | 7 / 60 |
| `stool` | a stool is pushed over concrete | 103.35 / 1.01 · 104.7 / 0.84 | -14.8 | -3.3 | -22 | 7 / 50 |
| `broom` | a broom on a sidewalk, one stroke | 105.85 / 0.53 · 106.7 / 0.53 · 107.55 / 0.61 | -19.3 | -3.5 | -27 | 7 / 45 |
| `vise_turn` | the screw of a vise, one turn | 108.5 / 1.4 · 110.2 / 1.22 | -12.6 | -3.3 | -25 | 7 / 50 |
| `case_open` | a case: two locks, the lid goes up | 111.75 / 1.1 | -14.2 | -2.6 | -21 | 7 / 50 |
| `table_push` | something heavy of wood is pushed over a wooden floor | 113.15 / 1.12 · 114.6 / 1.1 | -15.4 | -3.2 | -21 | 8 / 60 |
| `car_chime` | the warning tone of an open car door, one beep. A script repeats it every 1.1 s | 116 / 0.28 | -12.2 | -3.6 | -30 | 8 / 60 |
| `film_ratchet` | a ratchet, one pull | 116.6 / 0.45 · 117.35 / 0.42 · 118.1 / 0.33 | -21.5 to -20.4 | -3.2 | -22 | 7 / 50 |
| `film_metal` | 1 a wrench slips, 2 a knife is laid on steel, 3 4 5 a ring taps on steel, 6 a nail touches a ring, 7 8 something slides over steel, 9 a wrench rattles on a nut | 118.75 / 0.69 · 119.75 / 0.28 · 120.35 / 0.34 · 121 / 0.35 · 121.7 / 0.34 · 122.35 / 0.21 · 122.9 / 0.89 · 124.1 / 0.78 · 125.2 / 1.36 | -19.7 | -2.6 | -20 | 7 / 60 |
| `film_click` | 1 a zip tie is cut, 2 the clasp of a thin chain | 126.9 / 0.38 · 127.6 / 0.14 | -21.3 | -3.9 | -24 | 6 / 40 |
| `film_creak` | a lamp cord creaks | 128.05 / 1.25 · 129.6 / 1.15 · 131.1 / 1.24 · 132.65 / 1.22 | -24 | -3.3 | -30 | 6 / 35 |
| `film_door` | roll door: 1 is thrown up, bang at .45, 2 comes down and stops | 134.2 / 1.4 · 135.95 / 2.9 | -15.5 | -3 | -14 | 12 / 120 |
| `shutter_up` | a roll shutter goes up by hand | 139.15 / 3.07 | -18.7 | -2.5 | -17 | 12 / 110 |
| `film_small` | 1 an envelope on steel, 2 a rag on hands, 3 a cup rattles, 4 a hood goes up, 5 a wet paper bag falls, 6 a car window goes down | 142.55 / 0.57 · 143.45 / 1.56 · 145.35 / 0.39 · 146.05 / 1.4 · 147.75 / 0.9 · 149 / 1.26 | -21.7 | -3.6 | -26 | 6 / 40 |
| `film_cans` | a can falls and rolls | 150.6 / 0.84 · 151.75 / 0.9 | -20.6 | -2.9 | -20 | 7 / 60 |
| `film_ash` | 1 2 3 steps on rubble and ash, 4 a chain comes out of the ash | 152.95 / 0.67 · 153.95 / 0.67 · 154.95 / 0.69 · 155.95 / 0.78 | -21.4 | -3.2 | -24 | 6 / 40 |
| `film_letter` | one letter of a neon sign dies | 157.05 / 0.17 · 157.55 / 0.2 · 158.1 / 0.18 · 158.6 / 0.1 · 159 / 0.22 · 159.55 / 0.14 · 160 / 0.33 · 160.65 / 0.31 · 161.3 / 0.28 | -25.1 to -24 | -3.5 | -26 | 8 / 60 |
| `film_garage` | loop: a quiet workshop, birds outside | 162.14 / 9 | -19.9 | -3.1 | -40 |  |
| `film_breath` | loop: a man breathes through the nose | 171.95 / 8 | -22.1 | -3.5 | -38 |  |
| `film_evening` | loop: a warm evening street, crickets | 180.77 / 8 | -24.1 | -2.9 | -36 |  |
| `film_fire` | loop: a big fire, only its roar | 189.58 / 8 | -18.2 | -4 | -22 |  |
| `film_morning` | loop: the ruin in the morning: drops, soft wind | 198.39 / 8 | -24.7 | -3 | -38 |  |
| `film_room` | loop: rain on a window, a fridge | 207.2 / 8 | -24.5 | -3.1 | -36 |  |
| `film_gust` | heat pushes out of a door | 215.8 / 3.2 | -20 | -2.8 | -18 | 20 / 160 |
| `door_open` | a wooden door opens (the same piece as `door_wood`) | 59 / 0.75 · 60.05 / 0.57 | -18.2 | -6.4 | -19 | 8 / 70 |
| `door_shut` | a wooden door shuts (the same piece as `door_wood`) | 60.95 / 0.39 · 61.65 / 0.45 | -18.2 | -3.1 | -19 | 8 / 70 |
| `window_open` | a window in a wooden frame is pushed up (the same piece as `drawer`) | 64.25 / 0.85 | -20.5 | -3.6 | -24 | 6 / 40 |
| `chain_fall` | a chain falls (the same piece as `chain_big`) | 98.9 / 0.78 · 100 / 0.66 | -17.4 | -3 | -18 | 10 / 90 |
| `paper_turn` | a sheet is turned round (the same piece as `page`) | 43.1 / 0.49 · 43.9 / 0.37 · 44.6 / 0.45 | -24.2 to -23.5 | -3.2 | -27 | 5 / 22 |
| `rope_creak` | a rope takes a weight (the same piece as `film_creak`) | 128.05 / 1.25 · 129.6 / 1.15 · 131.1 / 1.24 · 132.65 / 1.22 | -24 | -3.3 | -25 | 20 / 200 |
| `fire_big` | loop: a big fire (the same piece as `film_fire`) | 189.58 / 8 | -18.2 | -4 | -20 | 20 / 220 |
| `clip_click` | a clip snaps on a jacket (the same piece as `film_click`) | 127.6 / 0.14 | -21.3 | -5.3 | -24 | 6 / 40 |
| `cart_stop` | the tool cart stands (the same piece as `cabinet`) | 67.65 / 0.45 | -15.7 | -3 | -22 | 7 / 60 |
| `shutter_down` | a roll shutter comes down (the same piece as `film_door`) | 135.95 / 2.9 | -15.4 | -3 | -16 | 12 / 120 |
| `stool_push` | a stool is pushed over (the same piece as `stool`) | 103.35 / 1.01 · 104.7 / 0.84 | -14.8 | -3.3 | -22 | 7 / 50 |

## HitAir

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `bed_rain_street` | loop: rain on a street | 0.25 / 26 | -18.3 | -3.5 | -28 |  |
| `bed_rain_alley` | loop: rain between houses, gutters run | 27.06 / 24 | -21.3 | -3.2 | -28 |  |
| `bed_rain_roof` | loop: rain on a tin roof, from below | 51.88 / 20 | -18.4 | -5.2 | -27 |  |
| `bed_rain_in` | loop: rain outside, you are in a room | 72.69 / 20 | -18.4 | -3.2 | -33 |  |
| `bed_storm` | loop: heavy rain and wind in big trees | 93.5 / 26 | -23.5 | -3.5 | -25 |  |
| `bed_storm_in` | loop: the storm outside, the wind howls at a window | 120.31 / 24 | -24.2 | -3 | -31 |  |
| `bed_city` | loop: a town at night, far away | 145.12 / 26 | -18.2 | -4.9 | -41 |  |
| `bed_day` | loop: a town by day, heard from a roof, a few birds | 171.94 / 26 | -18.2 | -4.1 | -38 |  |
| `bed_square` | loop: many people on a square, no word to understand | 198.75 / 22 | -18.1 | -7.3 | -37 |  |
| `bed_harbour` | loop: a big harbour on a windy night, far away | 221.56 / 24 | -18.1 | -3.6 | -35 |  |
| `bed_roofwind` | loop: wind over the roofs, gusts | 246.38 / 24 | -18.3 | -5.9 | -34 |  |
| `bed_garden` | loop: a storm in big trees | 271.19 / 26 | -18.3 | -4.9 | -31 |  |
| `bed_hall` | loop: a big warehouse: air, fans far away | 298 / 16 | -18.1 | -4.7 | -41 |  |
| `bed_garage` | loop: a garage under the ground, no fan | 314.81 / 16 | -18.1 | -6.7 | -42 |  |
| `bed_church` | loop: an empty church, wind at a window | 331.62 / 20 | -18.2 | -4.5 | -40 |  |
| `bed_house` | loop: a house at night | 352.44 / 16 | -18.1 | -6.9 | -46 |  |
| `bed_van` | loop: inside a van that drives | 369.25 / 20 | -18.2 | -5.5 | -30 |  |

## HitPlaces

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `spot_gutter` | loop: a gutter runs over | 0.25 / 7 | -24.9 | -1.9 | -32 | 6 / 45 |
| `spot_drain` | loop: water runs into a drain | 8.06 / 7 | -19.7 | -3.3 | -35 | 5 / 35 |
| `spot_trickle` | loop: a thin trickle | 15.88 / 7 | -25.4 | -2.1 | -37 | 4 / 28 |
| `spot_metal` | loop: rain on a metal sheet | 23.69 / 7 | -24.3 | -3.7 | -33 | 6 / 40 |
| `spot_roof` | loop: rain on a small roof | 31.5 / 7 | -22.2 | -4.3 | -32 | 8 / 40 |
| `spot_canvas` | loop: rain on an awning | 39.31 / 7 | -21.3 | -3.8 | -34 | 6 / 35 |
| `spot_neon` | loop: a neon sign hums | 47.12 / 5 | -17.9 | -10.6 | -39 | 6 / 40 |
| `spot_mains` | loop: a lamp or a box with current in it | 52.94 / 6 | -18.1 | -6.4 | -41 | 5 / 25 |
| `spot_fan` | loop: a fan in a wall | 59.75 / 6 | -18.4 | -4 | -31 | 7 / 45 |
| `spot_steam` | loop: steam comes out of a grate | 66.56 / 6 | -18.4 | -7.1 | -36 | 6 / 35 |
| `spot_fire` | loop: a small fire | 73.38 / 8 | -28.3 | -2 | -29 | 7 / 50 |
| `spot_tube` | loop: a fluorescent tube | 82.19 / 5 | -18 | -8.5 | -43 | 5 / 24 |
| `arc_loop` | loop: current jumps, it crackles | 88 / 3 | -25.2 | -2.7 | -23 | 9 / 90 |
| `spot_water` | loop: black water against a quay | 91.81 / 8 | -24.5 | -2.8 | -31 | 9 / 70 |
| `spot_pontoon` | loop: a landing stage squeaks in the waves | 100.62 / 8 | -19.1 | -3.2 | -34 | 9 / 80 |
| `spot_fountain` | loop: a fountain | 109.44 / 7 | -23 | -3.6 | -32 | 9 / 60 |
| `spot_ac` | loop: an air conditioner in a wall | 117.25 / 6 | -18 | -5.6 | -36 | 6 / 45 |
| `spot_fridge` | loop: a fridge | 124.06 / 5 | -18.1 | -4.8 | -43 | 5 / 24 |
| `spot_dryer` | loop: a tumble dryer turns, heard from its pipe | 129.88 / 5.82 | -18 | -4.3 | -33 | 7 / 50 |
| `spot_press` | loop: an old printing press, one sheet every 1.8 s | 136.5 / 8.95 | -23.7 | -3.8 | -20 | 14 / 110 |
| `spot_counter` | loop: a machine counts bank notes | 146.25 / 3.6 | -18.3 | -4.3 | -28 | 7 / 50 |
| `spot_generator` | loop: a generator runs | 150.66 / 6 | -18.2 | -4.3 | -24 | 12 / 110 |
| `spot_pump` | loop: a water pump | 157.47 / 6 | -18.3 | -5.9 | -31 | 9 / 70 |
| `spot_camera` | loop: the small motor of a camera on a wall | 164.28 / 6 | -18.1 | -8.4 | -41 | 4 / 24 |
| `spot_clock` | loop: a clock, two ticks a second | 171.09 / 6 | -25.8 | -2.4 | -36 | 5 / 35 |
| `spot_timer` | loop: an old spring timer runs, quick ticks | 177.91 / 4.5 | -24.8 | -2.8 | -33 | 5 / 40 |
| `spot_wipers` | loop: the wipers of a van, from inside | 183.22 / 7.02 | -22.8 | -3.1 | -33 | 5 / 25 |
| `spot_radio` | loop: an old radio between two stations: hiss and whistles, no word, no music | 191.05 / 7 | -18.3 | -5.6 | -37 | 5 / 30 |
| `radio_noise` | loop: the hiss of a hand radio while somebody speaks | 198.86 / 1.6 | -19.2 | -3.3 | -38 |  |
| `spot_birds` | loop: sparrows in a gutter | 201.27 / 8 | -21.8 | -3.1 | -35 | 9 / 70 |
| `spot_pigeons` | loop: pigeons walk and coo | 210.08 / 8 | -18.2 | -3.4 | -35 | 8 / 50 |
| `spot_sheet` | loop: wet sheets beat in the wind | 218.89 / 8 | -25.2 | -3.1 | -31 | 8 / 45 |
| `spot_wind` | loop: wind goes through a gap: an open floor, a tin roof, an old window | 227.7 / 8 | -18.7 | -3 | -36 | 9 / 60 |
| `spot_alarm` | loop: an old alarm bell rings on and on | 236.52 / 2.5 | -18 | -8 | -21 | 18 / 240 |
| `spot_clock_tall` | loop: a tall clock in a hall, slow | 239.83 / 5.9 | -25.5 | -2.9 | -32 | 8 / 70 |
| `hum` | loop: a man hums four notes at his work, then he is quiet for a while, again and again | 246.53 / 7.5 | -18 | -8.8 | -28 | 7 / 55 |
| `spot_chain` | loop: a chain on a gate or a quay moves in the wind | 254.84 / 7 | -24 | -2.9 | -33 | 7 / 50 |
| `tone_mains` | loop: Mission 1, low: a transformer at night | 262.66 / 9 | -18 | -9.1 | -31 |  |
| `tone_train` | loop: Mission 1, pulse: a goods train on the bridge | 272.47 / 10 | -22.2 | -3.4 | -26 |  |
| `tone_ship` | loop: harbour, low: the engine of a ship that lies there | 283.28 / 9 | -18 | -5.7 | -30 |  |
| `tone_screw` | loop: harbour, pulse: the shaft of the ship, a knock every 1.4 s | 293.09 / 9.52 | -19.3 | -2.9 | -26 |  |
| `tone_cables` | loop: roofs, low: wind in an aerial and its wire | 303.42 / 10 | -18.1 | -3.6 | -30 |  |
| `tone_mast` | loop: roofs, pulse: a rope beats on its mast | 314.23 / 12 | -24.7 | -2.3 | -28 |  |
| `tone_fan` | loop: garage, low: the big fan | 327.05 / 9 | -18.2 | -5.2 | -30 |  |
| `tone_hum` | loop: money house, low: air shafts of a big house | 336.86 / 10 | -18.1 | -3.6 | -31 |  |
| `tone_press` | loop: money house, pulse: the printing press through a wall | 347.67 / 8.95 | -18.8 | -3.3 | -26 |  |
| `tone_counter` | loop: money house, pulse: the counting machine | 357.42 / 2.8 | -18.4 | -4.2 | -30 |  |
| `tone_wind` | loop: villa and church, low: the storm in an old house | 361.03 / 12 | -20.3 | -3 | -30 |  |
| `tone_clock` | loop: ticking, louder than it should be | 373.84 / 6 | -25 | -2.4 | -30 |  |
| `tone_blades` | loop: garage, pulse: one blade of the fan touches its cage | 380.66 / 9 | -19.8 | -2.9 | -27 |  |
| `tone_shutter` | loop: villa, pulse: a shutter beats in the storm | 390.47 / 13 | -24.8 | -2.3 | -26 |  |
| `steam_hiss` | loop: a cooler or a pipe has a hole (the same piece as `spot_steam`) | 66.56 / 6 | -18.4 | -7.1 | -24 | 9 / 80 |
| `spot_laptop` | loop: the fan of a laptop, near (the same piece as `spot_fan`) | 59.75 / 6 | -18.4 | -4 | -45 | 4 / 18 |

## HitFar

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `thunder` | thunder far away, 3 different ones | 0 / 8 · 8.3 / 8 · 16.6 / 8 | -21.3 to -20.1 | -2.7 | -25 |  |
| `thunder_near` | thunder right above: a crack, then it rolls | 24.9 / 6.28 · 31.5 / 6.74 · 38.55 / 5.5 | -21.8 to -20.2 | -2.7 | -17 |  |
| `far_dog` | a dog far away between houses | 44.35 / 3.9 · 48.55 / 2.5 · 51.35 / 3 | -23 to -20.3 | -2.5 | -38 |  |
| `far_siren` | a siren passes far away | 54.65 / 11 | -20.4 | -2.9 | -41 |  |
| `far_train` | the horn of a train far away | 65.95 / 11.5 | -15.9 | -3.1 | -38 |  |
| `far_gust` | a gust of wind goes through a fence | 77.8 / 6.5 · 84.6 / 6.5 | -20.4 | -2.9 | -35 |  |
| `far_plane` | a plane high over the clouds | 91.4 / 13 | -18.5 | -2.4 | -40 |  |
| `far_horn` | a ship in the harbour | 104.7 / 6.5 · 111.5 / 6.5 | -15.1 | -2.8 | -37 |  |
| `far_bell` | a church bell far away | 118.3 / 7.9 | -17 | -3 | -40 |  |
| `far_wings` | pigeons fly up | 126.55 / 3.4 · 130.25 / 1.95 | -21.1 | -2 | -31 | 12 / 120 |
| `bell_stroke` | one stroke of the bell in the tower | 132.5 / 6.39 | -20 | -2.9 | -18 | 60 / 600 |
| `clock_strike` | one stroke of a tall clock | 139.2 / 2 · 141.5 / 1.94 | -17.2 | -3.1 | -24 | 14 / 120 |
| `car_pass` | a car goes by on a wet road, nearest at 2.6 | 143.75 / 6 · 150.05 / 6 | -20.4 | -3.2 | -21 | 30 / 260 |
| `far_car` | a car on a wet road, a street away | 156.4 / 5.8 · 162.5 / 5.8 | -20 | -3 | -37 |  |
| `car_stops` | a car rolls up and stands, the engine goes off at 3.2 | 168.6 / 3.9 | -20.3 | -3.1 | -20 | 20 / 180 |
| `tyres` | tyres squeal | 172.8 / 2 · 175.1 / 1.6 · 177 / 2.4 | -20 | -3.5 | -19 | 20 / 200 |
| `horn` | a van honks: 1 twice, short, 2 long | 179.7 / 1.1 · 181.1 / 1.7 | -14.7 | -3 | -17 | 22 / 260 |
| `crash` | a van breaks through a barrier: metal, glass | 183.15 / 2.2 | -19.3 | -2.8 | -13 | 20 / 260 |
| `car_arrive` | a car comes over wet ground, brakes and stands at 7.6, the engine goes off at 9.4 | 185.65 / 11.7 | -19.6 | -3 | -19 | 25 / 220 |
| `car_start` | starter, the engine comes, the car drives away | 197.65 / 9.8 | -20.9 | -1.8 | -18 | 25 / 220 |
| `car_doors` | door of a car: 1 2 open, 3 4 shut | 207.8 / 0.53 · 208.65 / 0.5 · 209.5 / 0.36 · 210.2 / 0.32 | -19.3 | -3 | -20 | 10 / 90 |
| `car_alarm` | the alarm of a car, 10 beeps .733 s apart, the lights blink with them | 210.85 / 7.33 | -18.5 | -2.8 | -19 | 22 / 260 |
| `car_key` | the key of a car: it blinks and its locks jump, 1 open, 2 shut | 218.5 / 0.28 · 219.1 / 0.28 | -19.6 | -3.1 | -20 | 10 / 120 |
| `van_start` | the van starts, runs | 219.7 / 4.9 | -20.4 | -3.4 | -21 | 16 / 140 |
| `van_leave` | the van drives off | 224.9 / 6.4 | -17.4 | -3.2 | -21 | 18 / 180 |
| `van_idle` | loop: the van stands with its engine on | 231.86 / 5 | -18.1 | -5.6 | -29 | 12 / 90 |
| `car_idle` | loop: a car stands with its engine on | 237.67 / 6 | -18 | -4.6 | -30 | 11 / 80 |
| `van_door` | a door of the van slams: 1 2 at the back, 3 4 in front | 244.25 / 0.66 · 245.25 / 0.69 · 246.25 / 0.49 · 247.05 / 0.67 | -17.3 | -3.2 | -16 | 12 / 120 |
| `van_slide` | the sliding door of the van: 1 it sticks, 2 it goes and stops hard | 248.05 / 1.15 · 249.55 / 2.6 | -21.1 to -20.2 | -2.6 | -19 | 11 / 100 |
| `generator_start` | a generator starts and runs up | 252.45 / 5.05 | -18.2 | -3.3 | -21 | 13 / 120 |
| `generator_die` | a generator or a big fan runs down | 257.8 / 5.7 | -18.9 | -3.1 | -21 | 13 / 120 |
| `generator_cough` | an engine chokes for a second | 263.8 / 1.3 · 265.4 / 1.2 | -17.1 | -3 | -21 | 13 / 120 |
| `blast` | an explosion: near, then it rolls away over water | 266.95 / 8.02 | -19.6 | -2.8 | -12 | 70 / 900 |
| `blast_far` | an explosion far away | 275.3 / 6 | -20.1 | -3.3 | -25 | 70 / 900 |
| `alarm_bell` | an old alarm bell, 3 s | 281.6 / 3.08 | -14.2 | -4.9 | -20 | 20 / 260 |
| `phone_bell` | the bell of an old desk phone, one ring | 285 / 2.48 | -14 | -3.3 | -19 | 12 / 120 |
| `dog_door` | a dog behind a door: it growls, then 3, 4, 5 barks, the door shakes. 4 only its chain: it has gone | 287.8 / 1.93 · 290.05 / 2.21 · 292.6 / 2.61 · 295.55 / 0.96 | -16.3 | -3.3 | -16 | 9 / 90 |
| `gate_roll` | a big gate on rollers with a chain | 296.85 / 3 | -16.7 | -3.7 | -19 | 12 / 120 |
| `strap_slide` | a strap runs down a steel cable with a man on it | 300.15 / 3 | -16.7 | -2.9 | -20 | 9 / 80 |
| `strap_on` | a strap is thrown over a cable and pulled tight | 303.45 / 0.45 | -18.6 | -3 | -20 | 8 / 60 |
| `glass_rattle` | the panes of a window rattle in a blast | 304.2 / 0.97 · 305.5 / 0.86 | -17.2 | -3.8 | -20 | 12 / 120 |
| `umbrella_open` | a big umbrella: 1 opens, 2 is shaken and opens | 306.7 / 1.26 · 308.3 / 1.36 | -21.4 | -3 | -23 | 8 / 60 |
| `blast_pop` | one more small explosion in the fire | 310 / 1.87 · 312.2 / 1.06 | -24.3 to -20.1 | -2.6 | -18 | 40 / 600 |
| `car_chase` | a car hunts you at full speed | 313.6 / 7.5 | -18 | -2.9 | -20 | 22 / 220 |
| `uzi_far` | an Uzi fires a burst out of a car | 321.4 / 0.86 · 322.6 / 1.17 · 324.1 / 1.01 | -22.5 to -20.4 | -2.4 | -16 | 35 / 500 |
| `tyre_burst` | a tyre bursts and flaps | 325.45 / 1.16 | -12.7 | -3.1 | -13 | 18 / 200 |
| `radiator_burst` | a bullet opens a radiator, steam shoots out | 326.95 / 2.32 | -13.9 | -3.9 | -16 | 14 / 160 |
| `cart_roll` | a tool cart rolls over concrete | 329.6 / 3.4 | -22 | -2.6 | -22 | 9 / 80 |
| `power_down` | the current goes, all machines of a house run down (the same piece as `generator_die`) | 257.8 / 5.7 | -18.9 | -3.1 | -24 | 30 / 300 |
| `door_slide` | a sliding door of steel (the same piece as `van_slide`) | 249.55 / 2.6 | -20.2 | -3.1 | -19 | 11 / 100 |
| `blast_near` | an explosion, near (the same piece as `blast`) | 266.95 / 8.02 | -19.6 | -2.8 | -12 | 70 / 900 |
| `car_horn` | a car honks (the same piece as `horn`) | 181.1 / 1.7 | -14.7 | -3 | -17 | 22 / 260 |
| `van_door_slam` | a door of the van slams (the same piece as `van_door`) | 244.25 / 0.66 · 245.25 / 0.69 | -17.3 | -3.2 | -16 | 12 / 120 |
| `tyres_brake` | the van brakes hard (the same piece as `tyres`) | 172.8 / 2 · 175.1 / 1.6 | -19.9 | -3.5 | -19 | 20 / 200 |

## HitNewA

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `el_ui_ring` | the ring of the weapons comes: a belt of leather (ElevenLabs) | 0 / 0.47 · 0.65 / 0.69 | -21.4 | -3.8 | -33 |  |
| `el_ui_tick` | a weapon of the ring is under the finger: a small tick (ElevenLabs) | 1.5 / 0.13 · 1.8 / 0.14 | -21.3 | -3.2 | -36 |  |
| `el_ui_goal` | a new thing to do is written down (ElevenLabs) | 2.1 / 0.63 · 2.9 / 0.91 | -18.4 | -3.2 | -33 |  |
| `el_pencil_line` | a thing to do is crossed out (ElevenLabs) | 4 / 0.55 · 4.7 / 0.41 | -17.1 | -3.1 | -31 |  |
| `el_ui_saved` | saved: a small book is shut (ElevenLabs) | 5.3 / 0.12 · 5.6 / 0.12 | -22.8 to -21.7 | -3.4 | -34 |  |
| `el_ui_brush` | a stroke of a dry brush (ElevenLabs) | 5.9 / 0.39 · 6.45 / 0.4 | -16.8 | -4.1 | -35 |  |
| `el_phone_sent` | a message goes off (ElevenLabs) | 7 / 0.27 · 7.45 / 0.27 | -20.5 | -3 | -31 | 4 / 16 |
| `el_heart` | his heart when he is nearly down: one double beat (ElevenLabs) | 7.9 / 0.66 · 8.75 / 1.11 | -14.6 | -3.1 | -27 |  |
| `el_take_thing` | a small thing is taken from the ground (ElevenLabs) | 10.05 / 0.77 · 11 / 0.78 | -18.2 | -3.4 | -26 | 5 / 25 |
| `el_take_keys` | a bunch of keys is taken from the ground (ElevenLabs) | 11.95 / 0.43 · 12.55 / 0.46 | -21.8 | -3.6 | -23 | 6 / 30 |
| `el_take_gun` | a pistol is taken from the ground (ElevenLabs) | 13.2 / 0.66 · 14.05 / 0.68 | -14.6 | -2.6 | -22 | 6 / 30 |
| `el_take_bag` | a full bag goes up on the shoulder (ElevenLabs) | 14.9 / 1.18 · 16.25 / 1.16 | -18.3 | -3.4 | -23 | 6 / 30 |
| `el_bag_drop` | a full bag falls on the ground (ElevenLabs) | 17.6 / 0.38 · 18.15 / 0.31 | -18.2 | -3.2 | -18 | 8 / 50 |
| `el_land_soft` | he lands on both feet (ElevenLabs) | 18.65 / 0.31 · 19.15 / 0.3 | -20.9 | -3.2 | -24 | 5 / 30 |
| `el_land_hard` | he lands from high up (ElevenLabs) | 19.6 / 0.3 · 20.05 / 0.29 | -20.5 | -3 | -17 | 6 / 45 |
| `el_crouch` | he goes down on his knees: cloth (ElevenLabs) | 20.5 / 0.6 · 21.25 / 0.6 | -17.9 | -3.7 | -35 | 4 / 14 |
| `el_jump_off` | he pushes himself off (ElevenLabs) | 22.05 / 0.47 · 22.7 / 0.51 | -14.6 | -2.9 | -29 | 5 / 22 |
| `el_paper_take` | a sheet is pulled out of an envelope (ElevenLabs) | 23.4 / 1 · 24.6 / 1 | -21.3 | -2.4 | -28 | 5 / 22 |
| `el_envelope_down` | an envelope falls on a desk (ElevenLabs) | 25.8 / 0.19 · 26.15 / 0.18 | -21.4 | -3.4 | -26 | 6 / 30 |
| `el_phone_put` | a phone is laid on wood (ElevenLabs) | 26.5 / 0.31 · 27 / 0.3 | -20.9 | -4 | -25 | 6 / 30 |
| `el_phone_up` | a phone comes out of a pocket (ElevenLabs) | 27.45 / 0.71 · 28.35 / 0.57 | -17.1 | -3.2 | -31 | 4 / 16 |
| `el_phone_down` | a phone goes back into a pocket (ElevenLabs) | 29.1 / 0.71 · 30 / 0.71 | -15.9 | -3.3 | -32 | 4 / 16 |
| `el_necklace` | a thin chain is torn off (ElevenLabs) | 30.9 / 0.98 · 32.05 / 1.05 | -21.4 | -3.8 | -24 | 5 / 25 |
| `el_necklace_hang` | a thin chain hangs out of a hand (ElevenLabs) | 33.25 / 0.54 · 33.95 / 0.48 | -16.6 to -15.9 | -2.9 | -33 | 4 / 18 |
| `el_door_handle` | a door handle goes down (ElevenLabs) | 34.6 / 0.39 · 35.15 / 0.39 | -19.3 | -3.5 | -24 | 6 / 35 |
| `el_door_push` | a hand pushes a heavy door (ElevenLabs) | 35.7 / 0.58 · 36.45 / 0.59 | -15 | -3 | -23 | 7 / 40 |
| `el_lock_turn` | a key turns in the lock of a door (ElevenLabs) | 37.2 / 0.55 · 37.95 / 0.55 | -21.5 | -3.2 | -23 | 6 / 35 |
| `el_lock_key` | a key goes into a padlock (ElevenLabs) | 38.7 / 0.42 · 39.3 / 0.45 | -21.4 | -3.3 | -26 | 5 / 25 |
| `el_switch_click` | a light switch (ElevenLabs) | 39.95 / 0.19 · 40.3 / 0.18 | -21.8 | -3.1 | -24 | 6 / 30 |
| `el_cord_click` | the cord of a lamp is pulled (ElevenLabs) | 40.65 / 0.45 · 41.3 / 0.44 | -22.1 | -3 | -24 | 6 / 30 |
| `el_shop_cord` | the cord of the work lamp is pulled (ElevenLabs) | 41.9 / 0.45 · 42.55 / 0.44 | -22.1 | -3.5 | -24 | 6 / 30 |
| `el_charge_set` | the charge snaps on steel (ElevenLabs) | 43.15 / 0.27 · 43.6 / 0.24 | -17.3 | -3.2 | -18 | 8 / 60 |
| `el_charge_dial` | the dial of the charge (ElevenLabs) | 44 / 1.35 · 45.5 / 0.52 | -22.2 | -3 | -28 | 5 / 25 |
| `el_charge_armed` | the charge is ready: it beeps (ElevenLabs) | 46.2 / 0.9 · 47.3 / 0.18 | -9.1 | -2.8 | -25 | 7 / 50 |
| `el_coin_drop` | a coin falls into a box (ElevenLabs) | 47.65 / 0.36 · 48.2 / 0.57 | -20.4 | -3.5 | -22 | 6 / 40 |
| `el_coin_slide` | a coin is pushed over wood (ElevenLabs) | 48.95 / 0.81 · 49.95 / 0.81 | -20.8 | -3.4 | -29 | 5 / 25 |
| `el_radio_tap` | a finger taps twice on a radio (ElevenLabs) | 50.95 / 0.11 · 51.25 / 0.13 | -19.7 | -3.1 | -25 | 5 / 30 |
| `el_visor_drop` | a visor falls shut (ElevenLabs) | 51.55 / 0.23 · 51.95 / 0.22 | -21.5 | -3.5 | -21 | 7 / 45 |
| `el_fence_cut` | a wire of the fence is cut (ElevenLabs) | 52.35 / 0.29 · 52.8 / 0.36 | -17.5 | -2.7 | -18 | 8 / 60 |
| `el_shell_fall` | an empty shell falls and rolls (ElevenLabs) | 53.35 / 0.7 · 54.25 / 0.73 | -16.9 | -3.2 | -26 | 5 / 30 |
| `el_bullet_near` | a bullet passes close by (ElevenLabs) | 55.15 / 0.34 · 55.65 / 0.33 | -18.3 | -2.8 | -18 |  |
| `el_lock_springs` | a padlock springs open (ElevenLabs) | 56.15 / 0.11 · 56.45 / 0.12 | -21.9 | -3.1 | -22 | 6 / 35 |

## HitNewB

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `el_switch_big` | a big switch is thrown (ElevenLabs) | 0 / 0.54 · 0.7 / 0.55 | -13.8 | -3.6 | -15 | 12 / 120 |
| `el_lever` | a lever (ElevenLabs) | 1.4 / 0.54 · 2.1 / 0.55 | -13.8 | -3.6 | -18 | 9 / 80 |
| `el_lever_heavy` | a heavy lever: it does not want to, then it does (ElevenLabs) | 2.8 / 1.01 · 4 / 1.05 | -15.2 | -3.5 | -17 | 9 / 90 |
| `el_safe_bolt` | the bolts of a safe slide back (ElevenLabs) | 5.2 / 0.49 · 5.85 / 0.56 | -18.4 | -3 | -17 | 8 / 60 |
| `el_door_scrape` | something heavy scrapes over stone (ElevenLabs) | 6.6 / 0.96 · 7.75 / 0.94 | -15.3 | -3 | -20 | 8 / 60 |
| `el_dust_fall` | small stones and dust come down (ElevenLabs) | 8.85 / 1.49 · 10.5 / 0.88 | -20.3 | -3.1 | -27 | 7 / 45 |
| `el_window_open` | a wooden window is pushed up (ElevenLabs) | 11.55 / 0.82 · 12.55 / 0.76 | -16.9 | -2.8 | -20 | 8 / 60 |
| `el_wood_drop` | a board falls (ElevenLabs) | 13.5 / 0.32 · 14 / 0.16 | -16.6 | -3.6 | -16 | 9 / 80 |
| `el_chain_fall` | a heavy chain falls (ElevenLabs) | 14.35 / 0.37 · 14.9 / 0.58 | -13.5 | -3.3 | -16 | 9 / 80 |
| `el_rope_creak` | a rope takes a weight (ElevenLabs) | 15.65 / 0.57 · 16.4 / 0.54 | -21.3 | -2.8 | -25 | 10 / 90 |
| `el_cart_stop` | the tool cart stands (ElevenLabs) | 17.1 / 0.52 · 17.8 / 0.99 | -17.3 | -3 | -21 | 8 / 50 |
| `el_stool_push` | a stool falls over (ElevenLabs) | 18.95 / 0.6 · 19.75 / 0.7 | -16.9 | -3 | -17 | 9 / 70 |
| `el_car_ram` | a car rams the van (ElevenLabs) | 20.65 / 0.41 · 21.25 / 0.37 | -16.6 | -3.3 | -10 | 20 / 220 |
| `el_van_hit` | a bullet hits the van (ElevenLabs) | 21.8 / 0.43 · 22.4 / 0.46 | -18.3 | -3.1 | -14 | 14 / 140 |
| `el_prop_wire` | a wire fence shakes (ElevenLabs) | 23.05 / 1.1 · 24.3 / 1.15 | -14.4 | -3.3 | -22 | 8 / 60 |
| `el_crate_open` | the lid of a crate gives (ElevenLabs) | 25.6 / 0.53 · 26.3 / 0.53 | -15.3 | -3.2 | -17 | 9 / 80 |
| `el_locker_open` | a steel locker opens (ElevenLabs) | 27 / 0.55 · 27.7 / 0.65 | -13.6 | -3.2 | -18 | 9 / 70 |
| `el_lamp_flicker` | an old lamp comes on (ElevenLabs) | 28.55 / 0.21 · 28.95 / 0.9 | -19.4 | -2.9 | -24 | 9 / 60 |

## HitNewC

| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |
|---|---|---|---|---|---|---|
| `el_door_steel` | a steel door opens (ElevenLabs) | 0 / 2.45 · 2.75 / 2.4 | -14.7 | -3.2 | -19 | 10 / 90 |
| `el_door_steel_shut` | a steel door falls shut (ElevenLabs) | 5.5 / 1.55 · 7.4 / 1.29 | -15 | -3.6 | -15 | 12 / 120 |
| `el_door_open` | a wooden door opens (ElevenLabs) | 9 / 2 · 11.35 / 2 | -17.4 | -2.6 | -23 | 8 / 55 |
| `el_door_shut` | a wooden door shuts (ElevenLabs) | 13.7 / 0.7 · 14.7 / 0.78 | -18.4 | -3 | -18 | 9 / 70 |
| `el_shutter_up` | a roll shutter goes up by hand (ElevenLabs) | 15.8 / 3.95 · 20.05 / 2.78 | -15.3 | -2.7 | -16 | 12 / 120 |
| `el_shutter_down` | a roll shutter comes down (ElevenLabs) | 23.15 / 3.45 · 26.9 / 3.12 | -14.1 | -3.3 | -16 | 12 / 120 |
| `el_gate_open` | a wire gate swings open (ElevenLabs) | 30.35 / 1.01 · 31.7 / 0.6 | -20.7 | -2.9 | -20 | 9 / 80 |
| `el_dog_growl` | a big dog growls behind a door (ElevenLabs) | 32.65 / 0.76 · 33.75 / 1.15 | -13.9 | -2.9 | -22 | 9 / 70 |
| `el_dog_bark` | a big dog barks behind a door (ElevenLabs) | 35.2 / 0.32 · 35.85 / 0.8 | -12.1 | -2.9 | -17 | 14 / 140 |
| `el_generator_start` | a generator starts (ElevenLabs) | 36.95 / 3.97 · 41.25 / 0.93 | -16.4 | -2.8 | -17 | 14 / 140 |
| `el_power_out` | all the power goes out (ElevenLabs) | 42.5 / 3.37 · 46.2 / 1.49 | -17.1 | -3.7 | -14 | 25 / 260 |
| `el_power_on` | the power comes back, lamp after lamp (ElevenLabs) | 48 / 0.93 · 49.25 / 1.14 | -15.7 | -3.3 | -15 | 25 / 260 |
