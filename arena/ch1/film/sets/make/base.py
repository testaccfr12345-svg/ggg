# Paths and the list of models of the film sets (models.json). kit.py, paint.py, surf.py, fastlib.py, fast.c, look.py, fam.py are a copy of the tools of models/docks/make (28 Dec 2026): same family of surfaces in the whole game.
import json, os, sys, fcntl, glob, re
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.dirname(HERE); TEX = OUT + '/tex'; TOOLS = os.path.abspath(OUT + '/../../tools')
_s = sorted(glob.glob('/tmp/claude-0/s/*/scratchpad'), key=os.path.getmtime); SCRATCH = os.environ.get('HIT_SCRATCH') or (_s[-1] if _s else '/tmp/thehit')
WORK = os.environ.get('FILM_WORK', SCRATCH + '/film_work/sets'); os.makedirs(WORK, exist_ok=True)
SRC = os.environ.get('FILM_SRC', SCRATCH + '/work_models/docks/src')   # free pictures: ambientCG and Poly Haven, all CC0 (list: CREDITS_film.md). models/docks/make/get.py loads them
for p in (SCRATCH + '/work_models/docks/pylib', HERE):
    if p not in sys.path: sys.path.insert(0, p)
import numpy as np
JS = OUT + '/models.json'
HEAD = {'set': 'film', 'units': 'Roblox studs, y up. Vehicles look along -z. Wall things: wall at -z, front to +z. All places are relative to the pivot (0,0,0)', 'how': 'part.CFrame = model.CFrame * CFrame.new(offset). Pictures by their file name', 'textures': {}, 'models': []}


def load_list(): return json.load(open(JS)) if os.path.exists(JS) else json.loads(json.dumps(HEAD))
def change(fn):
    with open(WORK + '/models.lock', 'w') as l:
        fcntl.flock(l, fcntl.LOCK_EX); d = load_list(); d.update({k: HEAD[k] for k in ('set', 'units', 'how')}); fn(d); t = JS + '.tmp'
        txt = re.sub(r'\[\s+((?:-?[\d.e+-]+,?\s+)+)\]', lambda m: '[' + ' '.join(m.group(1).split()) + ']', json.dumps(d, indent=1)); open(t, 'w').write(txt); os.replace(t, JS)
def put_model(e): change(lambda d: d.__setitem__('models', sorted([m for m in d['models'] if m['name'] != e['name']] + [e], key=lambda m: m['name'])))
def put_textures(name, files): change(lambda d: d['textures'].__setitem__(name, files))
