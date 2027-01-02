# First-person gun animation reference (The Hit)

One file made from 8 research reports (ak, pistol, deagle, shotgun, smg, movement, human, tech), 2026-12-22. For whoever codes the AKM, USP Compact, Desert Eagle, Remington 870 and one-handed Mini Uzi: Roblox, 60 fps, vertical FOV 70, block arms, no aim-down-sights.

**`BRIEF.md` (same folder) beats this file.** Hold poses, kick peaks and bob sizes the owner approved stay as they are. Take shape, order, timing and reactions from here.

**Method tags:** `[T]` tracked (tracker or 3D solve on footage), `[F]` frames (read by eye, frame by frame), `[Q]` quoted (game code, papers, talks, web), `[E]` estimated or calculated. A tag covers the numbers in front of it in the same cell or sentence, back to the previous tag; the tag behind a clip name covers its `t (s)` column. Trust order: [T] at 60 fps, [F], [Q], [E].

**Units and signs**

- t = 0 is the first visible change (draws: first visible pixel, not the button press). 1 frame = 1/60 s.
- %H, %W = percent of screen height, width, as filmed. At FOV 70: 1 %H = 0.80 deg of camera pitch near the centre = 0.014 x distance from the camera [E]. MW2019 rifle clips: multiply %H by 0.68 for our FOV [E]. Degrees, cm and seconds carry over unchanged.
- Signs: pitch + = muzzle up, yaw + = muzzle right, roll + = clockwise (top of the gun leans right); x right, y up, z forward, measured at the pistol grip. Port: `CFrame.fromEulerAnglesYXZ(pitch, -yaw, -roll)` in radians, position `(x, y, -z)`.
- These signs are certain for the AKM. For the other guns the side is written in words where the report gives it; a bare signed roll there, and every camera roll, is as filmed: copy the change of side, not the side.
- cm to studs: our USP mesh is 0.166-0.173 m per stud [E]. Clips: MW2019, MWII (2022), MW3 (2023), MW4 (2026), BO1, BO6 are Call of Duty; RoN = Ready or Not; TF2 = Titanfall 2.

**Owner rules that decide which timeline fits us** (from `BRIEF.md` and the current scripts, not from the research)

- All guns: hands lead, gun follows. No sprint pose, no FOV change.
- AKM: one magazine in the hand at a time. The LEFT hand pulls the bolt from under the receiver.
- USP, Deagle: the old mag drops free and the slide is back in every reload, so both reloads end with a slide release.
- 870: the pump waits after a shot, and every reload ends with a pump.
- Uzi: left hand on screen only for the mag change, mag leaves straight down, no knob pull, little tilt.

## 1. What makes it feel robotic / alive
Worst first. The order is a judgement from how often and how strongly the reports name each cause; the numbers are theirs.

| # | Robotic | Alive | Proof |
|---|---|---|---|
| 1 | Everything starts and stops on the same frame | Hand, gun, each axis, forearm and camera get their own start and arrival | MW2019 AK raise arrives in the order yaw 0.10 s, pitch 0.18, depth 0.23, roll 0.27 [T]. MW2019 1911 reload starts: gun rear +17-33 ms, camera roll +33, left hand +83, gun in pose +317 [T] |
| 2 | All moves have the same length and speed | Hold, fast, hold | Mechanical moves last 3-8 frames between holds of 0.1-0.45 s in all five AK games [F] |
| 3 | Every key eases to a stop, poses park | Pass through keys with speed, drift during holds | MW2019 1911 raised pose: median 54 %H/s, slowest 5% still 17 %H/s [T]. A 0.28 s hold drifts 2.8 %W [T] |
| 4 | A hand touches the gun and nothing happens | Push on every contact, same frame, back in 0.05-0.1 s [T] | AK mag rip +8 deg roll in 2 frames; click 1.6 cm down and -5 deg roll; bolt pull +10 deg roll in 4 frames; slam 3 cm forward in 2 frames [T] |
| 5 | Recoil is one ease-out | Fast flip plus slow push (two springs) | Real .45 USP: +25 deg at 50 ms, about 0 at 130 ms, +6 again at 200 ms, then +2 for 0.5 s [T]. One spring misses a .45 by 5-6 deg, two by 1.5-2 deg [E] |
| 6 | Arms glued to the gun | Arms get a later, smaller, slower copy of the kick | Real USP: hand peaks at 83 ms, muzzle at 50 ms, and the hand rises 23% as much [T]. MW2019 .50: hands peak 0.05-0.065 s after the muzzle [F] |
| 7 | Hits are softened | Arrive at full speed, stop dead, bounce | AK kick 6.5 cm back in 1 frame [T]; slide shuts in 1 frame [F]; pump stops in 1 frame, then the hand bounces back 11-28% of the stroke [T] |
| 8 | The move ends exactly on the pose | Arrive slightly wrong, then correct | MW2019 1911 lands 1.6 %H below rest, settles at 3.4 Hz, damping 0.53 [T]. AK wobbles 0.28 s (tactical), 0.4 s (empty), 0.36 s (raise) after it is home [T] |
| 9 | Hands ease in and out evenly | Early peak speed, slow homing, touch, push | Real reaches peak at 25-44% of the time and home in from 75% [Q]. Real mags hover 0.2-0.4 s at the well, then go in within 0.07-0.1 s [F] |
| 10 | Gun hangs on rails while the free hand works | It sags when the hand leaves and comes to meet the hand | AK: -3.8 deg pitch, +6 roll, 4.7 cm right within 0.2 s; at the regrip it reaches 9.5 cm forward and is pulled in within 0.15-0.2 s [T] |
| 11 | Camera parked during a reload | Small authored camera track, jolt per contact | MW2019 camera is still for only 7-19% of a pistol reload; Phantom Forces moves 0.011 %H [T] |
| 12 | Walk bob switches on and off | Gun sinks with the first step, rises after the last | TF2 pistol sinks 4.3 %H in 0.40 s, MW2019 rifle 7.4 %H in 0.28 s; back up in 0.62 and 0.38 s [T] |
| 13 | Idle is dead, or one sine on all axes | Two or three slow, unequal layers; camera still | CS2 idle 0.002 %H = dead; MW2019 0.47 x 0.68 %H and 0.83 deg roll in 4 s [T] |
| 14 | A clip finishes, then the next one starts | Overlap phases, melt away the jump on interrupts | Real reload phases overlap 0.03-0.15 s [F]. MW2019 drops the mag 0.03 s before the gun is in pose [F] |
| 15 | Every repeat is a copy | Vary time, camera shake and auto-fire kick | The same person varies 6-8% in time [Q]. MW3 auto-fire kick size has a 27-33% standard deviation [T] |
| 16 | Springs depend on the frame rate | Exact springs (section 4) | Euler at 5 Hz, damping 0.4 shows 68% of the recoil at 60 fps, 29% at 30 fps, and explodes at 20 fps [E] |

## 2. Shared motion layers
All layers add up every frame. Each keeps its own state; none is switched on or off, only its target changes. p-p = peak to peak. "Use" = the value to start from.

| Layer | Amplitude | Frequency or time constant | Damping | Overshoot | Source |
|---|---|---|---|---|---|
| Idle drift, two hands | Rifle 0.47 %H side, 0.68 %H up-down, 0.83 deg roll in 4 s, about 2 %H wander in 8 s [T]. Pistol 0.25-0.40 x 0.20-0.37 %H, 0.34-0.62 deg p-p [T] | Rifle mostly 0.12-0.4 Hz, pistol 0.6-1.6 Hz [T] | noise | none | MW2019, TF2 (movement) |
| Breathing | 1.2-1.7 %H is the ceiling (whole chest travel) [E] | One breath per 3.8 s, 12-20 per minute [Q] | sine | none | human |
| Idle, one hand (Uzi) | 1.28-1.40 %H up-down, 0.25 %H side, 0.9-1.4 deg p-p [T] | 3.1 s period [T] | sine | none | Deathloop (smg) |
| Real hold sway (ceiling for jitter) | SD 0.18 %H each way, 0.72 x 0.63 %H p-p [T] | 0.5-4 Hz; 7-13 Hz carries only 0.013-0.016 %H [T] | - | - | real pistol, 60 fps (human) |
| Walk bob | 2.2-2.4 %H up-down, 0.6 %H side, 1.2-2.4 deg roll p-p [T]; running at most 10% more [E] | 1.6-2.1 steps/s, rate follows speed, size stays [T]; side at half the step rate [Q]; running 2.8 steps/s [E] | near-pure sine, 2nd harmonic 1.5-11% [T] | none | TF2, Half-Life 2 (movement) |
| Slow wander under the steps | Tarkov 4.5-4.8 x 3.8-5.2 %H [T]; use about 1 %H [E] | Slower than 0.75 Hz [T] | noise | none | Tarkov (movement) |
| First step: gun sinks | TF2 pistol 4.3 %H, MW2019 rifle 7.4 %H [T]; use 4-6 %H [E] | 0.40 s, 0.28 s [T] | - | Rebound 0.9 %H, 1.7 %H [T] | movement |
| Last step: gun rises | TF2 6.0 %H, MW2019 11.8 %H [T] | 0.55-0.62 s (5.2 rad/s), 0.38 s (10 rad/s) [T] | 0.98, 0.9-0.97 [T] | Height none; side 1.5 %H at 0.32 s [T] | movement |
| Turn lag | Trails, per 100 deg/s: Tarkov 0.5-1.4 %H, Sandstorm 3.9-4.0 %H and 3-5.5 deg roll [T]; use 1.3 %H (soft limit 4.5) and 1.2 deg (limit 4) [E] | Tarkov 6-8, Sandstorm 13-22 rad/s [T]; use 12, heavy 10, light 14 [E] | 0.2, 1.0 [T]; use 0.7-0.8 [E] | 1.7-1.9 %H and 4-8 deg roll after a hard stop, quiet by 0.65 s [T] | movement |
| Real head turn (check) | Gun trails by up to 37% of the turn [T] | 75 ms late, 0.12 s fade, gone 0.37 s after the peak [T] | - | none | head camera, 30 fps (human) |
| Jump and fall | Up 1.2 %H in 0.2 s, then sinks 9.9 %H over 0.63 s of falling [T] | - | - | - | TF2 (movement) |
| Landing | 9.2 %H after a fall of about 1 s; 21.4 %H is a drop near the engine's limit [T]; normal hop 3-6 %H [Q] | Down 0.10-0.17 s [T], back 0.3-0.45 s [T]; 11.9, 10.1 rad/s [T] | 0.90, 0.52 [T] | none, 7% [T] | TF2, MW2 2009; CoD4 code (movement) |
| Crouch | AK 1 inch down and back; USP, Deagle 2 down, 1 right; shotgun 1.7 down [Q] | Camera 0.20 s, gun time constant 0.17-0.20 s [Q] | - | - | CoD4 code (movement) |
| Strafe tilt | 1-1.5 deg, on the gun only [E] | - | - | - | movement |
| Support hand lets go: sag | Pitch -3.8, yaw -2.3, roll +6 deg, 4.7 cm right [T] | Lowest at 0.18 s [T] | - | - | MW2019 AK (ak) |
| Drift inside a reload hold | 1-3 deg and 0.5-1 cm [T] | For the whole hold | noise or slow keys | - | ak |
| Reload start, camera roll | 2.8-2.9 deg [T] | 0.13-0.20 s, 3.7-3.9 Hz [T] | 0.41-0.43 [T] | 0.7 deg [T] | MW2019 pistols (tech) |
| Contact push on the gun | Per contact, see section 3 | Peak in 2-5 frames, back in 0.05-0.1 s [T] | - | Often past the start | ak, smg |
| Contact jolt on the camera | 2 %H down, then 2 %H up [T] | 4.5-5.2 Hz, over in 0.17-0.20 s [T]; trough 0.033 s after contact [F] | 0.34-0.39 [T] | is the layer | MW2019 pistols (tech) |
| Landing on the hold (reload end, draw) | 1.6 %H below rest [T] | 3.4 Hz [T]; picture moves 0.3-0.4 s longer than the lock on the player [T] | 0.53 [T] | then 0.1-0.2 %H drift [T] | MW2019 1911 (tech) |
| Kick, depth | AK 6.5-6.8 cm; pistols 11-28% of the eye distance; .50 47% [T] | AK full in 1 frame, returns at 2.6-3.1 Hz [T] | 0.96-1.0 [T] | none | ak, pistol, deagle, tech |
| Kick, pitch | See each gun | Pistols 6-9 Hz plus a slow 1-4 Hz [T]; AK 5.5-5.9 Hz [T] | 0.2-0.47; AK 0.17-0.20 [T] | Dips to about rest, then rebounds [T] | pistol, tech |
| Kick, sideways | AK 3.2-3.3 %H [T] | 2.7-2.9 Hz [T] | 0.68-0.75 [T] | about 4.6% [E] | tech |
| Kick, arms | 23% of the muzzle rise [T] | Peak 83 ms (muzzle 50), sinks back over 0.5 s [T] | slow spring | second hump at 200 ms [T] | real USP (pistol) |
| Kick, camera | AK 1.5 %H; pistols 1.8-2.0; .50 2.4; 870 10.8-11.5 %H [T] | AK 2.5 Hz; .50 12 Hz beats; 870 2.3 Hz [T] | 0.54; each beat 0.6-0.7 of the last; 1.0 [T] | 0.05 %H; 2-3 beats; none [T] | tech, pistol, deagle, shotgun |
| Camera while walking | Pitch 0.02-0.15 %H, roll 0.03-0.39 deg p-p [T] | Step rate | - | - | TF2, BF3, BF2042 (movement) |
| Clip change or interrupt | Whatever the jump is | Half-life 0.1 s [Q]; 90% gone at 0.28 s [E] | critical | none | tech |

## 3. Guns
Durations stand behind each clip name and run from the first visible change to rest. Only for the first pickup, MW2019 and BO6 play a longer draw: pistols with a slide check 0.75-1.03 s, the AK with a bolt pull 1.35 s [F].

### 3.1 AKM
Rest pose check (MW2019 AK-47): yaw -1.4, pitch +0.5, roll +2.0 deg; grip 8.0 cm right, 11.3 down, 19.7 forward [T].

| Action | t (s) | Gun | Who leads, who lags | Camera |
|---|---|---|---|---|
| Draw (MW2019, 0.63 s [T]) | 0-0.10 | Enters bottom left at yaw -40, pitch -16, roll +26, 12 cm low, 11 forward; yaw is down to -3 at 0.10 [T] | Support hand already on the handguard [F]. Butt first: receiver at rest height at 100 ms [T] | Pitch -1.3 deg [T] |
| | 0.08-0.18 | Pitch -13 to 0 [T] | Muzzle 67-83 ms behind the receiver [T] | 0 at 0.15 s [T] |
| | 0.18-0.27 | Overshoot: pitch +2.0 at 0.20, depth -1.3 cm at 0.23, roll -3.2 at 0.27 [T] | Arrivals: yaw 100, pitch 180, depth 230, roll 270 ms [T] | Dip -0.47 deg at 0.28 as the stock lands [T] |
| | 0.27-0.63 | Wobble; second swing pitch -0.8 at 0.5 [T] | Roll settles last [T] | Roll +/-0.5 deg [T] |
| Holster (MW2019, 0.42 s [T]) | 0-0.16 | Only sags: pitch -2.8, yaw -3 [T] | Support hand lets go first and turns over the top of the gun [F] | |
| | 0.15-0.42 | Drops, faster every frame: yaw -4 to -28, pitch -2.5 to -19, roll +5 to +28, 8 cm left, 8 down at 0.30 [T] | Gun 150-170 ms behind the hand; stock leaves last [F] | Pitch -2.3 deg at 0.28, back at 0.53 [T] |
| Idle (MW2019) | loop | 0.6 x 0.7 %H, 0.9 deg in 0.9 s, irregular, 1.1-1.8 %H/s [T] | | Still: within 0.15 %H [T] |
| Shot (MW2019, 0.27 s [T]) | 0-0.05 | 6.5 cm straight back in one frame, stays at -6.8 [T] | Depth first | +0.69 deg at 0.03 s, about +0.5 until 0.12 [T] |
| | 0.05-0.117 | Muzzle up to +2.7 deg, depth already back to -4 cm [T] | Pitch peaks 100 ms after depth [T] | 0 at 0.13-0.15 s, roll shake +/-0.75 deg [T] |
| | 0.117-0.27 | Depth to 0; small dip, pitch -0.5 at 0.217 [T] | | |
| Burst (MW2019) | 0.110 per shot [T] | Stays 3.7 cm back on average, never reaches rest between shots [T] | After the last shot: gun home in 170-180 ms, view in about 450 [T] | Steps of +0.6 deg per shot, 5.8 deg after 9 shots [T] |

- Heavier draw: Sandstorm AKMN never passes rest height, sags 4.5 %H below it at 0.50 s and floats up by 0.85 [T]. If ours should feel heavier, stretch the first 0.2 s to about 0.3 s and keep the arrival order [E].
- Shot springs (MW2019): depth set to full then 2.6-3.1 Hz, damping 0.96-1.0; muzzle height 5.5-5.9 Hz, 0.17-0.20; sideways 2.7-2.9 Hz, 0.68-0.75; camera pitch 2.5 Hz, 0.54 [T]. Roll in fire curves is +/-3 deg noise [T].
- Real shouldered AK: gun jumps back first, head follows 47 ms later and 1.3-1.45x as far, pitch only +1.3 to +2.3 deg (30 fps) [T].

**Tactical reload**, 2.5-2.9 s for us [E]. Copy the order of Sandstorm (one mag in the hand at a time) and the sizes of MW2019 (which holds two).

| Phase | Sandstorm, 3.60 s [F] | MW4, 2.82 s [F] | MW2019, 2.38 s [F] | Gun reaction (MW2019, from rest) | Camera (MW2019) |
|---|---|---|---|---|---|
| Hand opens and leaves | 0.07-0.27 [F] | 0-0.27 [F] | 0-0.10 [F] | Sag: pitch -3.8, yaw -2.3, roll +6, 4.7 cm right, lowest at 0.18 [T] | Yaw -1.5 deg at 0.2 [T] |
| Hand on the old mag | at 0.27 [F] | 0.47-0.57 [F] | 0.38-0.52 [F] | Rises: passes rest at 0.31, pitch +11, roll +18 at 0.52 [T] | Pitch -2.9 deg at 0.5 [T] |
| Grip hold | 0.27-0.75 [F] | 0.57-0.94 [F] | 0.52-0.63 [F] | Keeps drifting: pitch +12 to +17, roll +19 to +22 [T] | |
| Rock out | 0.77-0.87 [F] | 0.95-1.04 [F] | 0.63-0.70 [F] | Roll 22 to 30 in 2 frames, pitch +20 [T] | Pitch -4.1 at 0.7 [T] |
| Swap (no hand on screen) | 0.95-1.70 [F] | 1.04-1.37 [F] | 0.70-1.00 [F] | Roll +34, yaw +2 to -9 [T]; Sandstorm floats near rest, cants up from 1.3 [F] | Lowest, pitch -5 at 0.9-1.0 [T] |
| New mag, front lug touches | 1.70-1.93 [F] | 1.37 [F] | 1.00 [F] | Gun already waits in pose | Yaw +1.4 at 1.1 [T] |
| Hook, press, hold | 1.97-2.33 [F] | 1.37-1.69 [F] | 1.00-1.15 [F] | Plateau: roll +37, pitch +25, yaw -10 [T] | |
| Rock back, click | 2.33-2.50 [F] | 1.70-1.79 [F] | 1.17-1.25 [F] | 1.6 cm down, un-rolls 5 deg [T] | |
| Hold on the mag | 2.50-2.72 [F] | 1.79-2.09 [F] | 1.25-1.40 [F] | Springs back, roll 31.5 to 36.4 in 0.1 s [T] | Pitch -3.4 at 1.4 [T] |
| Hand travels back | 2.73-2.90 [F] | 2.12-2.57 [F] | 1.42-1.93 [F] | Un-rolls slowly: roll 36 to 16, pitch 21 to 11 by 1.77 [T] | Roll +3.9 at 1.55 [T] |
| Regrip | 2.87-2.93 [F] | 2.52-2.57 [F] | 1.93-1.97 [F] | Comes 9.5 cm forward to the hand, pitch back to 0 [T] | Pitch -2.4 at 1.9 [T] |
| Into the shoulder | from 2.90 [F] | from 2.57 [F] | 1.95-2.10 [F] | 9.5 to -0.6 cm in about 9 frames [T] | Pitch -0.4 at 2.0 [T] |
| Settle | to 3.60, dips left and down first [F] | to 2.82 [F] | to 2.38 [F] | Pitch -1.7, +1.0, -0.6 [T] | Pitch -0.5 at 2.15, 0 at 2.25 [T] |

- Start: Sandstorm's gun moves 67 ms (4 frames) before the hand opens, MW2019 on the same frame [F]. For us the hand leads by 30-70 ms, see section 5. The gun is ready before the hand: MW2019 passes rest height 67-83 ms before the new mag shows; Sandstorm starts to cant 400 ms and is in pose 100 ms before [F].
- Click: hand stops at 1.23-1.25 s, gun lowest at 1.22, roll lowest 50 ms later, rebound done 150 ms later [T]. For us: hold 0.15-0.36 s before it, rock back in 0.10-0.15 s, hold 0.15-0.30 s after it [F]. Hand path is a rounded U; the rock back covers 12.4 %H in 4 frames and overshoots 2% [T].

**Empty reload**, 3.3-4.0 s for us [E]. Our bolt pull is left-handed from under the gun, so MW2019 and the real trainer match us; MW4 and Sandstorm pull with the right hand.

| Phase | MW2019, 2.95 s [F] | Real trainer, 3.2 s (30 fps) [F] | MW4, 3.28 s [F] | Sandstorm, 5.1 s [F] | Gun reaction (MW2019, from rest) | Camera (MW2019) |
|---|---|---|---|---|---|---|
| Hand leaves, gun sags, rises | 0-0.62 [F] | 0-0.50 [F] | 0.05-0.18 [F] | 0.05-0.28 [F] | Pitch -3, roll +5 by 0.22, then pitch +18, roll +23 by 0.62 [T] | Use the tactical curve |
| Old mag out | 0.62-0.67 * [F] | 1.08-1.33 * [F] | 0.38-0.58 [F] | 0.73-0.87 [F] | Roll spikes to +38 for 2-3 frames [T] | |
| No hand on screen | - | 0.50-0.88 at the pouch [F] | 0.71-1.08 [F] | 0.87-1.65 [F] | Floats and cants up [F] | |
| New mag in, lug hooks | 0.90-1.12 [F] | 0.88-1.08, hooks 1.35 [F] | 1.11-1.31 [F] | 1.67-1.90 [F] | Yaw 0 to -9 to meet it [T] | |
| Press and hold | 1.12-1.30 [F] | - | 1.31-1.58 [F] | 1.90-2.27 [F] | Pitch +24, roll +28, yaw -9 [T] | |
| Rock back, click | 1.30-1.40 [F] | 1.35-1.65 [F] | 1.58-1.65 [F] | 2.27-2.45 [F] | 1.3 cm down, roll -5, springs back [T] | |
| Hold or tug | 1.40-1.55 [F] | 1.65-2.05 [F] | 1.65-1.83 [F] | 2.45-2.70 [F] | Roll about +25 [T] | |
| Hand to the bolt | 1.57-1.78 [F] | 2.05-2.40 [F] | 1.86-2.21 [F] | 2.72-3.40 [F] | Rolls 27 to 41 to show the bolt side [T] | Yaw climbs +1.2 to +5.3 deg from 1.5 to 2.05 [T] |
| Hook and brace | 1.80-1.95 [F] | - | 2.21-2.33 [F] | 3.40-3.58 [F] | Loads up first: pitch +23 to +28, yaw -7 to -12, roll 46 [T] | Pitch -3 [T] |
| Pull | 1.95-2.03 [F] | 2.40-2.58 [F] | 2.33-2.38 [F] | 3.60-3.70 [F] | Roll 10 more (to 55), pitch -4.6, about 1 cm down [T] | |
| Let go at the rear | 2.03-2.10 [F] | - | 2.38-2.46 [F] | - | Roll 55 to 42 in 3 frames [T] | |
| Slam | 2.10-2.13 [F] | - | 2.46-2.50 [F] | 3.70-3.78 [F] | 2-3 cm forward in 2 frames, roll +6 [T] | Roll swings 5 deg in 3 frames, gone in 0.1 s [T] |
| Return, hand regrips | 2.13-2.38 [F] | 2.58-3.02 [F] | 2.53-3.08 [F] | 3.78-4.85 [F] | Roll 48 to 14, pitch 22 to 2, 9.6 cm forward to the hand [T] | |
| Shoulder, settle | 2.38-2.95 [F] | 3.02-3.20 [F] | 3.08-3.28 [F] | 4.85-5.10 [F] | 9.6 to 0 cm by 2.55, -1.3 cm at 2.6; pitch -1.8, +0.9, -0.8 [T] | |

- `*` The new mag knocks the old one off. The owner rejected that: take the mag part from MW4 or Sandstorm.
- Trainer overlap: the hand leaves the fore-end at 0.30 s while the gun still tilts up until 0.35; the gun starts back at 2.65 s and the hand lands at 2.85 [F]. For us: hook hold 0.10-0.18 s, pull 0.10-0.13 s, slam 1-4 frames without ease [F].

**Curves to key** (MW2019, offset from rest; 1.80-2.15 of EMPTY is the left-hand bolt pull). Gun = `s: yaw/pitch/roll deg, x/y/z cm`, camera = `s: yaw/pitch/roll deg`, all [T]. Stretch the time by 1.3-1.5 for a heavier feel [E], camera at 40-50% strength [E]. Smooth tangents except at rip, click, pull and slam.

```text
RAISE     0.00:-40/-16/26,-0.3/-12/11 | 0.02:-30/-16/18,1/-8/10 | 0.03:-21/-15/12,1.7/-6/10 | 0.05:-14/-15/7,2.3/-5/9 | 0.07:-8/-14/1.4,2.8/-3/9 | 0.08:-6/-13/0.3,2.7/-2.5/8 | 0.10:-2.7/-10/-1.6,2.6/-1.5/7 | 0.13:-1/-5/-1.6,1.6/-0.6/4 | 0.17:-1.4/-0.4/-0.4,0.7/-0.4/1.1 | 0.20:-1.1/2/0,0.1/0/-0.8 | 0.23:0.2/1.3/-0.6,-0.4/0.3/-1.3 | 0.27:1/0.7/-3,-0.2/0.4/-1 | 0.35:0.1/0.8/1.2,-0.2/0/-0.5 | 0.40:0.4/0/-1.8,-0.4/0/-0.6 | 0.50:0.3/-0.8/1.2,-0.2/-0.1/-0.2 | 0.60: rest
HOLSTER   0.03:0/-0.7/-1,-0.1/0.2/0 | 0.07:-0.3/-1.6/-1.6,-0.1/0.4/0 | 0.10:-1.9/-2.4/2.3,0/0.3/0.7 | 0.15:-4/-2.5/5,-0.4/0.3/1.5 | 0.18:-7/-2.9/6,-1/-0.2/2.9 | 0.20:-10/-4/9,-1.2/-1.1/5 | 0.23:-15/-8/14,-2.1/-2.7/8 | 0.27:-21/-15/21,-5/-5/15 | 0.30:-28/-19/28,-8/-8/19, off screen by 0.42
TACTICAL  0.05:-0.5/-0.7/1,0.8/-0.2/0.3 | 0.10:-1.2/-2/2.6,1.9/-0.5/0.7 | 0.20:-2.3/-4/6,4/-0.9/1.3 | 0.30:-0.9/-0.5/4,5/-0.4/1.5 | 0.40:0.8/5/10,5/0.3/1.6 | 0.50:1.9/10/18,4/0.7/1.5 | 0.60:1.2/14/20,4/0.8/1.7 | 0.65:1.1/18/22,4/0.7/1.6 | 0.68:1.3/20/30,4/0.3/1.6 | 0.72:1.5/19/26,4/0.8/1.6 | 0.75:2.6/18/32,5/0.8/1.6 | 0.80:1.5/18/34,6/0.2/1.5 | 0.90:-5/22/36,6/-0.9/2 | 1.00:-10/24/36,5/-1.2/2.4 | 1.10:-10/24/37,5/-1.4/2.7 | 1.18:-10/26/36,5/-2.6/2.4 | 1.22:-10/25/35,5/-3/2.1
1.28:-7/22/31,6/-2.4/2 | 1.38:-7/22/36,5/-2.7/1.9 | 1.50:-6/17/33,7/-1.4/2.3 | 1.60:-4/14/24,7/-1/2.9 | 1.70:-2.8/12/18,6/-1.7/3 | 1.80:-1/9/17,4/-2.4/6 | 1.87:0.4/4/19,2.4/-2.6/8 | 1.90:0.7/1.3/14,0.3/-2.6/9 | 1.95:0.5/-0.3/8,-0.8/-2.4/9 | 2.00:0.6/-0.7/1.4,-0.3/-1/5 | 2.03:1.2/-1.5/-1.2,0/-0.4/2.7 | 2.07:0.9/-1.7/-0.7,0.1/-0.2/1.5 | 2.10:-0.4/-1.3/1.5,0.1/-0.1/-0.6 | 2.20:-0.2/0.9/2.1,0.1/-0.2/-0.5 | 2.35:-0.3/-0.6/1.5,0.2/-0.3/-0.1 | 2.40: rest
EMPTY     0.10:-0.9/-1.6/2.1,2.1/-0.3/-0.3 | 0.20:-1.7/-3/4,4/-0.6/0.8 | 0.40:0.5/3/7,4/0.7/1.4 | 0.50:1.3/9/16,3/0.9/1.4 | 0.60:1/18/23,3/0.6/1.2 | 0.65:1/21/38,4/0.1/1.5 | 0.70:1.7/20/28,4/0.6/1.4 | 0.80:0.9/18/35,5/0.5/1.9 | 1.00:-2.3/21/23,4/-0.4/1.3 | 1.10:-9/25/25,4/-0.6/1.9 | 1.20:-9/24/29,4/-0.9/2.1 | 1.35:-9/25/22,4/-2.2/1.5 | 1.40:-8/24/27,5/-2.1/1.7 | 1.50:-6/21/25,4/-1.3/1.2 | 1.60:-6/24/27,3/-1.2/1.8 | 1.70:-4/22/37,3/-1.6/2.5 | 1.80:-7/23/41,3/-2.1/3 | 1.90:-10/27/45,3/-2.8/4
1.97:-12/28/46,3/-2.9/4 | 2.00:-12/26/50,3/-2.8/2.8 | 2.03:-10/24/55,3/-4/3 | 2.05:-9/22/47,2.4/-4/2.1 | 2.08:-10/24/42,2.5/-4/2 | 2.12:-12/22/48,4/-4/5 | 2.15:-9/19/44,3/-4/7 | 2.20:-7/14/35,2.2/-4/7 | 2.30:-6/5/20,1.5/-2.9/9 | 2.40:-3/-0.8/5,-0.7/-2.2/9 | 2.45:-0.4/-0.5/2,-0.4/-0.9/6 | 2.50:1.3/-1/0.3,-0.3/0/2.5 | 2.55:0.8/-1.8/-1.1,-0.2/0.2/0.1 | 2.60:0/-0.7/0.1,-0.1/0.3/-0.9 | 2.70:0.1/0.9/0.8,0/0.2/-0.7 | 2.80:0.3/-0.4/0,0/0.2/-0.6 | 3.00: rest
CAMERA, tactical  0.1:-0.9/-0.5/0.3 | 0.2:-1.5/-0.9/0.6 | 0.4:-0.7/-2.2/-0.3 | 0.5:0.3/-2.9/-1.2 | 0.6:1.2/-3.6/-2.1 | 0.7:0.5/-4.1/-1.3 | 0.8:-1.6/-4.8/0.9 | 0.9:-0.6/-5/0.5 | 1.0:1/-5/-0.5 | 1.1:1.4/-4.6/-0.8 | 1.3:0.2/-3.9/-0.3 | 1.4:-0.1/-3.4/0.3 | 1.5:-1.2/-3.5/3.1 | 1.55:-1.5/-3.6/3.9 | 1.7:-1/-3.7/2.2 | 1.8:-0.4/-3.7/0.3 | 1.9:-0.1/-2.4/-0.4 | 2.0:0/-0.4/0 | 2.1:0/-0.3/-0.5 | 2.15:-0.1/-0.5/0.3 | 2.25:0/0/-0.6
SHOT per frame, depth cm: -6.5, -6.8, -6.8, -5.9, -5.5, -5.3, -4.2, -4.0, -3.4, -2.3, -1.5, -1.0, -0.7, -0.4, -0.2, 0 | pitch deg: 1.0, 0.5, 0.4, 0.6, 1.5, 2.0, 2.7, 0.8, 0.4, 0.3, 0.2, -0.1, -0.5, -0.3, -0.1, 0
```

### 3.2 USP Compact
| Action | t (s) | Gun | Who leads, who lags | Camera |
|---|---|---|---|---|
| Draw (BO6 GS45, 0.30 s [T]) | 0-0.05 | Enters muzzle-down and turned in: pitch -11, yaw 17 left, rolled 10 clockwise [T] | Both hands already on [F] | At most 0.3 %H and 0.4 deg roll [T] |
| | 0.05-0.117 | Up to rest height [T] | Height first, then sideways and pitch together [T] | |
| | 0.117-0.17 | Overshoot +2.0 %H, pitch +1.7 at 0.15 [T] | | |
| | 0.20-0.30 | -0.7 %H, rolled 2.2 counter-clockwise, then rest [T] | Yaw and roll finish after pitch [T] | |
| Holster (MW2019 1911, 0.14 s [T]) | 0-0.042 | 18 mm right, pitch -4 [T] | Left hand lets go now [F] | At most 0.3 %H [T] |
| | 0.042-0.075 | 60 mm right, pitch -16, rolled 9 counter-clockwise [T] | Sideways leads | |
| | 0.075-0.14 | Muzzle dives to -32, 81 mm right, only 12 mm down at 0.108, then drops out [T] | Pitch second, height last [T] | |
| Idle (TF2 pistol) | loop | 0.25-0.40 %H side, 0.20-0.37 up-down, 0.34-0.62 deg roll [T] | | |
| Shot (real .45 USP, 12 shots, 0.75 s [T]) | 0-0.05 | +25 deg [T]; slide back on frame 1-2, shut by frame 3-4 [F] | Muzzle peaks first, at 50 ms [T] | CS2: 1.8 %H on frame 1, 0.25 left at 0.15 [T] |
| | 0.05-0.133 | Falls to about 0 [T] | Hand peaks at 83 ms with 23% of the muzzle's rise [T] | BO6: 2.0 %H at 0.12-0.15, back at 0.38 [T] |
| | 0.133-0.20 | Rebounds to +6 [T] | Second hand hump at 200 ms [T] | MW2019: 0.4 %H plus 0.5-0.9 deg roll shake [T] |
| | 0.20-0.75 | +2.6 at 0.25, then sinks slowly from +2 [T] | Hand home after about 500 ms [T] | |
| Second quick shot | 0.233-0.267 later [T] | 72-84% of the first kick, use 0.77 [T] | | Only the camera climbs: up to 3.0 %H in 6 shots [T] |

- Move three things per shot: pitch, the whole gun toward the eye (11-28% of its distance, peak at 50-80 ms, under 10% by 100 ms), then a small lift that peaks about 67 ms after the pitch [T]. MW2019 hand: 3.3 %H up at 67-83 ms, 2.1 %H below rest at 150 ms, still 1.8 low at 217 ms [T]. A suppressor does not shrink the kick: 14.7 against 13.9 %H (BO6) [F].

**Reload.** Ours is the empty column in both cases. The tactical columns pull the old mag by hand, so take only the insert from them.

| Phase | MW2019 1911 empty, 1.77 s [F] | RoN USP empty, 1.67 s [F] | MW2019 1911 tactical, 1.68 s [F] | RoN USP tactical, 2.20 s [F] | Gun reaction | Camera (MW2019) |
|---|---|---|---|---|---|---|
| Left hand leaves | at 0.067 [F] | 0.03-0.08 [F] | at 0.083 [F] | 0.03-0.07 [F] | MW2019 muzzle first dips 2 %W left [T] | Roll starts at 0.033 [T] |
| Raise and twist | 0.067-0.333 [F] | 0.08-0.38 [F] | 0.083-0.317 [F] | 0.07-0.33 [F] | One 70-75 deg turn about the wrist. Camera-space pose: MW2019 pitch 40, yaw 42 left, 19 clockwise; RoN tactical 45, 25, 44; grip moves little [T] | Roll 2.8-2.9 deg at 0.13-0.20, back past level by 0.7 [T] |
| Old mag leaves | 0.30-0.40 falls [F] | 0.27-0.38 thrown [F] | 0.50-0.65 pulled [F] | 0.77-0.93 pulled [F] | Falling: gun still arriving. Pulled: gun jumps up about 10 %H in 0.15 s [F] | 1.3 %H when pulled [T] |
| Live hold, hand at the pouch | 0.38-0.67 [F] | 0.38-0.63 [F] | 0.65-0.75 [F] | 0.33-0.57 [F] | Muzzle drifts 2.8 %W right, 1.9 %H down, rear 7 %H up in 0.28 s [T] | Drifts 1.2 %H [T] |
| New mag to the well | 0.67-0.70 [F] | 0.63-0.77 [F] | 0.75-0.85 [F] | 1.00-1.17 [F] | Slow index | |
| Push | 0.70-0.87 [F] | 0.77-0.88 [F] | 0.85-1.02 [F] | 1.17-1.27 [F] | Steady | |
| Dip and slam | 0.90-0.95 [F] | 0.90-0.93 [F] | 1.02-1.10 [F] | 1.27-1.33 [F] | Rear dips 9.1 %H (empty) or 8.3 %W (tactical) in 67 ms, then the muzzle is knocked up 3.7 %H in 33-50 ms [T] | -3.0 %H (empty); -2.25, then +2.1 67 ms later (tactical) [T] |
| Hand opens, leaves | 0.97-1.07 [F] | - | 1.10-1.23 [F] | 1.37-1.57 [F] | Settles | |
| Thumb to the slide stop | 1.07-1.27 [F] | 0.97-1.25 [F] | - | - | Rolls toward the thumb | |
| Slide shuts | 1.27-1.283 [F] | 1.28-1.30 [F] | - | - | Muzzle whips 18 deg on screen and 8.2 %H up in 2 frames, back in 2, calm by 100 ms [T] | BO6: 3.1 %W, 2.3 %H, 2.7 deg roll within 17-83 ms [T] |
| Back to aim | 1.43-1.65 [F] | 1.30-1.47 [F] | 1.23-1.48 [F] | 1.60-2.03 [F] | Lands below rest: 1.5 %H (empty), 2.2 (tactical) [T] | Roll 0.85 deg at 1.35 [T] |
| Settle | 1.65-1.77 [F] | 1.47-1.67 [F] | 1.48-1.68 [F] | 2.03-2.20 [F] | 3.4 Hz, damping 0.53, then 0.1-0.2 %H drift [T] | |

- Order at the start (MW2019): muzzle 0, gun rear 17-33 ms, camera roll 33, left hand 83, camera roll peak 217, gun in pose 317 [T]. The left hand regrips before the gun is home: 1.50 s against 1.68 (MW2019 tactical), 2.00 against 2.20 (RoN) [F].
- Seat to slide release 0.32-0.37 s reads well; real shooters need 0.04-0.08 [F]. Real slide-lock reloads: 1.63 and 1.71 s shot to shot [F].
- Dropped mag: 0.15-0.18 s from moving to free of the grip [F]. Fall at 57-59 studs/s2 [E], not at workspace gravity.

### 3.3 Desert Eagle
Weight = recoil size and settle time. In the same game, heavy and light pistols draw equally fast, and the heavy reload is only about 10% longer (Sandstorm 20-27%) [F]. Holster and reload camera were not measured: use the USP rows, with a jolt on the slap and on the slide.

| Action | t (s) | Gun | Who leads, who lags | Camera |
|---|---|---|---|---|
| Draw (MWII .50 GS, 0.40 s [T]) | 0-0.217 | From 13.5 %H low and 18 %W right to 0.8 %H below rest; starts 35% larger, moves away; never passes rest [T] | | Not measured, use the USP's |
| | 0.217-0.40 | Sags: stays 0.6 %H low until 0.30, then lifts; roll -3.3, then +0.7 deg [T] | Roll lags height | |
| Idle (MW2019, MWII) | under 1 s seen | 0.18 %W x 0.20 %H in 0.6 s; 0.28 %W x 0.53 %H and 0.22 deg in 0.9 s [T] | | |

**Shot.** Two-step return: spike, quick drop, hold, slower fall, tiny dip.

| Step | MW2019 .50 GS (60 fps) | Real .357, 8 shots (30 fps) | Real .50 AE (300 fps) | What else happens (MW2019) |
|---|---|---|---|---|
| Spike | +28 deg at 0.034 [T] | +25 at 0.07 [T] | +40.8 with hands at 0.063 [T] | 47% closer to the eye at 0.034, yaw 5.6 left [T]; slide open 2 frames, shut at 0.083-0.10 [F] |
| Drop | +12 at 0.067 [T] | 17 at 0.10, 7.9 at 0.13 [T] | 30.6 at 0.097, 14 at 0.137 [T] | Roll 10-13 clockwise at 0.067-0.10 [T]; hands peak +12.5 %H at 0.083, 50-65 ms after the muzzle [F] |
| Hold or second bump | 12, 15, 13.4 at 0.083, 0.117, 0.15 [T] | 3.8 at 0.20, 5.7 at 0.23-0.27 [T] | 12.8 at 0.157, 17.3 at 0.24 [T] | 31, 22, 15, 13% closer at 0.067, 0.083, 0.117, 0.15 [T]; real arms are highest 180 ms after the muzzle peak [T] |
| Fall | Rest at 0.28-0.30 [T] | 1.7 at 0.33 [T] | 4.8 at 0.30, 0 at 0.335 [T] | Size normal at 0.22 [T] |
| Dip, still | 0.3 %H low at 0.37, still at 0.45 [T] | 0.9 at 0.40, 0 at 0.50 [T] | -1.2 at 0.40 [T] | Roll -0.9 at 0.37 [T] |

- Camera (MW2019): first beat 2.4 %H with the view dipping, then 1.7, 1.0, 0.4 at 0.083 s spacing, roll +1.4 then -0.7 deg, over at 0.28 s [T]. MWII: 1.6 %H, roll +1.8 then -1.5, over at 0.30 [T]. Real arms: hand 28-32 mm back at once and 35 mm up at 0.13-0.16 s, back on the line at 0.33-0.36, then 5-7 mm below it (.357) [T].

**Reload** (MW2019 .50 GS). Follow the empty column for both. The weight cues (pop up, sag, pause) were measured in the tactical one: keep them.

| Phase | Tactical, 1.83 s [F] | Empty, 2.02 s [F] | Gun reaction | Leads and lags |
|---|---|---|---|---|
| Tilt | 0-0.23 [F] | 0-0.15 [F] | Left side to the eye, barrel 43 deg up on screen [F] | |
| Old mag leaves | 0.62-0.72 pulled [F] | 0.15-0.28 flicked out, held to 0.50 [F] | Gets lighter: muzzle up about 7 %H in 0.1 s, rear only 2.9 [T] | Muzzle leads the rear |
| Hold | 0.23-0.43 [F] | 0.50-0.65 back to pose [F] | Drifts under 1 %H [T] | |
| New mag comes up | 0.43-0.62 [F] | 0.72-0.88 [F] | | Left hand from below |
| New mag half in | 0.80-0.93 [F] | - | Gets heavier: muzzle sags about 5 %H, 4.7 %W left, 6% smaller [T] | |
| Pause | 0.93-1.12 [F] | 0.88 on, short [F] | 0.18 s almost still [T] | |
| Palm slap | 1.12-1.23 [F] | to 1.15 [F] | Swings 9-10 deg clockwise in 0.1 s, muzzle 4.7 %H and 3-5 %W [T] | Hand first |
| After the slap | 1.23-1.37 [F] | 1.18-1.32 hand reaches over the slide [F] | Roll decays about 3 deg [T] | |
| Slide pull | - | 1.32-1.52 [F] | Hand and gun move together | 0.2 s of effort [F] |
| Slide shuts | - | 1.52-1.62, shut in 2-3 frames [F] | Jumps 5.5 %H above rest, rolled 20 deg [T] | |
| Swing back | 1.37-1.58 [F] | 1.62-1.77 [F] | Roll 20 to 1 deg in 0.15 s [T] | High and left first |
| Weight drop, settle | 1.58-1.83 [F] | 1.77-2.02 [F] | Sinks 4.6 %H below rest at 1.83, creeps up in about 0.2 s [T] | Left hand returns from below |

### 3.4 Remington 870
| Action | t (s) | Gun | Who leads, who lags | Camera |
|---|---|---|---|---|
| Draw (Tarkov M870, 0.483 s [T]) | 0-0.183 | Muzzle climbs from 99.6 to 57.3% of screen height, mostly 3-7 %H per frame [T] | Height first | Not measured |
| | 0.183-0.483 | 1.3 %W right and barrel tilted about 17 deg past rest by 0.25, dips 3.4 %H below rest by 0.333, rises to rest without a second bounce [T] | Tilt overshoots after the height arrives [T] | |
| Holster (Tarkov M870, 0.15 s [T]) | 0-0.15 | Below rest per frame: 0.4, 1.1, 2.6, 7.6, 11.3, 16, 29, 37 %H, and 8 %W left [T] | | |
| Idle | - | Not measured: use the MW2019 rifle idle of 3.1 | | |
| Shot (MW2019 680, 4 shots [T]) | 0-0.017 | Kick: rear sight up 6.7, then 14 %H; muzzle up 20 %H [F] | | Roll swings 3-5 deg within 0.05 s, back 2.6-3.5 by 0.07-0.18, side random per shot [T] |
| | 0.033-0.067 | Whip: stock end drops, rear sight 31 %H down in one frame, muzzle stays 10-17 %H up [F] | Flash is brightest at 50 ms [F] | 8.6-9.1 %H up at 0.083 [T] |
| | 0.083-0.20 | Shake: barrel line on screen 13 deg at rest, then 47, 68 (at 0.117), 39, 36 [F] | | Peak 10.8-11.5 %H at 0.133-0.183 [T] |
| | 0.217-0.333 | Hangs 17-18 %H up, steady within 1 %H [T] | | About half at 0.267 [T] |
| | 0.333-0.50 | Falls from 18 to 5 %H above rest [T] | | 1 %H or less at 0.5 [T] |
| Pump (MW2019 680 [T]) | 0.45-0.542 | Back: hand travel per frame 4, 13, 22, 22, 21, 17% [T] | Hand starts 450 ms after the shot while the gun still falls [T] | Pitch dip up to 0.5-1.2 %H [T] |
| | 0.533-0.60 | Rear stop: gun 11-21% bigger, 1.9-3.2 %W right, 3.6-6.4 %H down, back in 2 frames [T] | Gun answers the hand after 0-67 ms (all games) [T]; hull shows 33-50 ms after the stop [F] | Roll -0.1 to -0.8 deg [T] |
| | 0.542-0.642 | Held back 0.10 s, still drifting [T] | | |
| | 0.642-0.708 | Forward: first 2-7% further back, then 17, 32, 31, 18% per frame [T] | Wind-up lasts 33 ms [T] | Roll +0.4 to +1.1 before the push [T] |
| | 0.708-0.767 | Front stop: 3.7-4.0 %W left, 1-6% smaller, drops 2.7-3.0 %H three frames later [T] | Hand bounces back 11-28% of the stroke in 33 ms [T] | Roll -0.2 to -0.95 [T] |
| | 0.767-1.00 | Rises about 3 %H back to rest [T] | | |

- Ranges over 7 games: shot to pump 0.35-0.45 s (Tarkov 0.02), back 0.05-0.117, held 0.10-0.23, forward 0.067-0.13 s [T]. Real 870 in first person: pump starts at 0.48-0.50 s, back 0.10, held 0.13, forward 0.10 ending about 10% past rest, on aim at 1.1 s [F]. Real forend travel is 76 mm [Q].

**Shell loop.** t = 0 is the first frame the shell is visible.

| Phase | MW2019, 0.767 s [T] | Sandstorm, 0.95 s [T] | Real M3, 2.15-2.3 s [F] (0 = hand drops to the belt) | Gun reaction | Camera (MW2019) |
|---|---|---|---|---|---|
| Hand and shell rise | 0-0.067 [T] | 0-0.02 [T] | 0.95-1.23 [F] | Hand brakes hard: 20, 6.5, 5.5, 2 %H per frame [T]. Sandstorm gun dips 1.2 %H, starting 100 ms before the shell [T] | |
| Line up in the port | 0.067-0.167 [T] | 0.02-0.233 [T] | 1.23-1.55 [F] | Shell moves under 1.5 %H per frame [T] | |
| Push | 0.167-0.267 [T] | 0.233-0.417 [T] | 1.55-2.20 [F] | MW2019 rear dips 4.5-4.6 %H; Sandstorm lifts the receiver 8.4 %H, roll -10 deg at 0.32 [T] | Dips 1.9-2.05 %H at 0.25-0.30 on the same frame as the gun; roll +1.2 to +1.4, then -2.4 to -2.7 four frames later [T] |
| Thumb stays in | 0.267-0.383 [T] | - | - | Snaps 1.4-1.7 %H above rest, then 2.6 below, still 0.3 s after the push [T] | Roll about -0.1 after 0.08 s more [T] |
| Hand pulls back | 0.383-0.467 [T] | 0.417-0.65 [T] | 2.20-2.25 [F] | Sandstorm gun falls back to rest, roll to +1 deg [T] | Roll -0.96 as the hand leaves [T] |
| Hand drops out | 0.467-0.55 [T] | from 0.52 [T] | 0-0.25 [F] | | |
| Off screen | 0.55-0.767, 30% [F] | to 0.95, 45% [F] | 0.25-0.95 at the belt [F] | Drifts, under 1 %H [T] | |

**Into and out of the loop** (MW2019 680, times [F]; t = 0 is the hand opening, then the last shell in view).

| Part | t (s) | What moves | Leads and lags |
|---|---|---|---|
| In | 0-0.183 | Hand opens and falls out bottom left by 0.117; gun rolls to the loading pose, 7 %W right and 9 %H lower [F] | Gun 33 ms after the hand [F] |
| In | 0.183-0.35 | Goes 3 %H and 8 deg past the pose, settles [F] | First shell in view at 0.383-0.40 [F] |
| Out | 0-0.65 | Last shell pushed until 0.50, hand flies straight to the forend [F] | Gun rolls toward the hand at the same time [F] |
| Out | 0.667-1.067 | Gun turns to show the port until 0.833, rack back to 0.933, held to 1.00, forward to 1.067 [F] | Hand already grips; hull out at 0.95 [F] |
| Out | 1.067-1.40 | Rolls back to the hip by 1.267, settles [F] | |

### 3.5 Mini Uzi, one hand
| Action | t (s) | Gun | Who leads, who lags | Camera |
|---|---|---|---|---|
| Draw (BO1 MAC-11, one hand, 0.53 s [T]) | 0-0.23 | Comes in from the right edge, up to about 3 %H above rest, roll -14 deg [T] | | |
| | 0.23-0.35 | Sweeps 17 %H left onto the hold, un-rolls [T] | Height first, then sideways and roll [T] | |
| | 0.35-0.53 | 2.4 %H too far left, 3.6 %H low, roll +3; inside 0.3 %H at the end [T] | | |
| Holster (MW3 Stinger, 0.13 s [T]) | 0-0.13 | Per frame 0.4, 1.8, 3.9, 7.1, 11.8, 19.4, 31.5 %H down and right [T] | | |
| Idle (Deathloop, one hand) | 3.1 loop [T] | 1.28-1.40 %H up-down, 0.25 side, 0.9-1.4 deg [T] | Other arm 200-300 ms behind [T] | |
| Shot (BO1 MAC-11, 955 rpm [T]) | 0-0.011 | Gun and hand turn 2.4-3.3 deg together, hand 1.2 %H up [T] | Wrist lag under 11 ms [T]. Real forearm 90-185 ms behind the barrel [T] | First shots 1.0-2.3 %H each [T] |
| | 0.011-0.055 | Under 10% of the turn left at 0.022; height sinks back almost in a line [T] | Rotation comes home before height; next shot at 63 ms [T] | |
| Burst (real Mini Uzi, one arm, 60 fps [T]) | 0-0.12 | Climbs 5 deg [T] | | Deathloop: 4.7 %H up in 0.53 s, then holds +/-0.4 %H [T] |
| | 0.12-1.2 | Flat at +4.4 to +5.0 deg, gun 16 mm back [T] | Forearm 12 mm up by 0.65 s [T] | |
| After the last shot (Deathloop [T]) | 0-0.35 | 52% home at 0.065 s, 80% at 0.15, 89% at 0.25, 95% at 0.35, no overshoot [T] | Gun fast, tail slow | 0 at 0.25 s [T] |

- Per-shot size varies: 27-33% standard deviation, so multiply by 0.7-1.3 (MW3); first shot 1.5-2x the average (Deathloop) [T]. Under the kicks lies a slow wander of 1.8 x 1.7 %H and 1.2 deg p-p in 3 s (Sombra) [T].

**Reload, tactical = empty** (no knob). BO1 is the one-handed match; MW3 and Siege are held with two hands and give the reaction sizes.

| Phase | BO1 MAC-11, 1.97 s [F] | MW3 Swarm, 2.22 s [T] | Siege SMG-12, 1.82 s [F] | Gun reaction | Camera (BO1; MW3) |
|---|---|---|---|---|---|
| Raise and roll | 0-0.20 [F] | 0-0.32 [T] | 0-0.23 [F] | BO1 about 10 %H up, rolled 45 deg on screen [F]. MW3 10, 50, 90% of the way at 0.05, 0.15, 0.27 [T] | |
| Left hand in, touches | 0.13-0.22 [F] | 0.25 [F] | 0.17 [F] | Touch comes 60-100 ms before the raise ends [F] | |
| Grip and catch | 0.22-0.33 [F] | 0.32-0.45 [T] | 0.23-0.37 [F] | Sinks 3.5 %H while the hand closes (MW3) [T] | 7.6 %H up at 0.35 [T] |
| Pull | 0.33-0.43 [F] | 0.43-0.52 [T] | 0.37-0.47 [F] | Dragged toward the hand: MW3 7.3 %H down; Siege 10.3 %H left, 5.0 down, 12.5 deg in 0.083 s [T] | 10.4 %H sideways, roll +4.3 deg [T] |
| Rebound | 0.43-0.80 [F] | 0.52-0.78 [T] | within 0.22 of the pull [T] | Flies past the start: MW3 14 %H up in 0.27 s; Siege 5 %H, 10 deg [T] | |
| Float, no left hand | 0.80-1.10 [F] | 0.53-1.20 [T] | 0.50-0.92 [F] | Never still: MW3 sinks 17 %H from 0.80 to 1.28 [T] | 10.3 %H up at 1.1 [T] |
| Tip the well to the hand | 1.10-1.30 [F] | - | - | BO1 rolls about 100 deg on screen [F]; keep ours small | |
| New mag to the well | 1.30-1.40 [F] | 1.20-1.30 [T] | 0.93-1.13 [F] | | |
| Slow slide | 1.40-1.53 [F] | 1.30-1.45 [T] | 1.13-1.37 [F] | Gives first: Siege 2.5 %H left, 2.9 down, 8.4 deg over 0.12 s [T] | |
| Push home | 1.53-1.67 [F] | 1.45-1.58 [T] | 1.37-1.50 [F] | Then jumps: Siege 6.3 %H right, 4.4 up, 17.5 deg in 0.117 s; MW3 is shoved 11 %H left in 0.12 s, back in 0.17 [T] | 7.2 %H; MW3 up to 5.3, 20-50 ms after the gun [T] |
| Palm stays | - | 1.58-1.72 [T] | 1.50-1.53 [F] | Comes back 10 %H (MW3) [T] | |
| Hand leaves, gun returns | 1.67-1.90 [F] | 1.73-2.05 [T] | 1.53-1.70 [F] | Gun starts 0-50 ms after the hand lets go [F]; ends 3.5 %H below rest after 27.5 %H of travel (MW3) [T] | |
| Settle | 1.90-1.97 [F] | 2.05-2.22 [T] | 1.70-1.82 [F] | Up to rest in 0.17 s (MW3) [T] | 0 at 1.95 [T] |

- Real Mini Uzi, relaxed: 4.05 s in total, slide into the grip 1.50-2.25, palm push 2.25-2.40 with a small bump up [F]. BO1 with a knob pull takes 2.62 s [F]; not for us.

## 4. Formulas
Luau, frame-rate safe, constants from tech and human [E]. `arena/guns/GunMotion.lua` already has spring, push, reach, at/path (kinds "rest", "hit"), blend, glide, kick, head, life, draw and fall: extend those first. Its spring treats every damping of 1 or more as exactly 1.

```lua
local exp, sin, cos, sqrt, noise, clamp = math.exp, math.sin, math.cos, math.sqrt, math.noise, math.clamp
-- MINIMUM JERK, u = t/T in 0..1. Peak speed 1.875 x the mean at half time; 10-90 % of the way in 51 % of the time.
local function minJerk(u) return u*u*u*(10 + u*(6*u - 15)) end
-- Human reach with an early peak: k 0.8, 0.7, 0.65 puts the peak speed at 39, 31, 27 % of the time.
local function reach(u, k) return minJerk(u^k) end
-- Insertion: 90 % of the way in the first 62 % of the time, then homing (peak speed at 31 %).
local function insert(u) return 0.9*minJerk(clamp(u/0.62, 0, 1)) + 0.1*minJerk(clamp((u - 0.5)/0.5, 0, 1)) end
-- KEYS WITHOUT STOPS (cubic Hermite): h = t1 - t0, s = (t - t0)/h, slope m[i] = (p[i+1] - p[i-1])/(t[i+1] - t[i-1]).
-- Final rest: slope 0. Contact: keep the arriving slope, leave with 0.
local function hermite(p0, m0, p1, m1, h, s)
	return (2*s^3 - 3*s^2 + 1)*p0 + (s^3 - 2*s^2 + s)*h*m0 + (3*s^2 - 2*s^3)*p1 + (s^3 - s^2)*h*m1
end
-- DAMPED SPRING, exact for any dt. x = offset from the goal, v = speed, w = 2*pi*Hz (rad/s), z = damping ratio.
local function spring(x, v, w, z, dt)
	if z == 1 then
		local q = exp(-w*dt)
		return (x*(1 + w*dt) + v*dt)*q, (v*(1 - w*dt) - x*w*w*dt)*q
	elseif z < 1 then
		local c = sqrt(1 - z*z)
		local q, i, s = exp(-z*w*dt), cos(w*c*dt), sin(w*c*dt)/c
		return (x*(i + z*s) + v*s/w)*q, (v*(i - z*s) - x*w*s)*q
	end
	local r = sqrt(z*z - 1) -- z > 1: only the slow layer of the two real USP fits
	local a, b = w*(r - z), -w*(r + z)
	local ea, eb = (v - b*x)/(a - b)*exp(a*dt), (a*x - v)/(a - b)*exp(b*dt)
	return ea + eb, a*ea + b*eb
end
-- Kick by position (AK depth, slide): set x to the full kick on the shot frame. Kick by speed (pitch, contacts, camera):
-- v = v + peak*w/peakShare(z), never times dt; it peaks about 0.2/Hz s later.
local function peakShare(z) return z < 1 and exp(-z/sqrt(1 - z*z)*math.acos(z)) or exp(-1) end
-- INERTIALIZATION on a clip change or interrupt, from the pose DRAWN last: off = lastOutput - newPose, offV = lastSpeed - newSpeed.
-- Every frame after that: output = newPose + off. halfLife 0.1 s. Takes numbers or Vector3 (rotation as axis*angle).
local function melt(off, offV, halfLife, dt)
	local y = 1.386/halfLife
	local j, e = offV + off*y, exp(-y*dt)
	return (off + j*dt)*e, (offV - j*(y*dt))*e
end
-- Fixed end time t1, no overshoot, for a hand that must meet the gun. x0 = LENGTH of the jump, never x, y, z one by one.
local function meltFixed(x0, v0, t1, t)
	if x0 < 0 then return -meltFixed(-x0, -v0, t1, t) end
	v0 = math.min(v0, 0)
	if v0 < 0 then t1 = math.min(t1, -5*x0/v0) end
	if t >= t1 then return 0 end
	local a0 = math.max(0, (-8*v0*t1 - 20*x0)/t1^2)
	local A = -(a0*t1^2 + 6*v0*t1 + 12*x0)/(2*t1^5)
	local B = (3*a0*t1^2 + 16*v0*t1 + 30*x0)/(2*t1^4)
	local C = -(3*a0*t1^2 + 12*v0*t1 + 20*x0)/(2*t1^3)
	return A*t^5 + B*t^4 + C*t^3 + a0/2*t^2 + v0*t + x0
end
-- NOISE: a seed with a fraction (whole numbers give flat, dead stretches), other rates per axis, scaled to the p-p sizes of section 2.
local function drift(t, seed, slowHz, fastHz, share) return noise(t*slowHz, seed) + share*noise(t*fastHz, seed + 1) end
-- Drop-in idle from CoD4: 0.30 deg * sin(w*t), w = 1.0 pitch, 0.7 yaw, 0.5 roll rad/s [Q]. Fade idle by 1 - clamp(speed/limit, 0, 1).
-- SHAKE: trauma rises by 0.2 or 0.5 per event and falls linearly; rotation only [Q].
local function shake(trauma, maxAngle, t, hz, seed) return maxAngle*trauma^2*noise(t*hz, seed) end
-- BOB: phase = phase + dt*pi*stepsPerSecond; never reset it, fade the size. side, up = half the p-p size. Lowest at the side ends.
local function bob(phase, side, up) return side*sin(phase), up*cos(2*phase) end
-- TURN LAG goal in %H from deg/s (turn of this frame / dt); follow it with spring w = 12, z = 0.7.
local function lagGoal(degPerSec) return -4.5*math.tanh(1.3*degPerSec/100/4.5) end
-- Follow without frame-rate error: x = x + (goal - x)*(1 - exp(-rate*dt)). Insert time (Fitts): 0.022 + 0.086*log2(2*distance/clearance) s.
```

**Picking a damping** [E]: at z = 0.2, 0.3, 0.4, 0.5, 0.7, 1.0 a step overshoots 53, 37, 25, 16, 4.6, 0% and is within 5% after 2.2, 1.6, 1.2, 0.84, 0.46, 0.76 s divided by Hz. `peakShare` is 0.76 at 0.2, 0.60 at 0.4, 0.55 at 0.5, 0.46 at 0.7, 0.37 at 1.

**Two-spring recoil.** On each shot, after the delay: `fast.v += k*v0fast`, `slow.v += k*v0slow`, pitch = fast.x + slow.x, k = approved peak / peak of the fit.

| Fitted to | Fast: v0 deg/s, w rad/s, z | Slow: v0, w, z | Delay | Error (rms) |
|---|---|---|---|---|
| Real .45 USP, suppressed [T] | 1580, 40.2, 0.46 | 84, 6.6, 1.06 | 14 ms | 1.0 deg |
| Real USP Compact 9 mm [T] | 1433, 57.1, 0.47 | 74, 7.2, 1.36 | 4 ms | 0.5 deg |
| MW2019 1911 [T] | 968, 45.3, 0.21 | 441, 24.4, 0.50 | 16 ms | 0.9 deg |
| BO6 GS45 [T] | 1878, 48.8, 0.37 | 329, 15.1, 0.54 | 26 ms | 1.1 deg |
| CS2 USP-S [T] | 312, 120, 0.36 | 337, 19.1, 0.65 | 10 ms | 0.4 deg |

- More fits, written as `A*exp(-z*w*t)*sin(w*sqrt(1-z*z)*t)`, so v0 = A*w*sqrt(1-z*z) [E]: real .357 Deagle pitch 33.5 deg, 5.7 Hz, 0.37 plus 38 deg, 1.8 Hz, 0.80; its hand height 1.75 Hz, 0.51, peak 35 mm; 12 gauge pitch 0.72-0.78 Hz, 0.82-1.0; shouldered AK push 0.63-0.87 Hz, 0.42-0.77. No start delay is given: without one the .357 fit runs ahead of its own curve, so line it up with the table in 3.3.
- Targets, deg per 60 fps frame. Real .45 USP: 0, 5.6, 19.1, 25.1, 21.1, 10.2, 5.8, 1.0, 0.2, 1.7, 3.9, 5.6, 6.2, 5.1, 3.7, 2.6 [T]. MW2019 1911: 0, 2.3, 17.9, -, 21.9, 10.4, 1.0, -3.7, -2.0, -0.1, 1.4, 2.3, 1.3, 1.0 [T].

**Order per frame** [Q]: 1 game camera, 2 camera track + camera recoil + shake, 3 gun hold or clip, 4 inertialization and pose offsets, 5 idle, bob, turn lag, landing, 6 recoil and contact pushes, 7 arms last, hands reaching for the gun. Run at `RenderPriority.Camera + 1`. Fire each contact once even if a long frame jumps over it, clamp stacked kicks, and never move the aim ray with step 2. Show the first change on the input frame: start a clip at its frame 2 or 3.

## 5. Conflicts and gaps
### Where reports disagree
| Topic | What they say | Use | Why |
|---|---|---|---|
| How fast a kick starts | tech: everything at full in 1 frame [T]. deagle: give the pitch about 3 frames [E] | Depth, slide and flash on frame 1; pitch by speed, peaking at 0.05 s on pistols and 0.117 s on the AKM [T] | tech measured depth. The 3D solve of the same MW2019 clip shows the pitch peak 6 frames later [T]; a real .45 USP needs 0.05 s, a real .50 0.05-0.065 [T] |
| USP kick curve | Real .45 USP +25 deg [T]; real USP Compact 9 mm +16.3 [T]; expert 9 mm +11-13 [T]; CS2 8.3 [T] | Shape of the .45 USP, size as approved | 60 fps in real time over 12 shots. The clock of the Compact clip is an assumption (120 fps) [E] |
| Deagle against USP | deagle: 3-4x the muzzle rise [F]. pistol: a real .45 USP already reaches +25 deg [T] | Keep the approved peaks; show weight with 1.7-2.5x the settle time [F] and the two-step return | The peaks are the owner's; settle time is the part all sources share |
| Height of the Deagle hold | MW2019 12-15 deg until 0.15 s [T]; real .357 drops to 3.8, bumps to 5.7 [T]; real .50 12.8, then 17.3 [T] | MW2019 .50 GS | 60 fps against 30 fps for the .357, and it is already sized for a screen |
| Same kick or random kick | tech, shotgun: gun curve repeats, only the camera shake changes [T]. smg: size varies 27-33% [T] | Single shots: fixed gun curve, random camera roll side. Full auto: size x 0.7-1.3 [T] | Each was tracked in its own fire mode |
| Fast shots | pistol: do not stack pitch. deagle: add to the current pose. tech: clamp the sum | All three: add to the current pose, second kick x 0.77 [T], clamp | They describe the same thing; a reset to rest pops |
| Uzi burst climb | smg: real MAC-10 climbs 21-25 deg [T, 30 fps]. human: real Mini Uzi 5 deg in 0.12 s, then flat [T, 60 fps] | 5 deg and a plateau [T], the rest in the camera | Same gun, better footage |
| End of a long burst | smg: a real M11 dips about 22 deg [F]. human: the Mini Uzi sinks slowly [T]. Deathloop: 80% home in 0.15 s, no dip [T] | Deathloop: fast part plus slow tail, no dip | Two tracked clips against one read by eye |
| One-hand sway, tremor | Real arms sway more, no factor given [Q]; BO1 drifts the same with one or two hands [T]. 8-12 Hz tremor: smg optional [Q], human 0.013-0.016 %H, invisible [T] | 1.5x the AKM [E], the extra part sideways; no tremor | Low end of the smg advice, back to 1x if it reads as shaky; tracked beats quoted for the tremor |
| Bob path | tech: figure eight [Q]. movement: lowest at the side ends [T]; the figure eight is the "dancing" look | Arch: `cos(2*phase)` | Tracked in Tarkov, MW2019, Hunt and Battlefield |
| Bob rate | tech: fixed rate per state, change the size [Q]. movement: rate follows speed, size stays [T] | Rate follows speed | TF2 step time grows 0.51 to 0.88 s at the same height [T] |
| Run bob | human: about 2x walking in real life [Q]. movement: at most 10% more [E] | At most 10% more [E] | TF2 and Tarkov lower the gun instead [T]; the owner wants calm running |
| Turning | tech: heavy guns trail, light ones may lead [Q]. movement: rifles trail, the TF2 pistol leads [T]; CoD4 trails the body and turns the muzzle INTO the turn [Q] | Position trails on all five; muzzle turns slightly into the turn on AKM, 870, Deagle | Tracked rifles all trail; the muzzle lead is a small bonus, first to go if it looks odd |
| Who starts the reload | MW2019 pistol: muzzle 83 ms before the hand [T]. Sandstorm: gun 67 ms first [F]. RoN and real shooters: hand first, gun 30-70 ms later [F] | Hand first, gun 30-70 ms later [F] | Real footage, and "hands lead" is the owner's rule |
| Settle spring | ak 2.5-4 Hz, light damping [T]; tech 3.4 Hz, 0.53 [T]; movement 10-12 rad/s, 0.9 [T]; human 1.3-1.5 Hz, 0.25-0.35 [E] | 3.4 Hz, 0.53 after hand moves (reload, draw); 10-12 rad/s, 0.9 after body moves (stop, landing) [T] | Each was measured on that event; the real raise is too slow for a game |
| Drift in a hold | tech: 11.5 x 12.9 %H in 0.6 s [T]. pistol: 2.8 %W in 0.28 s [T]. deagle: under 1 %H in 0.2 s [T] | 2-3 %W for the USP, under 1 %H for the Deagle [T] | The tech window includes the mag pull and its tracking is weak at the end |
| Mag leaves: which way does the gun go | smg: dragged toward the hand, then rebounds [T]. deagle, tech: pops up 7-10 %H [T, F] | AKM, Uzi: drag, then rebound. USP, Deagle: small pop up only | Pulled against friction or falling free |
| Raise overshoot | Pistols pass rest by 2.0-2.2 %H [T]. Sandstorm AKM and Tarkov shotguns never do, they sag 3.4-5 %H [T]. A real Deagle raise goes 8-11 %H too high, then 1.5-4 too low [T, 30 fps] | USP, Uzi: overshoot. 870, Deagle: sag and float up. AKM: like the pistol | Weight decides; the owner likes the pistol draw on the AKM |
| Camera size in a rifle reload | MW2019 5.1 deg [T], MW4 3.0-3.4 [T], Sandstorm under 1.7 [T], Siege and Phantom Forces 0 [T] | 40-50% of the MW2019 curve [E], rotation only, back to level | Our FOV is wider and camera motion makes about 10% of players sick [Q]. Talks disagree on rotation or shift [Q]; MW2019 rotates 2-6 deg [T] |
| Camera delay after a contact | shotgun: same frame [T]. tech: 33 ms [F]. smg: 20-50 ms [T]. human: 47 ms [T, 30 fps] | 33 ms (2 frames) [F] | Middle of the range |
| AKM bolt hand | ak assumed a right-hand pull; our script pulls with the left hand under the receiver | MW2019 empty, 1.57-2.38 s [F], signs as listed | Same hand, same side. Mirror the roll only if the hand ever changes |
| AKM reload pace | Quoted 4-6 s for a normal user [Q]; filmed 3.0-3.8 s with a bolt pull [F]; games 1.93-2.9 s tactical, hand off to hand on [F] | 2.5-2.9 s tactical, 3.3-4.0 s empty [E] | Filmed beats a blog without data |
| Time per shell | Games 0.64-1.04 s [F]; real 1.35-1.55 from the palm, 2.15-2.3 from the belt [F] | 0.95 s (Sandstorm) [T] if it is ever retimed | Slow end of the games, near the real best of about 1 s [Q] |
| Same shell every time | Games repeat within 1-2 frames [F]; people vary 6-8% [Q] | +/-5% in time and +/-1% in place [E], first shell 2 frames longer [F] | An easy win over every game measured |

Gaps in one report that another one fills: a real Mini Uzi with one arm and a real first-person 870 (human), a light-pistol tactical reload (pistol), tracked turn lag, bob and landing (movement).

### Not measured by anyone
| Gap | Use for now | Why |
|---|---|---|
| Deagle holster | The 1911 holster path, 0.14 s [T] | Nearest match, also a two-handed pistol |
| 870 idle, Deagle breathing cycle (under 1 s seen) | MW2019 rifle idle [T], one breath per 3.8 s [Q] | Same hold, slow numbers |
| Uzi holster outside fast swaps | 0.13 s [T] | Slow end of 0.06-0.13 [T] |
| Strafe tilt, crouch, small hop: engine code only | 1-1.5 deg [E], 0.20-0.25 s [Q], 3-6 %H [Q] | Then tune by eye |
| Gun angles for MW4, Sandstorm, BF6, Tarkov, BO6 reloads | MW2019 and RoN poses | Only ones solved in 3D |
| AK roll during fire | None from the curves; small random side per shot | Readings are +/-3 deg noise [T] |
| Camera: .50 reload, 870 draw and holster | USP and AKM values | Nearest match |
| Fast real one-handed Uzi reload; slow AK reload on video | BO1; trainer 3.2 s [F] | Nearest match |
| How much arms damp the walk (one weak clip: 0.85) [T] | Section 2 bob | Already measured at the gun |
| Wrist delay in ms, tremor in mm with 1-4 kg | Shoulder, then elbow 20-50 ms later, then hand [Q] | Only the first joints are known |

Accuracy: solved pistol angles about +/-10%, .50 GS +/-3 deg, turn gains +/-15%, times +/-1-2 frames (30 fps clips +/-33 ms). The braked .50 clip (fRcHFFGfUaU): use its angle, 23.6 deg [T], not its clock; human checked it, deagle does not trust it. FOVs of most games are unknown, so %H matches what you see, not true camera angles. Never looked at or failed: Frontlines, Black Ops Cold War pistols, Battlefield fire, CS MAC-10, GTA first person, KS-23, M1014.

Raw curves: `/tmp/claude-0/s/616169558719/scratchpad/refs2/` (`ak`, `pistol`, `deagle/tr`, `shotgun`, `smg`, `movement`, `human`, `tech`). `loc_hol_pose.csv` is wrong after 45.633 s and `loc_burst.npz` after frame 1168.
