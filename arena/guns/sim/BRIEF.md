# Brief: gun animations of THE HIT (read all of it before touching code)

## The request (user, 2026-12-22, word for word)
"the guns, all of them btw. upgrade their animation to the BEST possible shit u can. ABSOLUTELY. best. make it more realisric. more like not just stiffff. not sudden instant movements thay feel robot. upgrade it alotttttttt"

## The user's taste, in their own words (older messages, all still valid)
- "Right now it moves like a robot, like a tween script, instead of like a real person." "No straight-line tweens or constant speed. Use real easing with acceleration and slowdown, weight, overlap, follow-through and a little settle at the end of each move."
- "The hands lead the movement and the gun follows them. Arms, wrists and gun shouldn't all move together as one stiff block."
- "u take out the mag and put it back in like 2-3 moves, its so unhuman. humans move so much. i dont mean make it shaky." (= many small purposeful sub-moves, corrections, reactions; not jitter)
- "dude its too ai and too slow too smooth" / "good but not super smooth cuz irl it aint that smooth" / "make it a lil less jiggly" (= crisp human timing, contrast fast/slow, no floaty slow motion, no wobble)
- "the gun moves up way too much, cut that down" / "i want it like slightly go up and slightly turn" / "does so much tilt, maybe less tilt and smoother like the pistol motion"
- "when u insert mag make it realistic like a shake" but "it just bounces the whole arms and gun, 0 realism" (= the seat knocks the gun in the hands, the arms absorb it; never bounce everything as one block)
- "like always 1 angle robot tween" about a hand that keeps one angle while it moves (= the forearm / wrist must turn along the way)
- "it literally just sticks in the mag in 1 sec super smooth, its unrealistic" (= approach, slow down, find the well, touch, push, click, small check)
- "it feels like its not smoothly changing position and it sometimes tps" (= never teleport anything on screen, never pop a part in or out of view)
- "make the gun go back into the hand sooner"
- Looking around: "when u move screen the hands move a lil hard, just make it slightlyyyy move smoothly" / "very mild"
- Walking: rejected "goes left right left right and bounce", "its like dancing". Approved: tiny smooth up-down, almost no sideways, running NOT bigger than walking. The numbers in the scripts are the approved ones: do not raise them.
- "remove the run animation and keep it same as walk": there is NO sprint pose. Do not add one. No FOV change. No crosshair. No aim.
- Draw: "i like pistol equip": gun comes from below with a tilt and a small overshoot. Fists go down first.
- Recoil strength was tuned over several rounds: keep the peak kick (gun and camera) the same within 5%. Only its shape may change (fast out, slower back, small dip past the rest line, settle).
- Shotgun: reload tuned by the user ("very good"): hand goes straight down off screen, the next shell may only appear off screen, shell goes into the hole and the lifter flap opens only for the shell, every reload ends with a pump, the pump waits 0.4 s after a shot.
- Uzi: one hand, straight, tuned by the user (all TUNE values). Left hand only visible for the mag change. Mag leaves straight down, new mag comes from below. "less tilt". No cocking of the knob after a reload. "keep the shoot as it is" (strength and look of the shot).
- Pistol: gun tips out to the right of the hand, mag drops, new mag goes in, slide goes home at the end; slide is back during every reload.

## Never change
- The approved hold pose of every gun (first frame after the draw settled must look exactly like before, within 0.003 studs and 0.2 degrees, breathing excluded).
- Ammo rules, spread, damage, fire rate, sounds and their moments relative to the action, particles, casings, attribute names, remotes, HUD events, RenderStep names, tool hooks.
- The TUNE table names and meaning (`_G.AKTune`, `_G.PistolTune`, `_G.DeagleTune`, `_G.SGTune`, `_G.UziTune`): the user's tuner reads and writes them live, freezes the reload at one time and must still see a frozen pose. Every value the user tuned stays.
- No new uploads, no new assets.

## The engine: /home/user/ggg/arena/guns/GunMotion.lua (ModuleScript ReplicatedStorage.GunMotion)
spring (exact, any fps), path (keyed hand path: pass through / "rest" / "hit"), reach (minimum jerk), glide (0..1 value that travels like a hand and can change its mind), blend (hides a sudden pose change), arm (shoulder stays with the body, hand stays on the gun, forearm bends), life (breathing, drift, view lag, body inertia, sag when one hand holds the gun), kick (recoil and knocks), draw (staggered draw / holster that can turn around at any time).
The finished example of how to use it: /home/user/ggg/arena/guns/AKClient.client.lua. Follow its structure and naming.

## Physical rules every action must follow
1. The hand moves first, the gun answers 30-80 ms later. Position, pitch, yaw and roll never start and stop together.
2. Every touch (grab, press, pull, hook, seat, regrip, slide, bolt, pump stop, palm on the handguard) gives the gun a small push in the direction of that force; the arms absorb it.
3. When the left hand is away the right arm alone carries the gun: it sinks a little and wanders (life `support` 1..0).
4. Nothing on screen is ever completely still, and nothing ever jumps. Fast parts are allowed and wanted, as long as speed builds up and runs out.
5. A hand that carries something moves on an arc: quick start, long slow-down, small correction before it fits, short dwell, push.
6. If an action is cut short (holster in the middle of a reload, draw again while going down) everything continues from where it is.

## Tools (offline, 100x faster than the phone; folder /tmp/claude-0/s/616169558719/scratchpad/gunsim)
- `python3 suite.py TAG --guns USP --sc reload,draw [--dir DIR] [--fps 30] [--jitter 0.3]` runs the REAL scripts (from DIR if the file is there, else the repo) in a Roblox simulator and writes runs/TAG/GUN_scenario.json. Scenarios: draw idle walk sprint crouch jump look fire1 burst reload empty cancel switch spam movefire moverl. Must end with "0 with errors".
- `python3 view.py range runs/TAG/USP_reload.json out.png T0 T1 24 6` frame sheet (24 frames, 6 columns), `view.py sheet FILE out.png t1 t2 ..`, `view.py video FILE out.mp4 T0 T1 2` (half speed), `view.py trail FILE out.png T0 T1 Mag:0,0,0`. Open the PNG with the Read tool and really look: this is what the player sees.
- `python3 curves.py runs/TAG/USP_reload.json out.png T0 T1 [runs/base/USP_reload.json]` position / turn / speed curves of gun, hands, mag (dashed = second file). Flat lines = dead hold, vertical lines = snaps, trapezoids = robot.
- `python3 metrics.py runs/TAG --guns USP --full` dead-still time and speed jumps. Contacts may show up as jumps, nothing else.
- runs/base = how the guns were before.
- Compile check: `/tmp/claude-0/s/616169558719/scratchpad/luau/luau-compile --binary FILE > /dev/null`.
- Keep single commands under 50 seconds. Never touch Rustudio, the relay scripts (mcp/), git, or brain/. Only the main session does that.
