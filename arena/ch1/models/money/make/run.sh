#!/bin/bash
# one Blender script, quiet and friendly to the other people on this machine: ./run.sh file.py arguments
cd "$(dirname "$0")"; export PYTHONDONTWRITEBYTECODE=1
PY=${HIT_BPY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}
nice -n 15 $PY -W ignore "$@" 2>&1 | grep -v 'INFO\|^Info\|export finished\|FBX \|^$\|Read blend\|Saved:\|Fra:\|^Time\|Read library\|Baking map'
exit ${PIPESTATUS[0]}
