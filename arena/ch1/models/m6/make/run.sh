#!/bin/bash
# runs one file of this folder in Blender (bpy), low priority:  ./run.sh props.py [quick]
cd "$(dirname "$0")"; PY=${HOUSE_PY:-$(ls /tmp/claude-0/s/*/scratchpad/bl/venv/bin/python 2>/dev/null | head -1)}
nice -n 12 "$PY" -W ignore "$@" 2>&1 | grep -v 'INFO\|^Info\|export finished\|FBX \|^$\|Read blend\|^Saved\|^Fra:\|^Time\|Using auto-computed\|Baking\|^ Bake' ; exit ${PIPESTATUS[0]}
