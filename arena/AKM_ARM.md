# AKM ARM (the real one)

The arm from the AKM game (Dec 13). Use this one for fists and guns. Not `view_arms.lua` (old block arm).

- Mesh: `rbxasset://fonts/leftarm.mesh` (Roblox R6 arm, built in, no upload needed)
- Original: MeshPart 0.80 x 3.84 x 0.83 in `viewmodel_template`
- Fists size: 0.348 x 2.157 x 0.361 (Part + SpecialMesh, Scale = X, Y/2, Z)
- Skin: RGB 234, 184, 146, SmoothPlastic
- AKM gun kit: InsertService LoadAsset 4561104325
- AKM scripts: `arena/GunClient.lua`, `arena/viewmodel_rig.lua`, `arena/viewmodel_anims.lua`, `arena/build.lua`

## Where it lives now
- Script: `arena/player/AKM_Fists.client.lua` → StarterPlayerScripts "AKM_Fists"
- In game: camera folder "AKM_Fists" with parts "AKM_RightArm", "AKM_LeftArm"
- Picture: `arena/player/AKM_Fists_preview.png`, punch phases: `arena/player/AKM_Punch_preview.png`
- Punch: in `AKM_Fists.client.lua` (click / R2 / phone button). Server damage: `PlayerServer.server.lua` (RemoteEvent "Punch", 10 dmg)
- Phone buttons: `arena/player/TouchButtons.client.lua` (Punch, Crouch)
- Install: `python3 arena/player/player_build.py` → run_luau (edit)

## Place files (on the phone)
- `TheHit.rbxl`: current game (baseplate + player + AKM fists)
- `TheHit_MapsBackup.rbxl`: maps backup

## Punch versions
- In use: first punch (commit 6ec8136) + jump/landing hand motion
- Saved for later: realistic jab/cross punch (commit c6912a3, `git show c6912a3:arena/player/AKM_Fists.client.lua`)
