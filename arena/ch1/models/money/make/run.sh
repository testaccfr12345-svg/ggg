#!/bin/bash
# one Blender script, quiet and friendly to the other people on this machine (nice 10 = rule for bakes since 28 Dec 21:45): ./run.sh file.py arguments
cd "$(dirname "$0")"; export PYTHONDONTWRITEBYTECODE=1
PY=${HIT_BPY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}
nice -n 10 $PY -W ignore "$@" 2>&1 | grep -v 'INFO\|^Info\|export finished\|FBX \|^$\|Read blend\|Saved:\|Fra:\|^Time\|Read library\|Baking map'
exit ${PIPESTATUS[0]}
