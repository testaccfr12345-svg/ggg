#!/bin/bash
# Makes the whole set again: free pictures, shapes, buffers, pictures, FBX and models.json. About 15 minutes on a free machine.
#   PY = a python with bpy 5.3 and scipy, DOCKS_WORK = folder for work files (see base.py)      ./make_all.sh [family ...]
cd "$(dirname "$0")" || exit 1
PY=${PY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}; SEAT="python3 ../../../tools/seat.py --mb 900 -- nice -n 12"
python3 -I get.py || exit 1
for f in ${@:-goods van cont mach office hall quay salt pickup sedan}; do echo "== $f"; $SEAT "$PY" -I $f.py shape bake paint write || exit 1; done   # goods before mach: the racks carry its boxes and sacks
"$PY" -I verify.py
