# The Hit

Solo story FPS on Roblox. Server max players = 1. Story: `arena/STORY.md` (Chapter 1 "Payback", 6 missions, Elena twist, Vargo boss, Chapter 2 "coming soon").
Phone file (Rustudio): `Documents/TheHit.rbxl`. Code: `arena/` (guns `arena/guns`, player `arena/player`), maps `maps/`.
Story rules: no blood images, nobody shown burning, no kids, no normal police.

## Player
- Speeds: walk 12, run 20, crouch 6. FOV 70 always (no run FOV change).
- Fists (`arena/player/AKM_Fists.client.lua`) show when no gun. They lower out before a gun draws and rise back after holster.
- View bob: smooth up-down dip only + very slight side sway; running bob smaller. User hated "dancing" left-right bob.

## Guns (`arena/guns`)
- In game: USP Compact (pistol) and AKM. Models saved for Mini Uzi, Remington 870, Desert Eagle .357 + gold (not scripted yet). See `arena/guns/GUNS.md`.
- Equip: fists down, gun rises with a tilt + small overshoot (DRAW_T 0.5, HOLSTER_T 0.24). AKM uses the same draw as the pistol (user likes the pistol one).
- Pistol reload: gun tips out to the right of the hand, mag drops (falls, fades after 5 s), new mag in, slide held back then snaps home. Spring motion, not tweens.
- AKM reload: original reload + light upgrade. User REJECTED the mag-on-mag style. Don't retry it.
- AKM recoil: hard, then 25% less. No crosshair on any gun.
- Pistol ammo (2026-12-18): tactical reload drops the old mag WITH its rounds (lost); the chambered round stays, so a tactical reload gives 12+1 = 13. Empty reload gives 12. Reload is skipped if the new mag would not add ammo. Not yet installed in TheHit.rbxl (relay token changed).
- HUD icons IN USE (white 512 alpha): Run rbxassetid://83186946157480, Crouch rbxassetid://96556375173182, Jump (double chevron) rbxassetid://113162045466335, Reload rbxassetid://131760245971668. Old unused: Run 92707257000445, Crouch 76141437942977, Jump 86187702512774. Fire bullet is drawn with Frames (no upload). Files: arena/ui/icons/.
- Bullet hole decal: rbxassetid://134931750297274 (approved).
- Not needed (solo): showing shots to others, friendly fire, server anti-cheat.

## Maps (`maps/`)
- Map loader: one map at a time from ServerStorage.Maps. Payback loads the alley.
- Mission 1 alley: done. Mission 2 warehouse: in progress (`maps/warehouse_build.lua`).
- Plan for missions 3-6: rooftops, parking garage + church, money house, mansion. Phone speed rules: ~10 lights, 1-2 shadow lights, fog, reused meshes.

## UI (HUD + touch buttons)
- 2026-12-18 user: make a DESIGN first for the gun/shoot/run/etc. UI, then build after the user picks.
- Round 1 A clean rings / B soft dark / C tactical squares: user REJECTED all three.
- User: Jump must be a CIRCLE. Jump, Run, Crouch go in the SAME spots as Horizon (pts from safe-area bottom-right to centre): Jump R48 B46 d70, Run R67 B133 d58, Crouch R124 B28 d54. Fire R196 B112 d86, Reload R67 B214 d50 (my picks).
- Round 2 (`arena/ui_hud_options2.png`) D/E/F: user wants it styled like THE HIT's own UI instead.
- The Hit UI style (menu_build.lua): Oswald bold uppercase, letter-spaced; off-white rgb(233,230,225); red rgb(216,69,42) (PLAY button, loading bar); dark rgb(14,14,15)/(22,22,23); secondary = white @0.95 fill + white stroke @0.88; 4px corners; grey text rgb(143,138,131).
- Round 3 (`arena/ui_hud_options3.png`): G circles+labels, H circles icons only, I menu squares (jump circle).
- NOT PICKED: the user says the "I" message was NOT a pick (2026-12-19). Style I was built anyway (HitHUD) and must be redesigned. Was: Menu-style 4px-corner squares, Jump a circle, red Fire, red rim/icon when on, labels in Oswald, ammo in Oswald with a red mag line. Not built yet. No crosshair (user removed it).
- Now: plain black circles with white stroke, text FIRE / R (pistol), Sprint + Crouch buttons, ammo text bottom-right.

## Open
- 2026-12-19 shoot sound options sent (arena/sounds/shots/*.mp3, sources.json): PISTOL A #427592 / B Glock 19X #828786 / C S&W M&P9 #703342; AKM A AK-47 #855843 / B Kalashnikov indoor #812210 / C #520934. Each recording split into shot (pistol 0.32s, AK 0.2s) + its own natural tail (plays after the last shot). Waiting for picks.
- DONE + saved 2026-12-19: pistol mag-out sound cut to ONE click (the release click, 0.04-0.15s of #719243) -> rbxassetid://124552343108788 (old 76597266034209 unused).
- 2026-12-19: mag-drop ground sound back ON (rbxassetid://83449917197051).
- DONE + saved 2026-12-19: AKM mag-in sound cut to ONE latch click (same AK-47 recording, 1.088-1.33s) -> rbxassetid://89348317732309 (old 2-hit 79828491543713 unused). User likes the AKM reload.
- TEST SETTING (user 2026-12-19): spare ammo 500 for both guns (GunConfig USP Reserve, AKClient CFG.Reserve). Put back (pistol 36, AKM 90) before release.
- DONE + saved 2026-12-19: dropped mags use collision group GunDebris (registered in GunServer) which ignores group Players (all character parts); player no longer pushed; mag still lands + plays MagFloor sound.
- DONE + saved 2026-12-19: shells are thrown, never collide, and are deleted as soon as they leave the screen (or after 1.2s). No shell landing sound.
- 2026-12-19 sound page sent (`arena/sounds_pick.html`, candidates in `arena/sounds/candidates.json`): 8 groups x A/B/C real CC0 freesound recordings (dry click, AKM mag out/in, pistol mag out/in, pistol slide release, mag hits floor, casing hits floor). User: "use whatever you think is best" (2026-12-19). My picks: empty click pistol 1B (9mm dry fire #674568), AKM 1A (rifle dry fire #725402); AKM mag out 2B + in 3A (same real AK-47 #674742); pistol mag out 4A (#719243), in 5B (#812532); slide release 6A (Beretta M9 #151067); mag hits ground 7A (#171620); shell hits ground 8A (#210102). Uploaded (main account, .ogg Audio): DryPistol 112461196875781, DryRifle 79215911493437, AKMagOut 79353004725229, AKMagIn 79828491543713, PistolMagOut 76597266034209, PistolMagIn 116536605285934, SlideRelease 127004958396188, MagFloor 83449917197051, ShellFloor 72854491055619. Wired in code (pistol: MagRelease/MagIn/SlideHome events; AKM: MagOut/MagIn markers; dropped mags + casings play on first touch). Installed + tested (9/9 sounds load, 0 errors) + saved 2026-12-19.
- DONE + saved 2026-12-19: casings no collision for the first 0.15s (they were stuck in the player), thrown right + up + a bit back (AK 12-16/9-12/2-3.5, pistol 10-13/8-11/1.5-2.5 studs/s), camera-based directions; land ~3.5-4.5 studs right.
- DONE + saved 2026-12-19: walk spread smaller (AK 0.7, pistol 0.6); modeled casings in Blender (maps/blender/casings.py: 7.62x39 bottleneck + 9mm, rim/extractor groove/primer/open mouth) -> ReplicatedStorage.GunFX.Casing762 (rbxassetid://124933528367831) / Casing9mm (rbxassetid://130725066315099), brass Metal, bouncy brass physics, tumble spin; AKM tactical reload loses dropped-mag rounds (+1 chambered = 31).
- DONE + saved 2026-12-19 gun extras: AKM spread (0.6 base +0.35/shot max 3.5, +1.4 moving, +3 air, recovers 5/s); AKM mag drop at MagOut (clone falls slightly forward, fades after 5s; in-hand mag hidden until 0.85s = new mag); brass casings on both guns (max 25, fade 2.5s; AK from Bolt attachment, pistol from slide); empty click (temp sound rbxasset://sounds/clickfast.wav until real sounds are picked). AKM ammo math unchanged (dropped mag rounds still kept).
- SOUNDS (user 2026-12-19): do NOT generate sounds myself and NOT ElevenLabs. Use real recorded sounds (free libraries), user listens and picks.
- 2026-12-19 user: button outlines look slightly CUT OFF (Run and others) -> fix: inner stroke + whole-pixel positions. Outline must brighten FASTER (0.06s on, 0.16s off).
- 2026-12-19 user: outline change must be SMOOTH on and off; Run and Crouch are HOLD buttons (on while held), not toggles. Crouch "offside" = its SPOT: moved up 7 (bottom 28 -> 35) verified + saved in TheHit 2026-12-19.
- 2026-12-19 user: REMOVE the red ON look. Pressing (tap or hold) AND being ON (run/crouch) = the white outline just gets a bit brighter. No fill/scale/red changes. Tap-anim options D-G not used.
- 2026-12-19 user: icons must be PURE WHITE (they looked grey). Done + saved: icons white, 0 transparency; red when ON.
- 2026-12-19 user: buttons need a PRESS (tap) animation, separate from the ON state, and still no shrinking. Options A ring pulse / B flash / C ripple REJECTED ("ass"). User wants simple and good. Round 2: D hold fill / E icon pop / F rim glow / G press dark.
- 2026-12-19 user: Fire button too BIG and its icon too small; redo every button size + icon size so each looks right. -> Fire 74, Jump 64, Run 56, Crouch 56, Reload 52; ICON_K Fire .42, Run/Crouch .42, Jump .36, Reload .38.
- (old) icon px = button size x ICON_K (Run/Crouch 0.36, Jump 0.31, Reload 0.32, Fire 0.32); labels Fire 10, Jump 9, others 8.
- 2026-12-19 user: ALL outlines WHITE (Fire too) and all button TEXT WHITE. Built.
- DONE + saved 2026-12-19 (HUD): no shrink on press (only a slight darken); Fire has a rim outline (@0.3); icons cropped to their shape (ImageRectOffset/Size) and sized Run/Crouch 20, Jump/Reload 18, Fire 24 px; all labels 8px; icon+label centred.
- DONE + saved 2026-12-19 (AKM): mag-in bump nudged left (-0.006 X); per-shot smoke puff like the pistol (2 particles, 0.7s) on top of the after-fire wisp; tracer removed.
- 2026-12-19 user: new button designs that do NOT copy Horizon; gun name smaller; ammo stays top-right. AKM recoil slightly less (done + saved in TheHit: ~10% less on all kick values).
- Round 4 (`arena/ui_hud_options4.png`): J Light (off-white buttons), K Red edge (dark glass + red bottom glow), L Outline (thick rings). All circles, no labels, smaller gun name (9px). User REJECTED all ("booty", 2026-12-19). 4 rounds rejected: next ask which real game HUD they like and copy that feel.
- User said "show all" -> round 5 (`arena/ui_hud_options5.png`): M COD Mobile feel, N PUBG Mobile feel, O Standoff 2 feel, P Arena Breakout feel.
- 2026-12-19 user: ALL CIRCLES, keep the text labels BELOW the icons (like P), Fire = the current in-game fire red rgb(216,69,42) (solid), use those icons. Then NEW icons for Jump, Run, Crouch.
- Round 6 (`arena/ui_hud_options6.png`): Q final style (P look, circles, labels under, red fire, red when on) + icon sets 1 Figures / 2 Arrows / 3 Figure+motion. User: "good" (Q style OK, figures set 1) BUT change the Jump icon (2026-12-19). Jump options round 1 (figures A-E) rejected: user wants NO stickman for Jump.
- FINAL (2026-12-19): keep Jump. Jump icon = C double up-chevron. Run + Crouch = figure icons (set 1). Style Q: circles, dark grey-green rgba(28,32,28,.5) + rim rgba(190,200,175,.45), icons/labels rgb(222,226,212), Oswald labels under icons, Fire solid red rgb(216,69,42) white icon/label, red ring+icon when on. Gun name 9px. BUILT + tested + SAVED in TheHit 2026-12-19 (HitHUD).
- 2026-12-19 user: Fire must use the bullet icon from the design picture (as an image, not Frames). ON state: user corrected (2026-12-19) -> keep the ring look (red ring + red icon + red label, NO fill), only the colour = exact fire red rgb(216,69,42). Reverted + saved. Fire icon rbxassetid://77329565528021.
- 2026-12-18 user: fix the AKM bugs "and etc" (death ghost, double hooks, other audit items).
- FIXED + tested 2026-12-19: AKM ghost after death, AKM double hooks, server NaN `from` check.
- Offered, not picked: AKM empty reload with bolt, dropped mag, spread, sprint/crouch poses.
- Continue Chapter 1 maps.
- DONE + saved 2026-12-19: shoot + tail sounds. User: "idk just pick best one". Picks: pistol #427592 (9mm pistol shot) shot 0.32s + tail 1.27s; AKM #855843 (AK-47 shot) shot 0.20s + tail 1.8s. Ids (main account): PistolShot 90249307331464, PistolTail 122049347858323, AKShot 94460410512342, AKTail 107748948594775. Tail plays 0.3s after the last shot (pistol S.tailToken; AKM scheduleTail). 4/4 load, 0 errors.
- REJECTED 2026-12-19: user disliked both new shot sounds (#427592/#855843 + tails): "old were better, louder". Reverted to old shot 92548218332516 on both guns (pistol vol 1.2 pitch 1.25, AKM vol 1.5). New ids unused. Saved.
- 2026-12-19: user still wants NEW shot sounds (not the old one), but LOUDER and better than old. Sent 4 pistol (A 855652 Glock punchy, B 883069 9mm, C 828786 Glock 19X, D 632821) + 4 AKM (A 812210 Kalashnikov indoor, B 163457, C 865983, D 404562), all processed loud (-8 dBFS hit, soft-clip). Previews in arena/sounds/shots2/. Waiting for pick.
- 2026-12-19: user: "look at ours and find close". FACT: old shot 92548218332516 = ElevenLabs-made (Dec 13, roblox-test commit 13a0734 Arena_el_shot_short2.ogg). It sounds full because it is mid-heavy (64% energy 500-2000 Hz), dark top, ~0.3s boom; my CC0 picks were thin/bright/clicky. Searched 204 CC0 freesound shots, ranked by closeness to old, match-EQ'd 60% toward old + made loud. Sent: Pistol close A 717585 (stage pistol), B 522085, C 382735; AKM close A 433858, B 484036, C 212601; plus OLD reference. Previews arena/sounds/shots3/. Waiting for pick.
- DONE + saved 2026-12-19: user: "keep our shot, make the tail realistic, last longer". Kept old shot 92548218332516 on both guns. New tails from real CC0 recordings: pistol #703342 (pistol at night, unprocessed) -> rbxassetid://71845278316159 vol 0.08; AKM #427597 (AR15 from 50 yd, distant echo) -> rbxassetid://128307833126881 vol 0.15. Tail starts -12/-11 dB under the shot, decay slowed (upward compression) so it lasts ~2.5-3s, EQ'd 40% toward old tone. Pistol: tail restarts 0.05s after every shot. AKM: tail plays when the burst ends (scheduleTail). Previews arena/sounds/tails/. 2/2 load, 0 errors.
- 2026-12-19 user (going AFK, "don't ask, go"): 1) AKM empty reload with bolt pull ("the pistol too?" = check pistol empty reload has its slide action). 2) Remove the pistol ground-hit sound ("case sound hitting ground"). 3) Then make the SHOTGUN (Remington 870) work, with sounds, without stopping.
- 2026-12-19 sounds uploaded (main account, real CC0): AKBoltPull 125672379880361 + AKBoltRelease 83017477788592 (#675008 AK-47 cocked, 1st cock); SGShot 79686886534175 (#660299 Shotgun Fire, made loud); SGPumpBack 92722797422899 (#379986), SGPumpFwd 85197641273374 (#379984); SGShellIn 115301073608375 (#108793). Shotgun tail reuses AK tail at lower pitch. Pistol empty reload already has slide lock + release (no change needed).
- WIP 2026-12-19 (user AFK): pistol mag ground sound removed. AKM empty reload = tactical frames + procedural bolt pull (gun cants right side down, left hand under receiver to the charging handle, pull/release sounds, slam thump), code in AKClient (BOLT_KEYS). Pistol already had slide lock/release.
- WIP 2026-12-19 Remington 870: viewmodel ReplicatedStorage.R870_Viewmodel built by arena/guns/r870_vm_build.lua (AKM rig + 870 kit parts at scale 0.545, grip at Gun origin, P4 = pump+bars+bolt on Motor6D "Pump", attachments Muzzle/Bolt(port)/LoadPort/PumpGrip). Client arena/guns/ShotgunClient.client.lua (tool "Remington 870", HUD name R870): 6 shells, 8 pellets in 3.4 deg cone, pump cycle 0.5s (back 0.16-0.27, fwd 0.33-0.43), shell ejected on pump back, shell-by-shell reload (gun rolls, left hand brings red shell to loading port, 0.52s per shell, fire stops the reload), empty reload ends with a pump. Server: per-pellet damage 12 body / 22 head, falloff full to 25 studs, floor 30% at 100. GunConfig Guns.R870.
- DONE + saved 2026-12-19: Remington 870 + AKM bolt pull + pistol mag ground sound off. Tests: shotgun 6 shots, auto reload to 6/494, holster mid-reload then redraw pumps (needRack), fire during reload cancels and fires (queued), 8 pellets at 8 studs = 96 dmg, AK empty reload 30 + 2 bolt sounds, pistol 13 with no mag floor sound, 0 errors. Review fixes: AK server hit gap now FireGap*0.5; NaN pellet guard; AK side-flash beam now starts at the muzzle (was drawn back toward the receiver).
- 2026-12-19 user on shotgun: "pretty good" but the shell-insert reload looks robotic ("always 1 angle robot tween"). Wants a better, organic left-hand shell loading animation.
- DONE + saved 2026-12-19: shotgun shell-load v2 (organic): hand travels in curved arcs (bezier) down to a pouch below-left and up to the port, wrist/arm twists through the cycle, shell turns from sideways to lined up with the tube and slides into the port, push is quick then a short thumb hold, every shell has random timing/pouch spot/gun angle, gun dips to meet the hand and bumps on each push, small breathing sway, overshoot settle on the way out. Cycle ~0.56s per shell. Picture arena/guns/shotgun_reload_v2.png. Tested 0 errors.
- 2026-12-19 user: shotgun reload v2 "good", but sent a reference screen recording (another game) where the shell push-in is very smooth; wants our push-in to match that.

