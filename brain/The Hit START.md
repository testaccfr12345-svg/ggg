# The Hit: start here (new chat)

The Hit moved to its own chat on 2026-12-28. The chat "The Horizon Chat" keeps The Horizon. Do not work on The Horizon here.

## Read first
1. [[Rules]], [[Tools]], then [[The Hit]] (long: read the first part and everything from 2026-12-22 on, search the rest when needed).
2. `arena/STORY_v2.md`, `arena/STORY.md`.
3. Work files that are not in this public repo: private repo `testaccfr12345-svg/roblox-test`, `thehit_work/thehit_work.zip` (attach it with add_repo, unpack into your own scratchpad). "scratchpad/..." in the notes means these folders.

## Where it stands
He can NOT open Rustudio right now. Work goes on without it, installs come later in one go. When he can: open The Hit, send a new Connect link (the old one is dead, never write it into git).

Finished, NOT in the game yet, install in this order:
1. New looks of all six guns + light rain + 110 street models: `arena/guns/blender/looks/hitauto.py` (ids in `ids.json`, `maps/m1/thing_ids.json`).
2. Soldier's serious moves: `arena/enemies/next/`.
3. Choke + knife kill with the tactical knife: `arena/game/next/` (after 2, run `takedown/patched/make.py` first; list in `install/13_takedown.json`).

Models built, he has not said yes or no: AWM (`arena/guns/blender/awm`), M4A1 (`arena/guns/blender/m4a1`). Both still have plain surfaces; his rule: real textures on weapon models.

Mission 1 still to do: fists for the player and the Rookie, intro cutscene, mission flow (objectives, checkpoints, settings, secrets, sound).

## Open questions to him
- AWM: good or change? M4A1: good or change?
- Soldier's arms: bare, or black sleeves + gloves?

## Must keep
- SOLO game, 1 player per server. No blood pictures, no wounds, no tobacco, drugs, alcohol. Never upload anything violent or not approved.
- Uploads only with ROBLOX_API_KEY through roblox-test. TEMP_KEY = do not use. Sounds: 82 of 100 free uploads used, first ones free again 2027-01-11.
- This repo is PUBLIC: no pictures or videos of other games, no recordings of his, no keys, links or mail address.
- Never change the distance of a gun to the camera or values he tuned without asking. Soldier's chest never turns against the legs.
- Before release: test ammo 500 back to normal, remove GunTuner and the _G tune hooks, bright lighting off, SHOW_TEST flags false, remove workspace.EnemyTestYard.
- Both chats push to the branch `claude/new-session-wjmhlh`: always `git pull --no-rebase` before a push, never force.
- He reads on an iPhone: very short replies, plain English, pictures and videos of the progress.

## NOW (2026-12-28, evening): the whole Chapter 1 is being built, he is AFK
- New tree for everything: `arena/ch1/` (BIBLE.md = law for builders, README.md = how to build, play, photograph). All scripts of the game live in `arena/ch1/src` from now on, the old folders are history.
- Test engine: Rustudio headless on Linux (see [[Tools]]), the place is rebuilt from sources by `arena/ch1/tools/build.py`.
- My picks while he does not answer: story v2 (every mission plays differently), free AI voices for everybody incl. the hero (never ElevenLabs), no instruments in the game, soldier's arms stay bare, AWM = sniper of mission 3. NO UPLOADS until he says yes.
- Order: tools > UI, subtitles, voices, animations, brains > people and maps > missions 1 to 6 + hideout > reviews.
