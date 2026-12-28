# How people move: tools

The game needs only three modules: `src/shared/PeopleLife.lua` (maths of one body, its head comment = everything one can order), `PeopleClips.lua` (tables out of real recordings), `Face.lua`; and `src/client/PeopleAnim.client.lua`, which draws everybody.

**Look at a person without the engine, in seconds** (needs Lune: `LUNE=/path/to/lune`, python with numpy and pillow, gcc once for `tools/raster.c`):
```
$LUNE run lab/lab.luau ../src/shared lab/scenes.luau OUT walk p_write a_knock talk_calm r_rifle     plays scenes, OUT/<scene>.bin
python3 tools/look.py OUT --measure walk a_knock      feet that slide, hands beside things, open shoulders
python3 tools/smooth.py OUT                           what jerks: pops over 0.05 studs, arms that spin
python3 tools/names.py                                names of poses, acts, things that missions use and nobody knows
```
Scenes: `p_<pose>` `a_<act>` `h_<thing>` `r_<gun>` `aim_<gun>` `talk_<mood>` and walk walk_w tired fast run scared old limp sneak back turn circle stairs sit talkphone.

**New pose or act:** one line with `pose(...)` or `act(...)` in PeopleLife. `at(space, x, y, z, elbow)` says where the end of the hand is: c = chest, h = head, s = seat, t = table (y 3.20 lies on it), d = door (z -1.92 touches it), w = steering wheel, b = the ground under him. Times: hands need `T >= 0.19 * sqrt(way)`, the code never goes quicker. Then look at it from the front and the side.

**New scripts into a finished place, one second, no engine:** `$LUNE run tools/patch.luau OLD.rbxl NEW.rbxl [src]`

**Where the clips come from:** motion capture database of Carnegie Mellon University (words of thanks in `CREDITS_anim.md`). The recordings themselves (.bvh) are not in here, only the tables made of them: `gaits.json` (tools/gaits.py, styles.py), `talk.json` (tools/talk.py), put together by `tools/pack.py`.
