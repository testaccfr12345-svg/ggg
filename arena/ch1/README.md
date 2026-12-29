# ch1: the whole of Chapter 1, built, played and photographed without a phone

Everything of the game is in this folder. `src/` is the ONLY source of the scripts (the old folders `arena/guns`, `arena/player`, `arena/enemies` ... are history).

```
src/shared    ReplicatedStorage           Name.lua = ModuleScript
src/client    StarterPlayerScripts        Name.client.lua = LocalScript
src/server    ServerScriptService         Name.server.lua = Script, Name.lua = ModuleScript
src/missions  ReplicatedStorage.Missions  LAB*.lua only with --dev
src/gui       StarterGui.MainMenu
dev/          test tools, only with --dev
build/        NN_name.lua = one step each, manifest.txt = their order, kit.lua = the helpers K of all steps, data/ = their tables
assets/       ids.json = the one table of asset numbers (name -> number), files/ = sources of new assets
tools/        build.py play.py studio.py check.py assets.py models.py seat.py (core.py meshes.py phone.py bot.lua doctor.lua shutter.lua belong to them)
models/       the sets of finished things (models.json + FBX + tex/), maps/ = plans of the maps
```
News and questions between builders: `CHANGES.md`, one line at the end with `>>`.

## The daily round
```
python3 tools/check.py MyFile                         10 s, no engine. BROKEN lines must be gone
python3 tools/build.py /my/scratch/a.rbxl --map none  5 s
python3 tools/play.py  /my/scratch/a.rbxl --quick --client bot.lua@1 --secs 10       logic, no pictures
python3 tools/play.py  /my/scratch/a.rbxl --shots 2,4 --client bot.lua@1             pictures, only when looks are the question
```
Build into your own scratch folder, never into this one. Two people never share one .rbxl.

## Build
`python3 tools/build.py OUT.rbxl` = menu + all maps. The same sources give the same file, byte for byte.
- `--map Map_M1` only this map, the game starts right in it, no menu · `--map none` the empty ground, all tools in the bag
- `--dev` test yard with 2 soldiers, GunTuner, buttons BUG and FLY, LAB missions
- `--phone` all our meshes and pictures lie inside the file, for Rustudio on the iPhone, nothing has to be uploaded (Map_M1: 21 MB). Never upload such a file: only Rustudio can read it. Sounds without a real number are silent there
- `--fresh` forget what earlier builds kept
- `--open` for the owner's tests: every mission of the page can be picked from the start. Never for the published game

## Play
```
--quick                      nothing is drawn. Everything that is not a question of looks
--shots 2,4                  pictures at second 2 and 4 (448x207, iPhone 11). --scale 1 or 2 = bigger, --size 640x360 --device none = PC without a phone
--watch 8 --video            8 pictures a second, contact sheet + mp4
--fast --normal --best       how much is drawn. Without: lamps, no shadows, material pictures 256 wide = enough for tests
                             --fast = buttons and words, the world only roughly · --normal = near the real thing (judge light and surfaces here) · --best = pictures for the owner
--lead 1.5                   the world is only drawn in the last 0.5 s before each picture (saves two thirds). Smoke, steam, falling rain need longer: --lead 1.5
--tap 164,198@2              a finger at second 2, in points of the whole phone screen: AbsolutePosition + half size + (47,58) on an iPhone 11
--hold --drag --key --type   more hands. --lag 120 = slow network. --help shows the rest
```
Says what the bot printed, every script error once with file and line, every asset we do not have, then OK or BAD. Exit code 0 good, 1 script error, 2 could not run.
Times are game time (each frame is 1/30 s, however long it takes to draw).

**Bots** are plain Luau, `T` stands in front (`tools/bot.lua`, 100 lines, read it once):
both sides `T.wait T.untilTrue T.snap("name") T.find T.men T.script(source)` · client `T.equip("AKM") T.fire(0.5) T.reload() T.look(pos, s) T.go(pos) T.crouch(true) T.jump() T.gui("HitHUD.Reload") T.cam(from, to, fov) T.clean()` · server `T.put(pos, look) T.soldier(pos, look) T.stop(value)`

## A window to work in
```
python3 tools/studio.py start me OUT.rbxl [--quick]      "me" = any word, your own window
python3 tools/studio.py lua me -e 'return #workspace:GetChildren()'
python3 tools/studio.py shot me a.png --at 0,6,20 --look 0,2,0            any place, in Edit
python3 tools/studio.py play me ; ... tap me MainMenu.Canvas.Play ; ... run me 1.5 ; ... shot me b.png ; ... log me
python3 tools/studio.py stop me
```
Between two commands it is frozen. Stop it when you are done. Nobody used it for 2 minutes and somebody waits = it is closed.

## Add something
- **Picture, sound, model:** `python3 tools/assets.py add hat.png --name Vargo_Hat_C` (png jpg ogg mp3 fbx). The same name again = same number, new content. `VargoHat.fbx` with a mesh `Hat` becomes `VargoHat/Hat`. Pictures of the screen are called `Icon_*` or `Ui_*`, then `Ui.image` finds them.
- **Prop out of the model sets** (docks, house, money, square, m4, m5, m6, film ...): `python3 tools/models.py list door` = names, sizes, hinges, skins · `models.py show OUT.jpg DoorWood SafeBig [--night] [--pose Door=1]` = how they look in the engine · `models.py check SET` = do files and numbers fit.
  In a map step: `M:prop("DoorWood", { 12, 0, -4 }, { yaw = 90, flag = "door1" })`, anywhere else `K.prop(name, o)` -> Model. Options skin, pose, solid, near, scale, flag, id, light: head of `build/propkit.lua`. `K.about(name).hole` = the hole a door or window needs.
  New models of a set come into the table by themselves (`models.py register`, main runs it in its loop). A set that changes only needs its `models.json` and files.
- **Weight of a Roblox font:** `python3 tools/assets.py font 8075211253 Oswald_Medium`. play.py tells you when one is missing.
- **Script:** put the file into `src/`. First line `--@off why` = built in, switched off · `--@in StarterGui.Name` = put there · `--STUB` = check.py lists it until the line is gone.
- **Map, man, gun, thing:** write `build/50_mything.lua`, add one line to `build/manifest.txt` (its head explains the flags). In it:
  `K.mesh("VargoHat/Hat")` a MeshPart in its real size · `K.model("BlackCar")` all its meshes · `K.skin(part, "M1T_BlackCar")` the pictures _C _N _R _M · `K.url("name")` anything else · `K.fresh(parent, class, name, props)` · `K.data("file.json")` · `K.map("Map_M2")` = MapKit (`build/mapkit.lua`)
  `makes=ServerStorage.Maps.Map_M2` keeps the result: it is only built again when the step, its data or an asset changed.
- **Numbers in scripts:** as `"rbxassetid://123"` or a plain number, and accept a whole address (string with `://`): `--phone` swaps them.

## Seats: the machine is small (4 cores, 15 GB, 20 people)
At most 3 engines draw, 5 more do not. A new one waits in line until the memory it took the last time is free. An empty place takes 1.0 GB, Map_M1 much more (`slots/peak.json` in the scratch folder), `--quick` 0.3 to 0.9.
Anything else that is big or long (Blender, bakes, voice models): `python3 tools/seat.py --mb 2500 -- COMMAND ...`.
"the machine ran out of memory and killed the run" = just start it again, the pictures it had are kept.
What costs time: every drawn frame of Map_M1 0.4 s of a processor (hidden frames 0.05), the start of a run with pictures 10 s, `--quick` 4 s in all for 5 s of game. So: few pictures, one run with 6 pictures instead of 6 runs, `--quick` for everything else.

## What this engine (Rustudio 0.11.4) can not do
- One finger only. Walking and firing at once: hold one with `--hold`, do the other in a bot.
- Lamps are 2 to 4 times too dark close to them. Do not tune light strength here, only layout and mood.
- No sound comes out, but `IsLoaded`, `TimeLength`, `IsPlaying` are true. Sounds inside a `--phone` file never play.
- DataStore calls throw (place number 0), text to speech is a dummy, nobody else can join, nothing can be bought.
- Movement of blocks and falls is close to Roblox, not the same.

## Traps we stepped into
1. `require` in a bot or in `studio.py lua` gives a **second copy** of a module with its own values. The living one: `T.script([[ local C = require(game.ReplicatedStorage.Control) shared.x = C.free("arms") ]])`, then read `shared.x`.
2. `--key` turns the phone into a PC until the next touch: the buttons vanish.
3. Pictures of a `SurfaceAppearance` or `MaterialVariant` and the `MeshId` of a MeshPart can only be set in a build step, never by the running game.
4. `FindFirstChild("Pump", true)` may find a Motor6D or Weld of that name. Ask for a BasePart.
5. Weld or Motor6D: give the new part its Parent first, then set `Part1`, else the joint is lost.
6. House walls are invisible parts with the attribute `Surface = true`, the look stands in front of them. Whoever asks "is this a wall" must ask for `Surface` too. `PlayerWall` (collision group) stops only the player.
7. A SpawnLocation gives 10 s of invincibility, ours has `Duration = 0`. The bot script starts before the character: use `T.char()`.
8. Signals are immediate (`SignalBehavior`), streaming is off, everybody is R6, 1 player: set in `build/base.rbxlx` and `00_settings.lua`. The published game needs 1 player and R6 in its settings on the web too.
9. A gun or knife in daylight looks blue: metal mirrors the sky. The dark square on the left of a phone picture is Roblox's own thumbstick hint.
10. Blender's front (-Y) is Roblox's front (-Z), 1 unit = 1 stud, exported with Blender's normal FBX settings.
11. `WaitForChild` without a time limit on something nobody makes stops a script for ever, silently. check.py lists them.
