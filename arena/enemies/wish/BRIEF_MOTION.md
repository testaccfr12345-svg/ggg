# Making an R6 soldier move, look alive and die like a real human

A solo story shooter on Roblox, played on iPhones. The enemy is a man in black jacket, jeans and boots with an AKM. He is built of 6 straight blocks (R6): torso 2 x 2 x 1, arms and legs 1 x 2 x 1, head about 1.2. No elbows, no knees. 1 stud is about 0.28 m, he is about 5 studs + head tall, HumanoidRootPart middle is 3 studs above the ground.

The user's own words about him:
- NEWEST and most important: "now make VERYYY good and realistic animations for npcs, walking, and other animation things. running, especially when dying getting killed."
- "when they die it should be like instant. they fall super realistically, pushed a lil and fall. like bro put detail into this"
- "give them a cool ass, slow and good walk for the style and shit"
- "a lot of real animations that make him look like an actual human looking around and shit, rather than just a stiff ass mf. an idle animation for holding gun too, looking around and shit"
- "add effects for getting hit", "not robotic", "fast reaction"
- He judges by eye on a phone, he hates: stiff, floaty, slow motion, twitchy, robot tweens, things that pop or slide.

Read first (all read only for you):
- /home/user/ggg/arena/enemies/SoldierMoves.lua  : today's poses (idle, aim, reload) and five keyed death falls. Every pose starts with the gun, then both arms are laid from the body to their place on the gun, so a hand can never leave it. Keep that principle.
- /home/user/ggg/arena/enemies/SoldierAnim.client.lua : how the game uses it (every frame it writes the C0 of 6 Motor6D + the gun's; C1 is identity; all of this is only on the client).
- /home/user/ggg/arena/guns/GunMotion.lua : springs, keyed paths, reach/smooth curves. Use them.
- The lab in /tmp/claude-0/s/616169558719/scratchpad/npc/pose : npcsim.luau runs the REAL Luau module without Roblox (lune, ../../lune/lune), npcdraw.py / npcview.py / simdraw.py draw him from any side, falls.py and fallcheck.py are examples. Make your OWN copy: mkdir /tmp/claude-0/s/616169558719/scratchpad/npc/NAME, copy the files, change H / paths to your folder. Never write into npc/pose, never into /home/user/ggg, never touch scratchpad/mcp (live game), no uploads. Single commands under one minute, at most 2 processes at once (others are working on this machine too).
- If you want: the skills roblox-animation-craft, animation-systems, game-feel (Skill tool) for principles.

Luau rules: plain Luau, only maths (CFrame, Vector3, math, table), no Instances, no RunService: the module must run in the lab and in the game. Must also run on phones: count your time with os.clock in lune. Comments short, in simple words, say why, not what.

You cannot see it move, so make contact sheets with many small frames (24 to 40 pictures, every 0.033 to 0.1 s) from two sides, look at them with the Read tool, and measure: speed of every block, jumps between frames, foot sliding, depth in the ground, gaps at the joints, how still it is at the end. Compare with how a real body moves (weight, order of the joints: hips, chest, shoulder, head, hand; nothing starts or stops all at once). Improve at least twice after your first version. Exaggerate a little: he is seen from 10 to 40 studs on a small screen.

## Interface of the death: SoldierFall.lua
```lua
-- parts = { torso, head, ra, la, rl, ll } : world CFrames at the moment he is hit (any pose: aiming, walking, reloading, crouching). ra = right arm block, its hand end is -Y
-- vel = Vector3, how fast he was moving. hit = { part = "torso" | "head" | "ra" ..., point = Vector3, dir = unit Vector3 the bullet flies, power = 1 rifle bullet, 0.6 pistol, 1.6 big pistol, 3 shotgun close }
-- world(from, to) -> position, normal or nil : ray against the level (walls, floor, stairs, crates), bodies are not in it. Use few rays (max 8 per frame).
local fall = Fall.new(parts, vel, hit, world, seed)
local resting = fall:step(dt)      -- moves everything; fall.parts.torso ... = CFrame. true when nothing moves any more (then it is not called again until a hit)
fall:hit(part, point, dir, power)  -- somebody shoots the lying or falling body: it jolts a little at that place and settles again
```
Wanted: the reaction is visible in the FIRST frame after the hit (no slow start). The bullet pushes the place it hits: chest hit = that shoulder is thrown back and he turns with it; head = head snaps, everything goes limp at once, he drops almost straight down; leg = that side gives way first; shot in the back = chest forward, he goes down on his front; shotgun close = clearly thrown back 2 to 4 studs. A rifle bullet pushes him only a little (0.5 to 1.5 studs). For the first 0.1 to 0.35 s a rest of muscle tone: he staggers, half a step, tries to keep his balance, knees (hips here) give in, then only weight. Different every time (seed). Down in 0.6 to 1.2 s, at rest after at most 2.5 s, no jitter, no sinking, no floating, no stretched joints (gap under 0.08 studs), limbs do not go through the torso or the ground more than 0.15 studs, joints stay inside human limits (arms, hips, neck), natural lying poses with bent hips, one arm under or beside him, never a flat T or X. Works on slopes, on stairs, against a wall (he slides down it), over a crate, off an edge (he keeps falling). Budget: step under 0.15 ms in lune for one body.

## Interface of the living: SoldierLife.lua (may come with a changed SoldierMoves.lua that still does everything the old one did)
```lua
local life = Life.new(seed) -- every soldier his own, two never move alike
local J = life:step(dt, {
	vel = Vector3,      -- speed over the ground in the space of his feet: x right, -z forward (studs/s)
	turn = number,      -- radians/s his feet turn
	state = "calm" | "suspicious" | "alert" | "combat" | "search",
	aim = 0..1,         -- gun up (already smoothed)
	twist = number, pitch = number, -- radians from his feet to what he looks at (already smoothed, twist up to 90 degrees)
	crouch = 0..1,      -- behind low cover: he has to get about 1.6 studs lower (kneel with one leg forward, one back)
	reload = seconds of 2.6 or nil, kick = recoil 0..1.4,
})
-- J = root, neck, rs, ls, rh, lh, gun, newMag, oldTilt exactly like Moves.pose, and J.foot = "l" or "r" in the frame a foot lands (for the step sound), else nil
life:flinch(part, dir, power) -- he is hit and lives: part = "Head" "Torso" "Left Arm" "Right Arm" "Left Leg" "Right Leg", dir = unit vector of the bullet in the space of his feet
```
Wanted:
- Calm walk at 4 to 5 studs/s: slow, heavy, relaxed, cool: a man who owns the place. Hips carry the weight from foot to foot, shoulders turn against the hips, small roll, gun hangs low and lags behind, head stays level and looks around on its own. Heel lands with weight.
- Walk with the gun up (6 to 9 studs/s, any direction: forward, back, sideways, diagonal), run at 14 to 17 studs/s (leaning forward, gun across the chest).
- Feet do not slide: the foot on the ground must stay where it is (less than 0.12 studs per step). Straight legs of 2 studs: use big hip angles, let the pelvis turn and dip, lift the swinging leg a little into the hip. No knees, so hide it well.
- Starting, stopping (leans, one step to settle) and turning on the spot (small steps, not a turntable).
- Calm standing: breathing, weight goes from one leg to the other every 4 to 9 s, looks around: eyes and head first, chest follows, holds, comes back; now and then something human: checks the chamber or magazine of his gun, rolls his shoulders, re-grips, looks behind him, looks at the ground, stretches the neck, lets the gun hang on one hand for a moment and wipes his face or fixes his hair. At least 8 of such small scenes, random order, never in step with another soldier, every one can be broken off at once when the state changes.
- suspicious: freezes, head snaps to the noise, then the chest, gun half up, leans forward to listen. search: gun half up, scans corners, short stops. alert: startles, gun comes up fast (0.25 s) with a small step.
- combat: never quite still: small shifts, leans into the gun, recoil goes through shoulder, chest and head.
- flinch: 0.25 to 0.45 s, in the direction of the bullet, at the right place (hit arm lets go a little, leg gives in, head snaps), then he has himself under control again. The gun hand never leaves the gun.
- Everything blends: no pop when the state, the speed or the reload changes in the middle of something. Budget: step under 0.10 ms in lune.

## NEW, MOST IMPORTANT: motion capture of REAL PEOPLE is here. The final version must be built on it
The user wants "VERYYY good and realistic". Made-up sine gaits are not good enough any more. In /tmp/claude-0/s/616169558719/scratchpad/npc/mocap (read only for you, copy what you need into your folder):
- bvh/*.bvh : 58 clips of the CMU motion capture database (free, may be used in a game that is sold; the raw clips themselves may not be resold, so only small derived curves go into the module). What is in them: dl/cmu-mocap-index-text.txt. Good ones: walks 91_23 CoolWalk, 91_33 MachoWalk, 91_12 TooCoolWalk, 105_12 105_23 105_33 (another man, same styles), 105_28 GhettoWalk, 105_11 LavishWalk, 104_28 104_29 SternWalk, 104_44 104_45 AttitudeWalk, 104_35 SlowWalk, 104_19 103_07 93_07 CasualWalk, 105_18 CarefulWalk LookingAround (suspicious / searching), 136_09 136_11 crouched walk forward / backward; runs 104_37 104_48 RunThrough, 09_01 09_05 35_17 run, 104_53 104_54 StartRun, 104_56 104_57 RunStop, 127_05 run to quick stop, 16_33 slow walk and stop, 127_13 127_14 side steps; standing 111_28 113_21 77_02 standing, 40_10 waiting for a bus, 137_28 normal wait, 77_01 77_04 looking around; falls 90_18 RugPullFall (feet lost, on the back: 0.50 s from balance to ground), 90_16 on the face, 85_15 88_04 falls, 104_13 stumbling, 105_26 hurt stomach walk, 105_24 hurt leg walk, 22_12 23_12 being bumped into, 111_12 lies down.
- mocap.py : clip(name) reads a clip (joint positions in metres, rotations, 60 fps). r6.py : puts it on the six blocks (rigs, local). look.py / falls.py : contact sheets, for example python3 look.py /full/path/out.png 104_37:0.2:0.95:13 (clip : from : to : pictures).
- See s1.png, r.png and f.png there: the real people on his blocks. That is the quality wanted.
- loops.json + REFERENCE.md (being written right now; if they are not there yet, go on and look again later): clean loops and one-shots as curves, ready for the module.
How to use it: walk, run, start, stop, turning steps, standing with weight shifts and looking around are PLAYED from real curves (small tables of numbers in the module, 16 to 32 samples per cycle, smooth interpolation, blended by speed and state, phase driven by the distance walked so that feet do not slide), then his own layer on top: both hands on the gun, aim, recoil, breathing, flinch, head to the target. For the death: real reaction and timing first (how hips, chest, head and knees go), physics after that.
Lengths: a man's hip joint is 0.94 m high, the soldier's 2 studs, so 1 m = 2.13 studs: a real relaxed walk is about 2.3 to 2.8 studs/s, a jog 7 to 9. The game moves him at 4.6 (calm), 8 (gun up), 16 (run) studs/s. The brain can be changed: say which speed looks best for the calm walk (3 to 4.6) and for the run (13 to 16).
