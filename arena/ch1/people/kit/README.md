# People kit: everybody of THE HIT out of one small text file

**THE LAW (owner, 28 December 2026: "DUDE R6 avatars only u can do same hairs and hats and clothes just make sure face good and ye"):**
- **Pure classic R6, men and women alike: the real round head (`arena/npc/rbx/head.mesh`), torso 2 x 2 x 1, arms and legs 1 x 2 x 1, straight blocks, crisp corners.**
- **Clothes are tight shells, 0.02 to 0.04 studs over the block. No bulging sleeves, no round shoulders, no modelled folds, no waist, no neck, no skirt over both legs, no toes (a shoe = the lowest part of the leg block). A long coat = the shell on the torso + one shell on the upper part of EACH leg.**
- **Folds, cloth, wear and dirt only in the picture, and calm.**
- **Faces (owner's pick: Vargo with the grey moustache): simple classic Roblox eyes, solid dark under a flat brow line, small quiet lines and ONE clear trait per person (moustache, scar, freckles, glasses ...). Razor sharp, serious. No white eyeballs, no painted skin, no smirk, nothing cute. Nobody looks like his neighbour.**
- No tobacco, bottles, signs, armour, words on clothes. At most 6000 triangles (all of them are under 3500), one 1024 colour picture.

Look at `arena/npc/soldier_v3.png` before you change the shape of anything: that man is approved.

## Somebody new in 10 minutes
1. `people/<WHO>/person.json`: copy the one who is nearest and change colours, clothes, hair. Everything not written has a good default.
2. Look, no Blender needed (numpy and pillow): `python kit/quick.py /tmp/a.png <WHO>` = front and back in seconds, `--part head --turns 0,-30` = the head large, `--state hard,hard` = another face. All faces flat: `python kit/face.py /tmp/f.png people/<WHO>/person.json`.
3. Change person.json until it is right. Compare with the neighbours: `kit/quick.py /tmp/b.png TITO FLACO RAFA MEMO`.
4. Build: `python3 tools/seat.py --mb 700 -- python3 people/kit/make.py <WHO>` writes `<WHO>.fbx`, `<WHO>_C/_N/_R.png` (clothes), `<WHO>_F.png` (faces), sizes and places into `person.json` (`build`). 15 s on a free machine. `--look folder` = nice pictures too.
5. `python3 tools/assets.py add people/<WHO>/<WHO>.fbx people/<WHO>/<WHO>_C.png .._N.png .._R.png .._F.png` (once also `people/FacePlates.fbx`), then `tools/build.py`: the step `35_people.lua` makes `ReplicatedStorage.People.<WHO>`.

Blender = Python module: `python3 -m venv X; X/bin/pip install bpy==5.3.1 numpy pillow`, then `KIT_PYTHON=X/bin/python`. make.py and show.py find it by themselves.
Nice pictures of finished people: `python3 kit/show.py out.png VARGO ELENA --line` (heads, front, three quarter next to each other) or `--views face,front,side,back`.

## person.json
```
{ "who": "TITO", "about": "...", "woman": false, "skin": [168,116,86], "scale": 1.12,
  "face": {...},
  "hair": {...}, "hat": {...},
  "wear": [ inner layer, ..., outer layer ],
  "bottom": {...}, "belt": {...}, "shoes": {...}, "extras": [ ... ],
  "hidden": ["Extra_Scarf"]   pieces that are there but not seen at first
  "like": "ELENA"      the same person in other clothes: what is not written here comes from there
  "noface": true }     no plates (FRIDAY)
```
Colours are always `[r, g, b]` 0 to 255. Words that fit nearly everywhere: `cloth` (cotton denim wool canvas nylon leather knit felt), `thread`, `worn` 0..1, `dirt` 0..1, `pattern` `[check | stripe | pin | dots, colour, size, strength]`.

**wear** (`type` and its own words; every number in the table `KIND` of `outfits.py` can be overwritten)
| type | what |
|---|---|
| shirt, blouse, polo, tee, tank | tucked in (polo not). `collar`: closed open camp small crew tank. An open one needs `vee` (lowest point) and `vw` (half width at the top) |
| sweater, turtle, hoodie | `ribs`. hoodie: hood lies behind; `own_hood`: true = piece `HoodDown` |
| track, jacket, leather, denim, canvas, raincoat, parka | jackets. `open` = half gap in front, 0 = closed. `close`: zip zipopen buttons open stormflap. `stripes`, `stripe_color`, `collar_color`, `cuff`, `hooddown` |
| blazer, coat, cardigan, smock, dress | with the shell on the legs by `long` (height in leg space, 1 = hip, -1 = ground) |
| waistcoat, canvasvest, flannel, overall, apron | over a shirt or tee |
| sleeves | long half short rolled pushed none, `sleeve_y` = exact height |

**bottom**: jeans trousers work track shorts skirt. `hem` (height, -0.62 = on the shoe), `turnup` (rolled edge, 0 = none), `crease`, `stripes`.
**shoes**: boots sneakers (laces) chelsea dress. `sole`, `lace`, `laces`: false, `top` and `socks` for bare legs.
**belt**: `color`, `buckle` gold steel brass dull black, `size`.
**hair**: short crop combed curls pixie bob long tied (`tie`: tail or bun, `tail` length, `loose` strands) thin ring shaved bald. `color`, `grey`, `temples` (grey there), `volume`, `part`, `gloss`.
**hat**: cowboy (`band`, `roll`, `height`, `wide`), cap (`back`, `thumb` = the black print on Marco's cap), beanie, hood (`own`: true = piece `HoodUp`).
**extras**: chain (`on` inner/outer, `low`, `wide`, `hangs` ring nut medal) · watch (`dial`, `glow`) · bracelet · ring (`square`) · glasses (`dark`, `up`, `cord`) · mask · scarf · tie · bolo · gloves (`kind` leather | stains, `knuckles`) · fingercaps · earphone · earrings · keys · rag · patch · suspenders · backbelt. `side`: left or right.
Something nobody else has: `people/<WHO>/extra.py` with `def build(p):`, it may add anything to `p` (see `extras.py` how).

**face** (studs on the head, `face.py` BASE has all of them with their defaults)
- eyes: `ex ey` place, `ew eh` size, `point` 1 = pointed below, 0 = round, `tilt` + = angry, - = tired, `lid` thickness, `fold`, `bag` 0..2, `crow` 0..3
- brows: `brow` thickness, `bin bmid bout` heights of inner end, middle, outer end above the lid, `bx0 bx1` from where to where, `bcol`, `frown` 0..2, `cutbrow` a gap (1 = his right, -1 = left)
- mouth: `mouth` width, `bend` corners down, `mt` thickness, `skew`, `lipmark`, `lips` colour + `full` for women, `cheek` lines, `wrinkle` 0..2
- hair in the face: `stache` chevron horseshoe walrus pencil + `scol`, `beard` full short goatee strap + `beardcol`, `stub` 0..1
- `scars` [[[x,y], [x,y], ..., thickness]], `mole` [x, y, r], `freckles` n; `zoom` and `drop` = size and height of the whole face
- x + is HIS right. A good face has one thing you remember. Compare it with its neighbours: `quick.py out.png WHO WHO WHO --line --built`.

## What the game gets: RS.People.<WHO>
Contract of `know/enemies.md` 2: Model, PrimaryPart Head, six blocks + HumanoidRootPart, Motor6D with C1 = identity, no scripts. Torso and covered legs are invisible, arms (hands) and head show the skin.
- Pieces, each welded to its block, own names, can be hidden with Transparency = 1: `Clothes_Torso _LeftArm _RightArm _LeftLeg _RightLeg`, `Hair`, `Hat` (Marco's cap: MARCO and SPY have whole hair under it, everybody else keeps the hat on), `HoodUp` / `HoodDown`, `Extra_Glasses`, `Extra_Scarf`, `Extra_Chain` (MARCO, YOU: chain with the nut, `own`: true), `Extra_Mask`, `Extra_Earphone`, `Extra_Earrings`, `Dial` (green dial of the bodyguard, plain colour, SoldierAnim lets it shine).
- Faces: ten thin plates over the head, `Eyes_` open narrow shut worry hard, `Mouth_` rest a o e hard. One of each is seen: Transparency 0, the others 1. The picture `_F` has the skin painted under the lines and no clear pixels (else: a black mask in Roblox). Blink = `Eyes_shut` for 0.11 s.
- Attributes: `Face` (name of the sheet, nil = no face), `Skin`, `Woman`, `Size` (1.12: the whole model is already scaled, also the C0 of the joints).

## Files
`make.py` builds · `quick.py` a look in seconds without Blender · `show.py` nice pictures · `person.py` reads the json and dresses · `wear.py` shells, collars, trousers, shoes, gloves · `outfits.py` upper body · `extras.py` · `heads.py` hair, hats, glasses · `face.py` faces and plates · `cloth.py` cloths, seams, stitches, dirt · `core.py` picture packing and painting · `shape.py` small round things · `blend.py` Blender: shadow, FBX, light · `faceplates.py` makes `people/FacePlates.fbx` (all share it) · the build step = `build/35_people.lua`.
Block space: studs, y up, front = -z, his right hand = +x. The LEFT arm and leg are built, the right ones are their mirror picture.
