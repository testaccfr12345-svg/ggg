# Real people as curves (made from bvh/ by loops.py, drawn by play.py / look.py / falls.py)

Space: seen from the walker. x right, y up, -z the way he walks. Studs and radians. Rotations are CFrame.fromOrientation(x, y, z) (order Y, X, Z). Ground = 0.

## loops.json : one clean stride each (average of 1 to 5 strides), phase 0 = right heel lands, 0.5 about left heel
{ cycle: real seconds of a stride (two steps), stride: studs per stride, speed, strides: how many were averaged, h: { channel: [a0, a1, b1, a2, b2 .. a7, b7] } }
value(phase) = a0 + sum over k of ak * cos(2 pi k phase) + bk * sin(2 pi k phase). Never pops, loops perfectly, can be blended by mixing the numbers. In Luau: compute cos/sin of k * w once per frame, then every channel is a small dot product.
Channels: hip_x hip_y hip_z (middle of the hip joints: sway, height minus 2, fore and aft), pel_ (pelvis turn), che_ (chest turn), head_ (head turn), fr_ fl_ (right / left ANKLE minus hip middle; the sole is 0.17 under the ankle), hr_ hl_ (hands minus hip middle; only for looking, he carries a gun).
| use | loop | real |
|---|---|---|
| calm, cool | 91_23 CoolWalk (best with about 3.2 studs/s, feet 1.25 x longer in z: 1.9 steps/s) | 1.90 studs/s, 1.42 s |
| calm, more swagger | 91_33 MachoWalk (chest rolls 18 degrees, great at 2.8) | 1.42 studs/s, 1.78 s |
| calm, others so that not every soldier walks alike | 105_28 GhettoWalk, 91_12 TooCoolWalk, 104_45 AttitudeWalk, 105_11 LavishWalk, 104_19 CasualWalk, 104_35 SlowWalk | |
| purposeful, alert, gun up forward | 104_28 104_29 SternWalk | 4.3 to 4.8 studs/s |
| suspicious / search | 105_18 careful walk, 136_09 crouched walk, 136_11 backwards crouched | |
| hurt | 105_26 stomach, 105_24 leg | |
| run | 104_37 (best, lean and long steps), 104_56, 09_01, 35_17 | 7 to 8.6 studs/s |
The sprint of 14 to 16 studs/s = 104_37 with feet 1.4 to 1.5 x longer in z and the rest of the speed by faster steps (3.3 to 3.7 steps/s like a real sprinter).

## How a loop sits on six blocks (play.py pose(), copy the idea)
1. torso block = half pelvis turn + half chest turn (he has only one block; the difference can live in the gun and the head).
2. hips at 2 + hip_y. Sole = hip middle + (f_x, f_y - 0.17, f_z * stretch), never under the ground.
3. leg block from the hip joint (0.5, -1, 0 of the torso) toward the sole. Bent knee = distance shorter than 2: the block keeps its size and slides UP into the hip, the sole stays where the real foot is.
4. The block is thick: tilted it touches with its heel or toe edge. Lift the sole until the lowest corner is on 0: he rolls over the foot from heel to toe, exactly like a man.
5. If the standing leg is too short, the hips come down a little.
6. phase += distance walked / (stride * stretch): then the foot on the ground stays where it is. Measured: under 0.05 studs of sliding per step in most loops.
7. The head of subject 104 looks at the ground: use only the wobble of head_ (without a0), his look comes from the brain.

## shots.json : pieces that happen once, 20 pictures a second
{ clip, t0, t1, fps, fixed, note, speed: [studs/s], turn: [rad/s], ch: { channel: [..] } }
Not fixed (start_run, start_run2, run_stop, run_stop2, run_quick_stop, walk_stop, wait_bus 40 s, wait, stand, stand2, look_around, look_around2, careful, stumble, hurt_stomach, hurt_leg, bumped, bumped2): same channels as the loops. fixed (fall_back, fall_face, fall_knees, fall_side): seen from where he stood; rotations as quaternions pel_q che_q head_q (x y z w), feet f, knees k, hands h, elbows e relative to the hip middle, hip_x hip_y hip_z = where the hips go.
What they teach: standing people are never still: the weight goes over in 0.6 to 1 s, the hips move 0.1 to 0.25 studs sideways and drop on the free side, the shoulders answer the other way, the head stays level, the eyes go first (head 0.1 to 0.2 s before the chest). Starting to run: first the lean, then the first step after 0.25 to 0.35 s. Stopping: two or three braking steps, hips low and behind the feet, chest upright, then one small step back to balance. Falling: from losing balance to the ground 0.45 to 0.55 s; hips first, then back, then head and arms, legs last; it accelerates all the way, nothing eases in.
