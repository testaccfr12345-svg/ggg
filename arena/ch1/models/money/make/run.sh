#!/bin/bash
# one Blender script, quiet: ./run.sh file.py arguments. nice 3 = what the main session set for bakes on 28 Dec 21:55 (given at the start, so that all threads of Blender have it)
cd "$(dirname "$0")"; export PYTHONDONTWRITEBYTECODE=1
PY=${HIT_BPY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}
nice -n 3 $PY -W ignore "$@" 2>&1 | grep --line-buffered -v 'INFO\|^Info\|export finished\|FBX \|^$\|Read blend\|Saved:\|Fra:\|^Time\|Read library\|Baking map'
exit ${PIPESTATUS[0]}
