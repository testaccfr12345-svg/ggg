# Offline gun animation lab
Runs the real gun LocalScripts (not copies) in a small Roblox simulator, renders frames with the real gun meshes, measures freezes and snaps. No phone needed.

Setup in a new container:
1. `cp -r arena/guns/sim /tmp/gunsim && cd /tmp/gunsim && tar xf mesh.tar.xz && gcc -O3 -march=native -shared -fPIC -o rast.so rast.c -lm`
2. Lune (github.com/lune-org/lune release, linux x86_64) at `../lune/lune` (or set `LUNE=/path/lune`), `pip install numpy pillow matplotlib`.
3. `python3 suite.py TAG --guns AKM --sc reload` then `python3 view.py range runs/TAG/AKM_reload.json out.png 2.1 4.7 24 6`.

All commands and the user's animation taste: BRIEF.md. Rigs and meshes were exported from the place (dump again if a viewmodel changes).
