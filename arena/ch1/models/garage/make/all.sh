#!/bin/bash
# everything of this set, in line with the other heavy work
cd "$(dirname "$0")"; python3 art.py
for s in ${@:-Cover Cover2 Small}; do for m in uv write C N R; do echo "$(date +%T) $s $m"; ./run.sh cover.py $s $m; done; ./run.sh cover.py $s write; done
