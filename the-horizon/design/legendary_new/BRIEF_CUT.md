# THE ANCESTORS, NEW CUT. Overrules the "What happens" part of BRIEF_TRIBE.md. Everything else of BRIEF.md and BRIEF_TRIBE.md stays.

The owner loved the pictures of the ancestors ("goated") but called the first moving sketch (show/tribe_sketch.mp4: one fixed camera, five men like cardboard, only the
sticks move) "kinda ass". So it is now cut like the trailer of a big film: hard cuts on the beat, close, low, dirty shots, every stomp is one ancestor who slams his stick at
you, faster and faster, then black, then the wide gold shot. Many great reveals in games are still pictures with brilliant camera moves and timing: that is our craft here.

## Shot list (seconds after the black; the beat is the law, pictures may change)
 1  0.00-0.30 flint 1: extreme close face, half of it: the RED BEARD, lit from the left by the sparks, one eye. Dies to black.
 2  0.60-0.90 flint 2: the BALD one with the white war paint, from the right, other size, slightly tilted camera. Black.
 3  1.20-1.60 flint 3: the ELDER from the front, head a little down, eyes closed. While the light dies he opens his eyes and looks at you. Black.
 4  1.65-2.45 WIDE: the fire rises, all five stand there behind it in front of the wall. Slow push in, quiet, drone.
 5  2.45-2.95 ground level, very close: the foot of the elder's staff. It lifts, 2.60 SLAM on the stone: chips and dust jump, the goat skull and the teeth swing.
 6  2.95-3.42 WILD HAIR, low hero angle from below: giant spear up, 3.10 SLAM.
 7  3.42-3.83 RED BEARD from the other side, antler staff, 3.55 SLAM, braids fly.
 8  3.83-4.20 BALD from the front, the club comes down towards the camera, 3.95 SLAM, the heaviest one.
 9  4.20-4.50 LONG BLACK HAIR, 4.30 SLAM, hair and feathers fly.
10  4.50-5.02 the roll: six very short cuts (0.08 to 0.1 s): eyes of the five and the carving on the wall very close with the gold racing through it. Same average brightness in all of them (no strobing).
11  5.02-5.45 BLACK. The echo dies. One ember floats.
12  5.45 THE HIT, WIDE: all five, gold explodes in the carving behind them, dark shapes with golden edges, dust from the ceiling, the hand prints light up one by one. 5.80 LEGENDARY, 6.15 the name,
    slow camera, breathing, fire light comes back on their faces, the elder nods once. Until 8.2.
Gold fills the carving a bit with every slam (seen in the wide shot, in the cuts of 10, and as a golden rim light on the men that gets stronger from shot 5 to 9).

## Pictures for the close shots (folder shots/)
The five men, props, faces and light are in tribe/ (cast.py, props.py, faces.py, look.py, man.py; another person still works there: copy the scripts into shots/ and work on your copy; their style is
the style). Look at show/tribe_look.jpg.
Per slam shot three poses, rendered with Cycles, real camera (24 to 35 mm look, low, tilted a little, strong perspective, shallow depth of field), real motion blur:
 a) wind-up: stick high, body twisted and leaned back, shoulder up, weight on one leg, head already looking at the target or at you; hair and hanging things trail
 b) the swing: one frame of the stroke with strong real motion blur of arm and stick
 c) impact: stick on the ground, body thrown forward and down, knees... (R6 legs are blocks: turn them at the hip, one step forward), hair, braids, feathers, teeth thrown the other way, eyes at you.
The poses must be big and full of force, a clear line through the whole body, never stiff and never funny. R6 joints can be turned freely, the torso may lean and twist a lot; cheat for the camera (parts may float
a little if the camera does not see it).
c) as 1024 x 1024 RGBA (this one is seen longest), a) and b) as 512 x 512 each, together in one 1024 x 512 picture. Transparent, cut tight, soft where the picture is out of focus, colour spread under transparent pixels.
Light: fire from below in front (warm), cold dark behind, golden rim from the wall behind (weak in shot 5, strong in shot 9), already in the picture: one light state per picture.
Faces for 1, 2, 3 and 10: five extreme close-ups of the eyes and nose bridge, brows, paint, beard edge: 1, 2 and 3 as 1024 x 1024 or 1024 x 512 in flint light (elder twice: eyes closed, eyes open), all five small (512 x 256) in fire light with golden rim for the roll.
One background for the close shots: dark cave wall with fire glow, very blurred, 1024 x 512, plus the ground close-up for shot 5 (stone floor, sharp in the middle).
At most 11 pictures of 1024 x 1024 worth of area for all close shots together. shots/shots.json: for every shot and pose: picture, rectangle, size and place in canvas units, where the stick hits (x, y), where the light comes from. shots/art.json.
Proof: shots/assemble.py puts every shot together on 1642 x 759 as the player will see it; show/shots_sheet.jpg = all shots, impact pose, in order. Show it early, then better.

## The animation (folder cut/, file cut/Reveal.lua)
Hard cuts only, on the exact beat of the sound. Inside a shot nothing ever stands still: wind-up with a slow creep of the camera, b) for one or two frames (33 ms), c) on the beat frame with a kick of the camera (position, zoom 1.08 to 1.0,
1 to 2 degrees roll) that dies in 0.2 s, dust and chips (fx), sparks of the fire, then a slow drift until the cut. Every shot goes in another direction (left, right, up, towards you). Light flickers. The wide shots use tribe/ (parts.json).
Sound: tribe/sound/ (mix.py, times.json: write cut/times.json and mix again), wall pictures from wall/, title wall/legendary.png, effects fx/Fx.lua, video lab/render.py. All pictures of this version together: at most 26 of 1024 x 1024.
