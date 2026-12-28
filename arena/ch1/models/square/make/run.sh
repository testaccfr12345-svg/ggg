#!/bin/bash
# runs one step quietly: ./run.sh items.py   (all steps: ./run.sh all). Needs numpy 2.5, numba, scipy, pillow and Blender's bpy 5.3.1
cd "$(dirname "$0")"
export SQ_WORK="${SQ_WORK:-/tmp/claude-0/s/397983799441/scratchpad/work_models/square}" PYTHONDONTWRITEBYTECODE=1 NUMBA_NUM_THREADS="${NUMBA_NUM_THREADS:-2}" OMP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=2
export PYTHONPATH="$SQ_WORK/lib:$PWD" NUMBA_CACHE_DIR="$SQ_WORK/cache/numba"
if [ "$1" = all ]; then shift; for f in items hide square roof town; do nice -n "${SQ_NICE:-15}" python3 -W ignore $f.py "$@" || exit 1; done; exit; fi
exec nice -n "${SQ_NICE:-15}" python3 -W ignore "$@"
