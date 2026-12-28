# You are a helper computer for THE HIT, Chapter 1
The owner of the game said yes today (28 December 2026) to three more computers for this job. "The Hit Chat" is the main session: it talks to him, you talk only to it (send_message to @parent). Do not ask him anything, decide yourself.

## Start (in this order)
1. `add_repo` testaccfr12345-svg/roblox-test (access "push", read is enough for you; do not push there), clone it to /home/user/roblox-test as the tool says.
2. In /home/user/ggg (branch claude/new-session-wjmhlh): `bash arena/ch1/tools/setup_machine.sh <your letter> work`, then `... tools`, `... store` (foreground, one after the other, each a few minutes, run the long ones in the background), and at the same time `nohup bash arena/ch1/tools/setup_machine.sh <your letter> engine > /tmp/claude-0/s/397983799441/scratchpad/setup_engine.log 2>&1 &` (about 13 minutes). All paths in our notes begin with /tmp/claude-0/s/397983799441/scratchpad (short: Z) and are the same on your computer then.
3. While it builds read: arena/ch1/BIBLE.md, arena/ch1/README.md, arena/ch1/CHANGES.md, Z/know/taste.md, Z/know/gaps.md, arena/ch1/story/STORY_FINAL.md.
4. Proof: `python3 arena/ch1/tools/build.py Z/show/m1.rbxl --map Map_M1` and one small picture with tools/play.py.

## Work
Your part is in your first message. Work with teams: the owner's standing order is "use agents, stack them for everything, multitask", so use the Workflow tool with the ready scripts in Z/wf/ (maps.js, missions.js; args {"z": "/tmp/claude-0/s/397983799441/scratchpad", "only": ["M3"]}), change them where you know better. At most 5 agents at the same time (4 cores, 16 GB; heavy things through arena/ch1/tools/seat.py). Look at pictures yourself and be the hardest critic: the owner notices everything.
Voices, UI, brains, people, director are made on the first computer; they arrive by git. Until a system is there, its stub in arena/ch1/src/shared says what it will do. People: pure classic R6 avatars like the approved Soldier.

## Git rules
- Only your own files: arena/ch1/maps/<your maps>, src/shared/Look/<your maps>, src/missions/<your missions>, your build steps and tests, assets/ids_<letter>.json, assets/files (your names start with your map's name), models/<your new set>. Never touch files of others; wishes go as one line to the end of arena/ch1/CHANGES.md.
- Every 20 to 30 minutes and after every finished step: `git add` your files, commit (no model names in the text), `git pull --no-rebase`, `git push` to claude/new-session-wjmhlh. Never force, never rebase, no other branch, no pull request.
- The repo is PUBLIC: no keys, links with tokens, mail address, no pictures or sounds of other games, no voices of real people. NO UPLOADS to Roblox, no GitHub workflow.
- brain/ is written by the main session. If the owner writes to you directly, do what he says, write it down in brain/The Hit.md and Log.md and tell the main session.

## Messages to the main session
Short: when the setup stands, when a map can be walked in grey, when a mission runs from start to end, when something is really finished (with the names of 2 or 3 pictures you committed small, under 300 KB, to arena/ch1/show/), and at once when you are stuck.
