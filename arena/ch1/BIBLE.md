# BIBLE: THE HIT, Chapter 1 complete. The one truth for every builder (28 December 2026)

‼️‼️ SAVE MODE (owner, 28 Dec 22:35: "ur eating the usage like crazy bro. 2x usage and max plan and u took 39% already"). Work cheap from now on: read only the chapters your job really needs (never whole files "to be sure"), few pictures and small ones, no polling (one long wait), no second opinions, no polish beyond the job, short reports. REVIEWERS of the running workflows: do nothing, return at once with empty lists and the word "skipped".

‼️ OWNER, 28 Dec, 21:00, after seeing the first new Vargo and Elena: "DUDE R6 avatars only  u can do same hairs and hats and clothes just make sure face good and ye". Every person has the pure classic R6 silhouette like the approved Soldier v3 (arena/npc/soldier_v3.png): straight blocks, tight clothes, no puffy sleeves, no waist, no coat skirt, no boots with toes, women too. Faces: really good classic Roblox style, serious, sharp, no realistic painting. This beats everything older. He picked VARGO face 2 (28 Dec 21:33): grey-white moustache, grey brows, simple solid dark Roblox eyes, small lines, no white eyeballs. That is the style for ALL faces: classic simple eyes, one clear trait per person.

‼️ NEWEST RULE OF THE OWNER (28 Dec 2026, "use it for EVERY SHIF NEEEDED"): before anything creative (ideas, scenes, lines, names, texts, UI, icons, maps, models, game features) load the skill `antialgorithm` (Skill tool; if it is not listed read /home/user/ggg/.claude/skills/antialgorithm/SKILL.md, for visuals also visuals.md there). Name the obvious pick in one line, then do not use it unless this case truly needs it; every choice has a reason out of THIS story and place. Run its scripts with ANTIALGORITHM_HISTORY=/home/user/ggg/brain/antialgorithm.jsonl. The owner's own rules and decided things always win over it (approved looks, RDR2-like text at the bottom, the story facts). Not for code or fixes.


The owner is away and cannot answer. He wants the WHOLE Chapter 1 finished: models, gameplay, UI, animations, voices. His words: "make the ui and animations, MOST important", "give each person its own voice", "text below similar to rdr2 but our style", "review it 10000x times". He judges by eye on an iPhone 11 and notices every small thing. Bar: a serious, dangerous cartel film that you play.

Paths: `G` = /home/user/ggg · `C` = G/arena/ch1 (the new tree, everything new goes there) · `Z` = /tmp/claude-0/s/397983799441/scratchpad (work space) · `K` = Z/know (maps of the old project) · `H` = Z/hit (old work files) · `ST` = Z/story · `UI` = Z/ui/final · RS SS SSS SPS SG = the Roblox services.

## 0. Order of truth and rules for everybody
1. Owner's words (K/taste.md = judge's handbook) > this file > ST/STORY_FINAL.md + ST/script_*.json (words, beats) > UI/UI_SPEC.md (screens) > H/m1/PLAN.md chapters 5 and 7 (names and interfaces; still law where this file says nothing else) > old specs.
2. **You own only the files of your job.** Read all, write yours. Need a change in somebody else's file: write one line into `C/CHANGES.md` (who > whom: what) and tell the owner of the job with a clear note there; never edit it yourself. New shared constants go where chapter 3 says.
3. No commit, no push, no upload, no GitHub workflow: the main session does that. The repo G is PUBLIC: no keys, links with tokens, mail address, names of real people, pictures or sounds of other games. Assets: only made by us or CC0 (Poly Haven, ambientCG, freesound CC0 ...) with the source written into `C/assets/CREDITS.md`.
4. Safety is law (Roblox): no tobacco, alcohol, drugs, bars, gambling, also not on signs or bottles; no wound, gore, blood that stays, torture, execution; nobody burning; no children; no normal police; no real brands, no aiming at normal people. No pain or death voices.
5. One man in the picture never turns his chest against his legs. No bounce, no swagger, no cartoon. FOV 70 (scope and film excepted). Never change how far a gun is from the camera, never change approved looks (guns, holds, reloads, soldier, menu).
6. **Test in the real engine.** C/README.md explains `build.py`, `play.py`, `studio.py`, `check.py`. Engine time is the bottleneck of 20 people on 4 cores: logic without pictures (`--no-render`) or in plain `luau`; small pictures; close what you open; no foreground command over a minute; never kill processes you did not start.
7. Look at your own pictures (Read tool) and be your own hardest critic before you say finished. Report honestly: what was tried, what not.
8. Code: Luau, short simple comments that say why, no TODO, no stub, no debug print, no test hook left, nothing per frame that makes garbage. Every `task.spawn` loop ends with its thing. All state that must survive a fall comes from the director's flags.
9. Load the skills that fit first (project rule), e.g. roblox-animation-craft, roblox-ui, blender-*, roblox-luau, game-feel, roblox-audio.

## 1. The chapter as a machine
One place, one player per server. Order (module `RS.Missions.Chapter`):
`M1` FIRST STEP · `H1` · `M2` HIS GUNS · `H2` · `M3` HIS EYES · `H3` · `M4` THE TRAP? · `H4` · `M5` HIS MONEY · `H5` · `M6` VARGO · `H6` (end). M = mission with its own map, H = hideout visit (map `Map_Hideout`, one map for all visits, looks different by flags `H1`..`H6`).
Start: main menu > PAYBACK > mission select (done, next, locked) > loading > mission > end screen > NEXT > hideout > door / cot / van = next mission. CONTINUE goes to the last checkpoint.
Everything runs on the finished director (`MissionServer`, K/mission1.md 6.2 = its language). A mission = `C/src/missions/<ID>.lua` (beats) + `<ID>_Data.lua` (words, places, men) + `<ID>_Scenes.lua` (cutscenes and talks). No mission has its own engine code. What is missing in the kit is built into the kit once.

## 2. Places of files
```
C/BIBLE.md CHANGES.md README.md
C/src/shared|client|server|missions|gui      scripts, file name = instance name (.lua module, .client.lua, .server.lua)
C/build/NN_name.lua + manifest               build steps (edit mode), C/tools/*.py tools, C/tests/*
C/maps/<Map_X>/                              builder, layout.json (areas, marks, lamps, covers), README with pictures list
C/people/<who>/  C/people/kit/               Blender kit, FBX, pictures
C/guns/<gun>/  C/models/<set>/               new guns and props
C/anim/                                      clips, tools, tables
C/audio/                                     voice packs, sound packs, scripts, CREDITS
C/assets/ids.json                            the only list of asset numbers (tools/assets.py writes it)
Z/store                                      binary store for the engine (made by assets.py)
Z/show/<job>/                                pictures and videos worth showing to the owner
```

## 3. Names that several people use
- Models of people: `RS.People.<WHO>` (R6, contract K/enemies.md 2: six blocks, Motor6D with C1 identity, clothes welded, attribute `Face`), WHO = ids of STORY_FINAL chapter 2. Server and client clone from there. Generic men: `SOLDIER`, `GUARD_A..C`, `HEAVY`, `CIV_M1..4`, `CIV_F1..4`.
- Maps: `SS.Maps.<Map_X>`: `Map_M1`, `Map_Hideout`, `Map_M2` (docks), `Map_M3` (square and roofs), `Map_M4` (garage), `Map_M4b` (street loop for the van), `Map_Church`, `Map_M5` (money house), `Map_M6` (mansion). Folders inside: Ground, Buildings, Props, Lights, Bounds, Moving, Fx, Marks (invisible Parts, name = mark, looks along -Z), Areas (invisible Parts, name = box id), Uses (invisible Parts, name = use id), `PlayerStart`, `Sky`. The director reads marks, boxes and uses from these folders (data files only carry extra fields); so a map can move things without touching a mission.
- Light and weather of a map: `RS.Look.<Map_X>` (same form as `AlleyData`), read by `Graphics.look(map)`.
- Collision groups (saved in the place): Players, GunDebris, PlayerWall, SeeThrough, Sight, Held. Rays for eyes and bullets use group `Sight`.
- Flags `F_<name>` on the map, attributes on men and player: PLAN 5.2 to 5.4 plus chapter 5 here.
- One writer per thing: camera only `Control`, Lighting only `Graphics`, damage only `Vitals`, voices only `Voice`, text only `HudText`, a man's body only the one who has him in `Grabbed`.

## 4. The director: what is new for the whole chapter (job ENGINE)
Old words stay. New server words: `place <mark>` (moves the player, under black) · `next <id>` (end without result screen, goes to the next part) · `act WHO, name, seconds, { hold, look }` (attributes, chapter 5) · `look WHO, "you"|mark|WHO|false` · `walk WHO, mark, speed` · `alarm on|off` · `power zone, on|off` (flag + lamps) · `camera id, on|off` (guard cameras) · `reinforce group, marks` · `vehicle name, path, options` · `save` .
Words that go to the client and what it answers (`event(...)`), all in `MissionClient.SHOW`:
`objective n|false` · `text id..` · `caption id` · `toast words` · `mark WHO|mark, s` · `line id, mark|"radio"|"phone"` · `music state` · `rain 0..1` · `thunder 1..3` · `scene id {wait=true}` (Stage or Film) · `drive car path` · `blink s` · `fade in|out s` · `choice id` > `chose:<id>:<n>` · `timer seconds, "LABEL"|false` (show only, the beat uses `after:`) · `count key, n, of, "BAGS"` · `boss WHO, "NAME"|false` · `wave n, of` · `hack id` > `hack:<id>` · `pick id` > `pick:<id>` · `dial id` > `dial:<id>` · `scope on|off`, `glass on|off` (binoculars) · `ride on|off` · `card id` (chapter end) · `hint beat` · `shake strength` · `sound name, mark`.
Events to the beats: PLAN / K/mission1.md 6.2 plus `spotted` (a camera or guard raises the alarm), `alarm`, `calm:<group>` (search given up), `count:<key>:<n>`, `broke:<Id>`, `shotAt:<Id>`.
Every id with the mission's name in `Saves` (secrets, photos, points). `Saves` keeps: settings, seen hints, best times, photos, secrets, unlocked missions, weapons owned, last point.

## 5. People: bodies and acting (jobs PEOPLE-ANIM, ACTORS, BRAINS)
Server writes attributes, the client draws. On a man: `Act` (name), `ActAt` (Clock.now), `ActLen`, `Hold` (none knife phone box pistol rifle shotgun light lightpistol bag laptop book key), `LookAt` ("you", name of a mark, name of a man, nil), `Talk` (line id) + `TalkAt`, `Mood` (calm tired afraid angry cold sad), `State` (brains), `Aim AimAt Crouch ReloadAt ReloadLen` (brains), `Seat` (mark). 
`PeopleAnim.client` draws everybody who is not a rifle soldier in his own states, with `PeopleLife` (maths) and clips (`FightClip` player, `C/anim`). Base poses: stand, stand_wide, lean_wall, sit_chair, sit_stool, sit_car, drive, kneel, crouch, lie, work_bench, type, hands_table, arms_crossed, on_phone, guard, pistol_low, pistol_aim, rifle_low, rifle_aim, shotgun_low, shotgun_aim, carry_box, carry_bag, hands_up, hold_wall. Acts on top: talk gestures by mood (never the same twice in a row), nod, shake_head, point, look_around, look_back, take, put, hang_up, open_door, wave_off, step_back, turn_away, sit_down, stand_up, push_table, draw_pistol, lower_gun, hand_over, reload, stumble, fall_sit (sits down against a wall), and more by need. Walks: calm, tired, fast, wounded_free, sneaking, run, run_scared; women have their own set (narrower stance, smaller arm swing, no caricature).
Faces: painted 512 px pictures per person with states open, narrow, shut, soft, worry, hard and three mouths for talking; blink 0.11 s; mouth follows the loudness table of the voice line (`VoiceData[id].mouth`, 12 values a second).
Eyes and head go first, then the body; feet never slide; hands really touch things.

## 6. Voices, subtitles, sound (jobs VOICE, SOUND)
`RS.VoiceData[id] = { file = "V_M2_1", start, len, mouth }`, made by C/audio/voice/pack.py. `RS.Lines` puts texts of all missions together and sets `stay = len + gap` (without a voice: 0.6 + letters / 14).
`Voice.play(id, where, o) -> length` (client): where = model (3D at the head, 4 to 60 studs), Attachment, `"radio"` or `"phone"` (2D, filter), `"head"` (thoughts). `Voice.stop(who)`. One person = one mouth: a new line of the same person ends the old one. Ducks the rest through `Mix`. `HudText.say(model, who, words, stay, { shout, radio, ghost, alone })` is called by the same function, so voice and text never part. Barks: `Voice.bark(model, group)` picks a take of that man's voice (attribute `Voice`), never the same twice.
No voice file uploaded yet = the game runs with text and the right times.
Sound names and `Mix`/`City`: K/sound.md, H/m1/spec/sound.md. No music with instruments anywhere in the game (owner is asked, until then: city, weather, machines, low noise beds without melody). Settings: SOUND, VOICES.

## 7. Screen (jobs UI-TEXT, UI-HUD, UI-SPECIAL)
UI/UI_SPEC.md rules. Modules and functions: PLAN 7.4, K/ui.md 5, plus: `HudText.choice(list) -> n`, `HudText.timer`, `HudText.count`, `HudText.boss`, `HudText.wave`; `Wheel` (weapons), `Scope.on(kind)`, `Glass` (binoculars), `Aware` (stealth signs), `Puzzle.hack|pick|dial(id, level) -> done`, `Menus.main|select|pause|settings|finish|card`.
Everything through `Ui`: sizes, safe area, fonts. One thing to read at a time (K/ui.md 5). Nothing overlaps a thumb.

## 8. Guns (job GUNS)
All clients obey `Control` and the tool attributes `Load More Left` (K/engine.md 10.2 and its helper gun_patch.py). `Loadout` gives and takes. New: `AWM` (scope, bolt, 5 rounds), `M4A1` (30, red dot), both with real textures (owner's rule). Real reserves: USP 36, USP SD 36, AKM 90, Uzi 96, R870 24, Deagle 27, AWM 15, M4A1 90; `--dev` keeps 500.
Which gun is taken where: M1 knife, USP · M2 USP SD, AKM · M3 AWM (lent, then on the wall), Uzi · M4 R870 · M5 Desert Eagle · M6 free choice at the gun table incl. M4A1, gold Deagle at the end.

## 9. Speed budget (iPhone 11, 60 pictures a second)
Per map: under 2500 parts, 250 k triangles in view, 12 lamps near the player (2 with shadow), textures 512 to 1024 (hero things 1024), at most 10 men alive, 14 civilians standing or walking as cheap actors. All our Luau together under 2.5 ms a frame. StreamingEnabled off.

## 10. Jobs and waves
Wave 1 systems: ENGINE, UI-TEXT, UI-HUD, UI-SPECIAL, BRAINS, ACTORS, PEOPLE-ANIM, FISTS, STAGE, GUNS, SOUND, LOOK, PEOPLE (models). Wave 1 also: all maps in grey with marks, then their final look. Wave 2: missions M1 to M6 and H. Wave 3: whole runs, reviews, repair, polish. Everybody who is ready early helps by testing the chapter as a player.
