#!/bin/bash
# one Blender script, in line with the other heavy work of the machine: ./run.sh file.py arguments
cd "$(dirname "$0")"; export PYTHONDONTWRITEBYTECODE=1
PY=${HIT_BPY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}
nice -n 10 python3 ../../../tools/seat.py --mb ${MB:-1500} -- $PY -W ignore "$@" 2>&1 | grep -v 'INFO\|^Info\|export finished\|FBX \|^$\|Read blend\|Saved:\|Fra:\|^Time\|Read library\|Baking map'
exit ${PIPESTATUS[0]}
