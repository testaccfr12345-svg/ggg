# ch1: the whole of Chapter 1, built, played and photographed without a phone

Everything of the game is in this folder. `src/` is the ONLY source of the scripts from now on (the old folders `arena/guns`, `arena/player`, `arena/enemies` ... are history).

```
src/shared   ReplicatedStorage          Name.lua = ModuleScript
src/client   StarterPlayerScripts       Name.client.lua = LocalScript
src/server   ServerScriptService        Name.server.lua = Script, Name.lua = ModuleScript
src/missions ReplicatedStorage.Missions
src/gui      StarterGui.MainMenu
dev/         test tools, only in with --dev
build/       NN_name.lua = one step each, manifest.txt = their order, kit.lua = the helpers K they all have
assets/      ids.json = the one table of asset ids (name -> id), files/ = sources of new assets
tools/       build.py play.py studio.py check.py assets.py
```

## Build
`python3 tools/build.py OUT.rbxl` (about 5 s, twice the same place = twice the same file)
`--dev` test tools too · `--map Map_M1` only this map and the game starts right in it, no menu · `--map none` the empty ground with all guns · `--fresh` no cache

## Play
```
python3 tools/play.py OUT.rbxl --quick --secs 20 --client bot.lua@1      logic only: 20 s of game in 5 s. Use this for everything that is not about looks
python3 tools/play.py OUT.rbxl --shots 2,4 --tap 448,207@1               small pictures (448x207, iPhone 11)
python3 tools/play.py OUT.rbxl --watch 8 --secs 6 --video                contact sheet + mp4
python3 tools/play.py OUT.rbxl --shots 3 --best --scale 1                the real light, sharp, slow. For pictures somebody looks at
```
It prints what the bot said, every script error once with file and line, and OK / BAD. Exit code 1 = a script error. `--help` shows all.
Bots are plain Luau with helpers `T` in front (`tools/bot.lua`): `T.equip("AKM") T.fire(0.5) T.reload() T.look(pos) T.go(pos) T.crouch(true) T.snap("name")`, on the server `T.put(pos)`, `T.soldier(pos)`, `T.stop()`.

## A window to work in
```
python3 tools/studio.py start me OUT.rbxl          "me" = any word, your own window
python3 tools/studio.py lua me -e 'return #workspace:GetChildren()'
python3 tools/studio.py shot me a.png --at 0,6,20 --look 0,2,0       any place, in Edit
python3 tools/studio.py play me ; ... tap me MainMenu.Canvas.Play ; ... run me 1.5 ; ... shot me b.png ; ... log me
python3 tools/studio.py stop me
```
Between two commands the window is frozen: no processor time, the game stands still. Please stop it when you are done, there are 3 seats with pictures and 3 without for everybody.

## Add something
- **Asset:** `python3 tools/assets.py add picture.png --name Vargo_Hat_C` (png ogg mp3 fbx). The same name again = same id, new content. A model `VargoHat.fbx` with a mesh `Hat` becomes `VargoHat/Hat`.
- **Script:** put the file into `src/`, build. A first line `--@off why` builds it in switched off.
- **Map, man, gun:** write `build/50_mything.lua`, add one line to `build/manifest.txt`. In it: `K.mesh("VargoHat/Hat")` a MeshPart in its real size, `K.model("BlackCar")` all its meshes, `K.skin(part, "M1T_BlackCar")` the pictures _C _N _R _M, `K.url("name")` for anything else, `K.fresh(parent, class, name, props)`, `K.data("file.json")`.
  `makes=ServerStorage.Maps.Map_M2` in the manifest line keeps the result: it is only built again when the step, its data or an asset changed.
