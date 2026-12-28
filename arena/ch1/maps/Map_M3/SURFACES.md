# Map_M3: surfaces, fronts, sky, light, wind (day)
Everything is made in `build/52_map_m3_materials.lua` (runs before the map step; put `after=52_map_m3_materials.lua` into the line of 53). Pictures: `make/*.py`, sources: `CREDITS.md`.
Colours: walls are lime white, washing blue, clay. Only the story has strong red (caps), yellow (awning) and green (scarf): please no other strong red, yellow, green.

## 1. Materials (MaterialVariant, C N 1024, R 512)
`K.m3.LOOK.<name>` = { Material, Variant, colour } ready for `M:box`. All your old names work too: LimeWhite LimeBlue LimePink Brick BlockRaw RoofTar RoofClay RoofTin Slab Dirt Street Trim Concrete ConcreteRaw Sheet.
In 53: `for k, v in K.m3.LOOK do LOOK[k] = v end` after your table, that is all (tried, looks right).

|Variant|Base|Studs|Use|
|---|---|---|---|
|M3_PlasterLime|Concrete|13|most houses, low walls, church|
|M3_PlasterBlue|Concrete|13|every fourth house, stair huts|
|M3_PlasterClay|Concrete|13|every fourth house|
|M3_PlasterBroken|Concrete|12|lime with brick looking out. ONE wall in ten and under 30 wide, else you see it repeat|
|M3_BrickHollow|Brick|9|SHELL, backs and side walls, huts. Never plastered|
|M3_RoofTile|Slate|9|sloping roofs (WedgePart: the rows lie right by themselves), low roofs around the square|
|M3_RoofTar|Asphalt|14|flat roofs you walk on|
|M3_Tin|Metal|9|the tin roof, hut roofs, fences. Ribs run along z on top of a part and upright on walls: turn the part by 90 degrees for the other way. Steps ring (Metal)|
|M3_Plaza|Concrete|14|the square, six-cornered stones|
|M3_ConcreteRaw|Concrete|12|floors and pillars of SHELL, caps of walls, stairs|
|M3_YardDust|Ground|15|the yard, gaps, tree holes|
|M3_Cotton|Fabric|5|cloth roofs, sacks (tint it)|

More houses out of the same picture by the part's colour: LimeOld LimeCool BluePale BlueDeep ClayPale ClayGrey ConcreteDark, or any light colour of yours (it is multiplied, stay over 200).
Pictures lie in the world, not on the part: two boxes side by side have no seam.

## 2. Windows, doors, trims: `K.m3.front(name, at, parent, { color = {r,g,b}, scale = })`
One sheet (56 px per stud: sharp from 15 studs on), 17 flat meshes with real depth of 0.1 to 0.7, 10 to 70 triangles each, one picture for all = nearly free. `at` = lower edge, middle, on the wall; its LookVector goes INTO the wall:
wall that looks to +z: `CF(x, y, z)` · to -z: `* Angles(0, pi, 0)` · to +x: `* Angles(0, pi/2, 0)` · to -x: `* Angles(0, -pi/2, 0)`.

|Doors (y = floor)|w x h|Windows|w x h|Low things|w x h|
|---|---|---|---|---|---|
|DoorWood|4.4 x 7.4|WinShut (blue shutters)|3.6 x 4.9|WinSteel (sheds)|5.6 x 3|
|DoorSteel|3.6 x 7.2|WinOpen (shutters open)|5.6 x 4.9|Celosia (stone lattice, joins every 3)|3 x 3|
|DoorBalcony|3.8 x 7.4|WinGrille (iron)|3.7 x 4.7|WinBricked|3.3 x 3|
|Roller (shop)|5.8 x 7.3|WinWood (one pane is cardboard)|3.3 x 4.8|WinSmall|3 x 3|
|||WinBath|1.6 x 2.2|Hatch|2.4 x 3|
|||Meter|1.2 x 2.5|||

Trims: `Cornice` 9.14 x 1.2, `Band` 9.14 x 0.9: lay them end to end, `scale = V(k, 1, 1)` for the rest.
They do not collide: the wall behind stops bullets. The doors are pictures: a door that opens needs an own model.
**Fronts of mission 1:** `K.m3.day(M:put("House_Far_a", cf), "Lime" | "Blue" | "Clay")` = the same meshes with day pictures (tried with Far_a). Kit A stands well at the square (hotel, bank), kit F (brick) has pictures too, but was not looked at. 4 to 12 k triangles each: three or four, not more. They have no back.

## 3. Sky and light: `K.m3.light(M)` instead of M:sky and M:look
Six faces of 1024. Clouds, hills, and the roofs of the city painted down to 20 degrees under the horizon: a hole between two houses shows more city. From high up it joins your houses.
Numbers: `src/shared/Look/Map_M3.lua`, `look`. Sun 50 degrees high from +x +z. Shadows fall to -x -z. Lit walls look to +x or +z, walls to -z and -x lie in blue shade: important things (lookouts, caps, faces in the square) look to +z or +x.
- ClockTime 9.95 is not the hour of the story, it only puts the sun where the picture has it. Never change it alone.
- AtmoHaze stays 0. Any haze paints over the sky under the horizon and the city becomes a blue sea.
- LOW has own numbers (BrightnessLow, AmbientLow), it has no shadows.
Measured in our engine: sheet in the sun 213 to 216, lime wall 194, stones 168. Nothing is burnt out.

## 4. Wind
It blows the way he runs (+z, a little +x). A gust is a wave: it travels over the roofs with 30 studs/s, one sheet after the other fills.
- `K.m3.sheet("SheetA" | "SheetB" | "SheetWide" | "Towel" | "Case", at, parent, color)`: `at` = middle of the upper edge ON the line, x along the line. Widths 4.4 4 7.6 2.1 2.4. Lines along x catch the wind best. Belly up to 2 studs to +z: leave that free.
- Anything else that hangs: attribute `Wind = "swing"`, pivot where it hangs, `Sway` = degrees (flags on strings 5, rope end 8, bulb 6).
- `K.m3.blow("dust" | "paper", CF, w, d, parent)` for a flat place. One of each per roof is enough.
- Running is done by `Look.start(map)`, `Look.step(t, eye, level)`, `Look.stop()` in the look module. **Graphics has to call them (line in CHANGES.md); until then nothing moves.**
Plain parts with the attribute `Cloth` (grey map) swing too, as boards: take the meshes.

## 5. Make it again
`python make/surfaces.py SRC OUT [names]` · `make/sky.py SKY.hdr OUT` · `make/house_day.py ART OUT` · `make/scrap.py OUT` (numpy, scipy, pillow) · Blender's python: `make/front.py OUT`, `make/cloth.py OUT` · then `tools/assets.py add OUT/M3_*`.
