#!/bin/bash
# make.sh PLACE.rbxl : takes the acting out of the game, makes it calm, writes src/shared/CutData4.lua (one minute)
cd "$(dirname "$0")/../../.." || exit 1
W=${CALM_WORK:-/tmp/calm}; mkdir -p "$W"
R=$(python3 tools/play.py "$1" --quick --secs 60 --client film/lab/calm/take.lua@3 | sed -n 's/^folder: //p') && grep -q "BAKE DONE" "$R/log.txt" || { echo "take.lua did not finish"; exit 1; }
cp "$R/log.txt" "$W/take.txt" && OMP_NUM_THREADS=1 python3 -W ignore film/lab/calm/calm.py "$W/take.txt" src/shared/CutData4.lua
