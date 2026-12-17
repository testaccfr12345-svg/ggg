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
- Phone buttons: `arena/player/TouchButtons.client.lua` (Sprint, Crouch)
- Install: `python3 arena/player/player_build.py` → run_luau (edit)

## Place files (on the phone)
- `TheHit.rbxl`: current game (baseplate + player + AKM fists)
- `TheHit_MapsBackup.rbxl`: maps backup

## Punch (removed for now, pistol first)
- Last punch version (realistic jab/cross + sounds + hit reactions): `arena/removed/AKM_Fists_punch.client.lua`
- Red hurt flash: `arena/removed/HurtFlash.client.lua`
- Fists now: idle hands only (breathing, bob, sprint, crouch, jump/landing)
- USP hold = user's v_Pistol viewmodel (ReplicatedStorage.v_Pistol in TheHit): gun + arm CFrames taken from it relative to FakeCamera, scaled by our arm length / theirs (0.575), our arm size kept; then tuned: gun +0.095 up, arms moved in/up/back so the hands cover the grip (GunConfig View.HipCF / RightArmCF / LeftArmCF / LeftShoulderCam). Compare: arena/guns/pistol_hold_compare.png. User likes the ground-hit smoke: add it to the AK later.
- AKM in TheHit (old Arena AK ported): kit AKM built from `guns/models/AKM.lua` + `build.lua` (to `local sps`) + `view_arms.lua` + `viewmodel_rig/anims/finalize.lua` -> RS.Guns.AKM, RS.AKM_Viewmodel, StarterPack "AKM". Client `guns/AKClient.client.lua` = GunClient.lua minus blood, PlayerController sprint, pistol-style FIRE/R phone buttons, pistol ground smoke + sparks, arm mesh, Holding attr. GunServer picks damage by held tool (GunConfig.AKM 30/90).
- PistolTuner removed; user values baked (HipCF 0.4732, -0.6413). Reload v2 (user video): left hand lets go, gun turns side-on up-left (ori track, right arm IK via RightReloadHand/Shoulder), mag drops, new mag + left hand from bottom-left, in, back to hold; no slide pull (empty = slide release). Frames: guns/pistol_reload_v2.png.
