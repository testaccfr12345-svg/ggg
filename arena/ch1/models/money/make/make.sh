#!/bin/bash
# makes the whole set again: free sources, drawings, shapes, pictures, FBX, camera pictures, list. Takes one to three hours on a busy machine.
# ./make.sh            everything
# ./make.sh write      only the FBX files and models.json again (seconds per set), from the shapes in the work folder
cd "$(dirname "$0")"; set -e; export PYTHONDONTWRITEBYTECODE=1
PY=${HIT_BPY:-/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python}
SETS=("cash.py" "tech.py" "laundry.py" "goods.py" "doors.py" "locks.py" "bag.py" "cover.py" "garage.py Concrete" "garage.py Garage" "church.py Stone" "church.py Small" "church.py Wood" "church.py Door")
if [ "$1" != write ]; then
  python3 sources.py; $PY art.py; ./run.sh safe.py dial
  for s in "safe.py" "${SETS[@]}"; do for k in uv CNR; do ./run.sh $s $k; done; done
  ./run.sh ph.py pic
fi
./run.sh safe.py write
for s in "${SETS[@]}"; do ./run.sh $s write; done
./run.sh garage.py Marks write; ./run.sh church.py Glass write; ./run.sh ph.py write; ./run.sh reuse.py
if [ "$1" != write ]; then ./run.sh screens.py shoot; fi
./run.sh screens.py sheet; python3 about.py; ./run.sh qa.py; python3 ../../../tools/models.py register money; python3 ../../../tools/models.py check money
