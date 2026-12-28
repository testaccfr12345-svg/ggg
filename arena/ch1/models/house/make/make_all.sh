#!/bin/bash
# builds the whole set again: ./make_all.sh [names of files]     needs: python venv with bpy 5.3.1, numpy, pillow (HOUSE_PY), gcc, a work folder (HOUSE_WORK, see paths.py)
cd "$(dirname "$0")"; PY=${HOUSE_PY:-$(ls /tmp/claude-0/s/*/scratchpad/bl/venv/bin/python 2>/dev/null | head -1)}
python3 fetch.py || exit 1
for f in ${@:-tiles desk table doors doors_rich windows curtains rugs pictures soft kitchen wood trim stone deco yard power plants ph_rich ph_home more}; do ./run.sh $f.py || echo "FAILED $f"; done
"$PY" about.py; python3 credits.py
