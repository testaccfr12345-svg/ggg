# Offline gun animation lab
Runs the real gun LocalScripts (not copies) in a small Roblox simulator, renders frames with the real gun meshes, measures freezes and snaps. No phone needed.

Setup in a new container:
1. `cp -r arena/guns/sim /tmp/gunsim && cd /tmp/gunsim && tar xf mesh.tar.xz && gcc -O3 -march=native -shared -fPIC -o rast.so rast.c -lm`
2. Lune (github.com/lune-org/lune release, linux x86_64) at `../lune/lune` (or set `LUNE=/path/lune`), `pip install numpy pillow matplotlib`.
3. `python3 suite.py TAG --guns AKM --sc reload` then `python3 view.py range runs/TAG/AKM_reload.json out.png 2.1 4.7 24 6`.

All commands and the user's animation taste: BRIEF.md. Rigs and meshes were exported from the place (dump again if a viewmodel changes).

## Checks (run after every change of a gun script)
| Command | Answers |
|---|---|
| `suite.py new --guns AKM,USP,..` | plays all standard scenes, shows script errors |
| `holdcheck.py new` | is the approved hold still the same? |
| `kickcheck.py new AKM,USP,..` | is the recoil within 5% of the tuned one? (old > new) |
| `aimcheck.py new`, `rayaim.py` | does the view come back to the aim, do bullets go where the player looks? |
| `shotcheck.py new` | same shots, ammo, sounds at the same time as the old scripts? |
| `popcheck.py new`, `fuzz.py 0 12 -j 4` | anything that pops, jumps or points the wrong way (fuzz = random play with all guns and lag spikes) |
| `switchcheck.py`, `varcheck.py`, `armflash.py`, `drawcheck.py new` | gun switching and drawing |
| `tunertest.py`, `baketest.py` | in-game tuner and its save patterns still work |
| `react.py new UZI reload 2.1 pull:0.44:0.56` | size of a reaction on screen (% of height) |
| `akcmp.py new 0.35` | our AK reload against the measured Modern Warfare one |
| `cost.py` | script time and garbage per frame, old against new |

`old/` (scripts from git 1931d8e) and `runs/base` (the suite run with `--dir old`) are the comparison base.
Measured reference data (real guns and big shooters, frame by frame): `research/*.json` (summary, timelines, measurements, rules, pitfalls).
Facts used in the scripts: 1% of screen height = 0.80 degrees = 0.014 x distance in studs. Reactions are built at about a third to a half of the measured size (the user wants them mild).
