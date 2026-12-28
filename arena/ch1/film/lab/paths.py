"""paths.py: where the lab finds things that are not in the repo (motion clips, painted faces, built helpers). Everything can be moved with the variables HIT_BVH, HIT_FACES, HIT_LAB_WORK."""
import os, subprocess, sys, glob
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.abspath(HERE + '/../../../..')
_s = sorted(glob.glob('/tmp/claude-0/s/*/scratchpad'), key=os.path.getmtime); SCRATCH = os.environ.get('HIT_SCRATCH') or (_s[-1] if _s else '/tmp/thehit')
WORK = os.environ.get('HIT_LAB_WORK', SCRATCH + '/film_work/lab'); os.makedirs(WORK, exist_ok=True)
BVH = os.environ.get('HIT_BVH', SCRATCH + '/know/film_lab/bvh')      # CMU motion clips, one file each: github.com/una-dinosauria/cmu-mocap data/<3 digits>/<name>.bvh. Never into the public repo
FACES = os.environ.get('HIT_FACES', SCRATCH + '/know/film_lab/face/out/')
FONT = REPO + '/arena/ui/mockups/Oswald.ttf'
sys.path.append(SCRATCH + '/know/film_lab/py')                        # zstandard, when the machine has none
SHARED = os.path.abspath(HERE + '/../../src/shared') + '/'            # the finished tables of the film go here
def lib(name):                                                        # rast.c, shade.c -> .so, built once
    so = f'{WORK}/{name}.so'; c = f'{HERE}/{name}.c'
    if not os.path.exists(so) or os.path.getmtime(so) < os.path.getmtime(c): subprocess.check_call(['gcc', '-O3', '-shared', '-fPIC', '-o', so, c, '-lm'])
    return so
