# guns: shapes and pictures of the rifles, light guns for men

All shapes are our own (built after real measures, no logos, no words on them). Nothing here is taken from another game.

```
awm/ m4a1/   parts.blend  finished shape in mm, every moving part alone
             prep.py      picture sets, UVs (long things are cut into pieces that lie side by side), normals
             paint.py     the surfaces: whose wear is it, painted in mm on the measured shape
             GunAWM.fbx   what the game loads · parts.json place and size of every part · gun.json what moves, what hangs on what
             AWM_A_C.png  pictures of the game: C colour, N relief, R roughness, M metal
world/       MenGuns.fbx men.json  the guns men carry, under 3000 triangles each · GunShow.fbx the same in real size and the two rifles, to lie on a table · GunCases.fbx empty shells
kit/         bl.py paint.py  helpers · measure.py normal.py export.py men.py cases.py  steps
```

## A new surface, 20 minutes on a quiet machine
Blender steps need a Python with `bpy` (B), painting one with numpy scipy opencv (P). Big work files go to `$GUN_WORK`. Heavy steps through `tools/seat.py`.
```
B awm/prep.py                     parts.blend -> full.blend
B kit/export.py awm               -> GunAWM.fbx, parts.json, meshes for the gun lab
B kit/measure.py awm AWM_A 2048   place, direction, part, shadows, edges of every pixel (again for AWM_B)
P awm/paint.py AWM_A              colour, roughness, metal, height
B kit/normal.py awm AWM_A 1024    height + round edges -> relief
python3 tools/assets.py add guns/awm/AWM_A_C.png ...   same name = same number
```
In the game: `build/23_rifles.lua` makes `RS.AWM_Viewmodel` and `RS.M4A1_Viewmodel` (like the AKM's: HumanoidRootPart > Gun > parts), `build/24_men_guns.lua` makes `RS.MenGuns` and `RS.GunShow`.
How they move stands in `src/shared/GunRifle.lua` (the body behind both), `src/client/AWMClient`, `src/client/M4Client`.

## Rules of the owner
Real surfaces: scratches, edges worn to bare metal, pattern on the grip, dust. No gold, no skins, no invented parts, proportions exactly like the photo it was built after. The two hands stay bare blocks.
