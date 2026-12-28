# Set m4 (Mission 4): where things come from
Shapes, layouts, lettering and all drawings: made by us with the scripts in `make/` (Blender 5.3.1). No real makes: plates, signs and shops are invented.
Photo grain in the baked pictures, all CC0 from Poly Haven (polyhaven.com): green_metal_rust, blue_metal_plate, rusty_metal_04, concrete_layers_02, plywood, brown_leather, poly_wool_herringbone, cotton_jersey.
Prints in the folder: our own street of Mission 1, shot in the test engine (`make/photo/scene.lua`), graded by `make/photo.py`.
Fonts drawn into pictures: Carlito, Liberation, Kalam (all SIL OFL).
Tools `mk.py look.py sheet.py qa.py register.py` are copies of models/money/make with small additions (sun bleach, road dirt, points).
Make it again: `python3 sources.py; python art.py; python art2.py; python photo.py`, then `./run.sh car.py NAME uv|C|N|R|write` for HerCar StationWagon DeliveryCar, `./run.sh car.py StationWagonB C|write`, `./run.sh booth.py Booth|Room|Deck|Small|Steel uv|C|N|R|write`, `./run.sh cat.py`, `python3 register.py`.
