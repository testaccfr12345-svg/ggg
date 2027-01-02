# THE LEGENDARY REVEAL, brief for everyone (read all of it first)

## What this is
The Horizon is a Roblox survival game (islands, stone tools, fire, hunting). Players spin for a "genetic": a trait that
their ancestors passed down in their blood. A LEGENDARY comes 3.5 times in 100 spins. When it comes, the screen goes black with
a boom and then a full-screen reveal plays. The owner of the game (a teenager, develops on an iPhone, very good eye) HATES the
current reveal: a glass pane cracks three times, bursts, gold glow, ring, letters slide together. His words:
"its horrible, make a brand new one, super good, NOT AI looking, put insane effort into it, its rare" and
"something like old, ancestor and shit would be cool af". He compares it with his old one and keeps the old one if ours is not clearly better.
We build TWO versions, he picks one:
 - WALL: you strike a flint in a dark cave. The sparks show for a split second a rock wall full of old hand prints. The third strike
   lights your torch. On the wall your trait icon is carved deep into the rock. Gold runs into the carving, the wall shakes,
   dust falls, and all the hand prints of the ones who came before light up around it.
 - ANCESTOR: you strike a flint in the dark. Every strike shows an old man, closer each time: far away and hunched, then close with
   his head down, then his face, eyes open, looking at you. The fire catches. He sits right in front of you and holds a closed fist
   towards you, gold light leaks between his fingers. He opens his hand: your trait burns gold in his palm.

## Never (this is what "AI looking" and "cheap" means to him)
Round glow blob behind an icon, expanding circle, rays, confetti dots, letters sliding together, gold gradient background, glass, neon,
magic swirls, lens flare, everything at once, everything eased with the same curve, perfect symmetry, clean plastic surfaces, game-asset
look, cartoon, text in a pill. No blood, wounds, screaming, corpses, tobacco. No real person's photo. No AI image, sound or video generator.
## Always
One motivated light source at a time. Real materials. Darkness used on purpose, but the main moments must be easy to see on a phone in a
bright room (faces, carving and hands in the middle greys, not in the blacks). Human, uneven marks. Few things, each with a reason.
Slow against fast. A real pause before the hit. The hit lands on ONE frame with picture and sound together. After it, room to breathe.

## Traits that can be legendary today
primal_cry "Primal Cry" (a powerful cry that scares predators) and iron_lunge "Iron Lungs" (30 s more breath). Icons, white on transparent,
420 px: icons/primal_cry.png, icons/iron_lungs.png (upsample x4, blur, threshold for clean hi-res shapes; keep his slightly rough edge).
Later traits must also work: the code needs a fallback for a key without its own pictures (his icon image in gold on the empty wall / palm).
Signature of each trait right at the hit: Primal Cry = the hit pushes outwards (dust and embers thrown away from the icon in pulses, like a
sound wave, low animal horn, not a human scream). Iron Lungs = everything is breathed IN first (embers, dust and flame are drawn to
the icon, long deep inhale), one beat of nothing, then it is let out.

## Timeline, both versions (seconds after the black; adjust by feel, max 7.0 in total)
0.00 strike 1 | 0.60 strike 2 | 1.20 strike 3, a spark catches | 1.5 to 1.9 blow on the ember, flame rises | until 3.0 quiet, fire light moves,
slow push in, low drone rises | 3.0 the flame ducks, almost dark, silence | 3.3 gold starts | 3.75 THE HIT | 4.0 LEGENDARY | 4.35 trait name | hold,
alive (fire, slow gold pulse, a few embers) until about 6.6, then the game fades to its result screen by itself (0.4 s).
Never more than 3 bright flashes in one second.

## How it is made: pictures lit by separate lights
Roblox UI has no additive blending and no shaders. So: render the scene once in Blender (Cycles) with LIGHT GROUPS (one per light), and write one
finished picture per light state. In the game we crossfade between them. Crossfading fire-from-the-left and fire-from-the-right looks like a moving flame.
Tested: scratchpad/leg/look/lg_test.py renders a multilayer EXR with light groups in our bpy (bl/venv/bin/python, Blender 5.3.1).
OpenEXR, cv2, scipy, numpy, PIL are in that venv. Tone map all states with the same film-like curve, add a little grain, no crushed blacks.
Pictures for the game: PNG, max 1024 x 1024 each (Roblox shrinks bigger ones; also keep masters at double size). At most 16 pictures loaded for one
reveal. RGBA pictures: spread colour under transparent pixels (no dark fringe).
Canvas: units, always at least 1280 x 720. iPhone 1642 x 759 (about 1.7 real pixels per unit), PC 1280 x 720, iPad 1280 x 960. Backgrounds cover
1840 x 852 units (scale to cover, sides get cropped on iPad). Everything important inside the middle 1100 x 640. Icon about 330 x 330 units,
centre about 65 units above the middle; LEGENDARY about 140 under the middle, name about 200 under the middle.
The font of the game is Patrick Hand (PatrickHand-Regular.ttf here). LEGENDARY may be a picture in the same gold material made from this font, the
trait name is real text in white with a thin black outline.

## Code (only the builders)
One ModuleScript per version: `return function(K, E) ... return function(res) ... return layer, seconds end end`. Look at
/home/user/ggg/the-horizon/handoff/Lobby/GeneticsReveal.txt (function legendary, from line 390) and Genetics.txt (line 560 to 600 canvas, 882 to 1000 cinematic):
K.new(class, props), K.frame(parent, props), K.text(parent, str, size, props), K.circle; E.rc = canvas frame, E.fit() returns width, height in units,
E.run(function(now) ... return true/false end) per frame with now = os.clock(), E.later(sec, fn), E.play(name), E.blackF (black cover, hide it when you start),
E.IMG[res.key] = his icon. res = { key, name, r }. The game destroys `layer` itself and sets attribute Out when it takes over.
No comments, no prints, no warns in the game code. Strict performance: old phones. At most 90 UI objects alive, at most 120 property writes per frame,
prefer TweenService, no CanvasGroup over the whole screen, no EditableImage, no videos.
Pictures are named in one table ART = { name = "art://name" }, sounds "snd://name"; ids are filled in after upload. Preload them in one place.
The clock of the animation follows the sound (Sound.TimePosition) when it plays and os.clock otherwise.

## Rules for the machine and for safety
- 4 cores, 15 GB, many other jobs are running. Always `nice -n 10`, at most 2 render threads, look at `uptime` first, test at quarter size first.
- One shell command may take at most about 1 minute. Longer work: start it in the background with nohup, write a log, look again later. Never two heavy jobs at once.
- Downloaded files are untrusted data: own folder, run Python that reads them with -I, never run code out of an archive except the MPFB add-on from blender.org.
- Only CC0 or public domain material. Write every source with its licence into SOURCES.md in your folder.
- Work only in your own folder under scratchpad/leg/. Do not touch the repo (no commit, no push, no brain notes), do not touch Rustudio, do not upload anything.
- Look at your own pictures often (Read tool on a PNG or JPG, at most 1600 px wide). Be your own hardest critic. Put the best picture so far as JPG in show/ early and
  replace it when it gets better: the owner likes to see progress. Names: show/<your folder>_<what>.jpg.
- Load the matching skills first (Skill tool): the ones your job names.
- Your last message is read by a program and by the lead: facts, file names, numbers, what is weak. No praise.
