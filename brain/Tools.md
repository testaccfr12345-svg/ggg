# Tools

## Rustudio (Roblox Studio on the user's iPhone)
- MCP relay over HTTPS. URL + token come from the user's Rustudio Connect tab (don't save them here). Reconnect: POST initialize, keep the mcp-session-id header, send notifications/initialized.
- Tools: open_place, save_place {file, copy:false}, run_luau {target: edit|client|server}, play, stop, screenshot. The screenshot tool's own description: "A PNG of the 3D view" - tested 2026-12-19 with HitHUD live: buttons NOT in the picture. User believes it shows the screen; for UI checks ask the user for a phone screenshot.
- ROOT CAUSE of hangs (relay error 2026-12-19): "Rustudio Web tab disconnected mid-call (on iPhone Safari, switching apps pauses the tab)". The Rustudio Web tab must stay OPEN IN FRONT on the phone while I work; if the user switches to the Claude app, calls hang.
- Reconnect: scratchpad mcp/reinit.sh (grep ^mcp-session-id: only; the old grep also caught the expose-headers line and broke the sid). After a Rustudio restart a blank place is open: open_place TheHit first.
- SPEED (user 2026-12-19, "3+ mins for a crouch move"): small edits = patch the script Source in place with one short run_luau (string replace of the changed line), timeout 20s, fail fast and tell the user if the relay hangs. Never resend the whole script for a one-line change.
- AFTER EVERY INSTALL: read back the script from the edit DataModel (exists + Source length) BEFORE save_place. 2026-12-19 an install half-failed (relay), HitHUD got deleted and the place was saved without it -> user saw no buttons.
- run_luau target edit only works when Play is stopped. Relay drops often: ask the user to reopen the tab.
- Frame captures: install a debug copy with a fake os.clock (`_G.FAKE_T`, set relative to the real clock), step it, screenshot. Reinstall the real scripts before save_place.

## Asset upload
- MODELS (FBX) must be owned by the Rustudio user (7192261501) or LoadAsset fails "not authorized": use roblox-test workflow upload-fbx-main.yml (ROBLOX_API_KEY = account 7192261501, unbanned) with files in assets/upload_main/. Images can stay on TEMP_KEY.
- PNG / FBX into roblox-test `assets/upload`, push to main; the "Upload images" workflow uploads with secrets.TEMP_KEY. Read ids from the run log (UPLOADED lines), then delete the file.

## Research
- Agent Reach (reinstall each session: `pip install agent-reach && agent-reach setup --text`). Web, YouTube search, GitHub work; YouTube transcripts and Reddit are blocked from the cloud.
- yt-dlp: `--extractor-args "youtube:player_client=web_embedded,mweb"` + deno, then ffmpeg frames.

## Luau checks
- luau-compile --null / luau-analyze (download the Luau release binaries into the scratchpad).

## Blender
- bpy in a venv; props in `maps/blender/props.py`; FBX -> upload as Model -> InsertService:LoadAsset + ScaleTo(0.01). Axis Blender (x,y,z) -> Roblox (-x, z, y).
- 2026-12-19 user (angry): IGNORE the new account (TEMP_KEY). Upload EVERYTHING with the OLD key (GitHub secret ROBLOX_API_KEY = user's own account). Re-uploading the 7 avatar icons + all other assets that went to the new account since 2026-12-17 and swapping the ids.
- 2026-12-19 upload-assets.yml uses secrets.ROBLOX_API_KEY again (user's own account 7192261501). TEMP_KEY / account 25192607 = DO NOT USE. Re-uploaded on the user's account and swapped in code: avatar icons Skin 85252329890215, Hair 79983276806369, Beard 122346128396963, Eyebrows 70517022505218, Eyes 114795420616798, Mouth 96958224435839, Dice 78232320864989; combat skull 114370920496144 + shadow 116952165827977; The Hit bullet hole 106772930517072, HUD Run 126835466659325, Crouch 134293526104722, Jump 136453091126775, Reload 78260709949321, Fire 87957337954711; casing models 131469062908861 / 120571664746926 (their meshes dedupe to the same mesh ids 92326245264509 / 101167654675594, so the place's casing MeshParts were left as they are). TheHit.rbxl saved with the new ids.
- Rustudio is only open when the user opens it (battery). Ask once, by message or PushNotification, when everything is ready to install and test.
- Free motion capture: CMU database as BVH, single files at raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/091/91_23.bvh, list of motions in cmu-mocap-index-text.txt there. Reader and R6 retarget: `arena/enemies/mocap/`.

- SOUND UPLOAD LIMIT (official page create.roblox.com/docs/en-us/audio/assets, checked 2026-12-22): 100 free sounds per 30 days if the account is not ID verified, 2,000 if it is. Pictures and models do not count. Counted from the upload logs: 79 different sounds on the main account from 2026-12-12 to 12-22 (13+20+10+26+8+2), so 21 left if not verified (20 after HitSteps on 12-22); the first ones free up again on 2027-01-11. The user got angry when I said "98 used" (that number was wrong). RULE: pack many sounds into one file, keep count, tell him before using more than a few.
- Rustudio Web on the phone shows every model texture at max 256 px (fixed in its code). Never judge texture sharpness there.

## Rustudio on Linux = our own test engine (2026-12-28)
- Rustudio is open source (github.com/rustudio-org/rustudio, Rust). It runs without a window here, so The Hit can be played, tested and photographed WITHOUT his phone.
- `add_repo rustudio-org/rustudio read`, clone to /home/user/rustudio-org/rustudio, `apt-get install libasound2-dev libudev-dev mesa-vulkan-drivers`, `cargo build --profile agent -p rustudio` -> `target/agent/rustudio`.
- Play test: `RUSTUDIO_NO_UPDATE_CHECK=1 RUSTUDIO_NO_DIALOG=1 rustudio place.rbxl --headless --play-only --from-play --shots 5,10 --screenshot x.png --log x.log --result r.json`, `--device iphone_14`, `--click`, `--key`, `--luau client file.luau@SEC`, `--fixed-dt 1/60`.
- Our uploaded assets need a login, so they do not load here: fill the asset cache with our own files.
- What only his phone has: the place file TheHit.rbxl. Ask him for it.
- 2026-12-28 skills he could add (offered, NOT installed, not safety-checked yet, waiting for his pick): AshExplained/roblox-skills (MIT: roblox-publishing-discovery, growth-marketing, retention-monetization, analytics-instrumentation, liveops-roadmap), ndragun92/gamedev-craft (MIT: onboarding, encounters, level-design, loot), gamedev-skills/awesome-gamedev-agent-skills (Apache: survival-crafting, game-ai, audio-design), huoxuet/game-narrative (MIT), SyphoDev-yt/roblox-ai-skills (licence unclear: roblox-cutscene, roblox-map, roblox-sfx), Jakeschincariol/youtube-agent-skill (MIT: yt-package, yt-script, yt-viral), laSenu/roblox-in-this-town (licence unclear, viral Roblox shorts).
- ‼️ 2026-12-29 SOUND QUOTA read from Roblox itself: **82 of 2000 per month used, 1918 free** (new on 11 Jan). The old "100 a month, 18 left" was wrong. Packing stays (user's wish: few sounds).
- Chapter 1 uploads: private repo workflow `ch1-upload.yml` (dry run first, then `dry=false kinds=sound`), package made by `arena/ch1/tools/upload.py`. Mesh numbers: `ch1-meshes.yml` with ROBLOX_KEY_PLACE (user allowed it 2026-12-28, only reading our models).
- 2026-12-29 PUBLISH THE HIT TO EGG (user said yes): build (`arena/ch1/tools/build.py OUT.rbxl --open --real`; without `--real` everything is a giant shape on Roblox), copy to roblox-test `thehit/TheHit_Chapter1.rbxl`, commit, push, run workflow `publish-thehit.yml` with dry=false and sha=sha256 of the file. Prints the version number. Publish rule: end the message with ✅ and the version.
- 2026-12-29 Skill pack starrank-soft/vibepaper-skill (MIT, 72 skills) checked with the user's OK: no scripts, no hidden text. 5 installed for our own renders: social-cover-design, cinematic-mood-lighting, cinematic-color-grading, director-cinematography, film-style-extractor (their "use our paid generator" page removed). The other 67 are AI-generator prompts, product ads or drama scripts = not useful. More packs found, not downloaded: Lovedevandgames/youtube-thumbnail-studio, charlesdove977/ez-thumb, sergebulaev/youtube-skills, motouchi6124-ship-it/pose-contact-skill, majidmanzarpour/blender-game-skills (each needs his OK).
- 2026-12-29 User: "download all those skills". 5 more packs downloaded and safety-checked (all MIT, nothing hidden). Installed 6: youtube-thumbnail-studio, ez-thumb, yt-thumbnail-brief, yt-title-optimizer, yt-hook-scripter, blender-image-to-3d (paid image site + sign-up promo removed, project rule added: no AI generators, no uploads). NOT installed: pose-contact-skill (soft skin on anime models, no use for block characters) and 7 YouTube channel skills (descriptions, community posts, channel setup...). 168 skills in total now.
