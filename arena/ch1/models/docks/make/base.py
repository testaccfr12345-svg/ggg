# paths and the list of models (models.json). No Blender in here
import json, os, sys, fcntl
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.dirname(HERE); TEX = OUT + '/tex'; TOOLS = os.path.abspath(OUT + '/../../tools')
WORK = os.environ.get('DOCKS_WORK', '/tmp/claude-0/s/397983799441/scratchpad/work_models/docks'); SRC = WORK + '/src'   # work files and the free pictures (get.py loads them again)
for p in (WORK + '/pylib', HERE):
    if p not in sys.path: sys.path.insert(0, p)
import numpy as np
JS = OUT + '/models.json'
HEAD = {'set': 'docks', 'units': 'Roblox studs, y up. Vehicles look along -z. Wall things: wall at -z, front to +z. All places are relative to the pivot (0,0,0)',
        'how': 'part.CFrame = model.CFrame * CFrame.new(offset). colliders: {at, size, yaw, pitch?} boxes (yaw about y, then pitch about x, degrees). hinges: turn the mesh about axis at the point `at`, `open` = degrees or, with slide = true, studs; openCFrame = the finished CFrame of the opened part (12 numbers, relative to the model); hide = make this piece invisible as soon as its middle is higher than this y (it is then inside of the gate box); spin = wheel or fan. skins: {name: {picture set in the list: picture set to use}}. poses: how far (0..1) every hinge is open. Registered with arena/ch1/tools/assets.py as <name> and <name>/<mesh>, pictures by their file name',
        'textures': {}, 'models': []}


def load_list():
    return json.load(open(JS)) if os.path.exists(JS) else json.loads(json.dumps(HEAD))


def change(fn):
    with open(WORK + '/models.lock', 'w') as l:
        fcntl.flock(l, fcntl.LOCK_EX); d = load_list(); d.update({k: HEAD[k] for k in ('set', 'units', 'how')}); fn(d); t = JS + '.tmp'
        txt = json.dumps(d, indent=1); import re
        txt = re.sub(r'\[\s+((?:-?[\d.e+-]+,?\s+)+)\]', lambda m: '[' + ' '.join(m.group(1).split()) + ']', txt)   # numbers of one list stay on one line
        open(t, 'w').write(txt); os.replace(t, JS)


def put_model(e):
    def f(d): d['models'] = sorted([m for m in d['models'] if m['name'] != e['name']] + [e], key=lambda m: (m.get('family', ''), m['name']))
    change(f)


def save_png(im, path):
    """first beside it, then in one step to its place: others read these files all the time"""
    t = path + '.new'; im.save(t, format='PNG', optimize=True); os.replace(t, path)


def put_textures(name, files):
    change(lambda d: d['textures'].__setitem__(name, files))
