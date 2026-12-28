#!/bin/bash
# makes the whole set again. ./all.sh (everything) | ./all.sh write (only FBX and models.json, out of the shapes in the work folder)
cd "$(dirname "$0")"
if [ "$1" != write ]; then
  [ "$1" = bake ] || { python3 sources.py; python3 art5.py; python3 flat.py; }
  for m in frame table move; do ./run.sh press.py uv $m; done; for f in paper metal wood front; do ./run.sh $f.py uv; done; ./run.sh wood.py uv beam
  ./bakes.sh "press.py CNR frame" "press.py CNR table" "press.py CNR move" "metal.py CNR" "paper.py CNR" "wood.py CNR" "wood.py CNR beam" "front.py CNR"
fi
for f in press metal paper wood front; do ./run.sh $f.py write; done; ./run.sh about5.py
