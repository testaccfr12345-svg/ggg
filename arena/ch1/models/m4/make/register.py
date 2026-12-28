#!/usr/bin/env python3
"""puts all FBX and pictures of this set into the table of assets (arena/ch1/assets/ids.json) and the store of the test engine.
A name that belongs to somebody else is not touched. python3 register.py [NAME ..]"""
import json, sys
from pathlib import Path
SET = Path(__file__).resolve().parents[1]; CH1 = SET.parents[1]; REPO = CH1.parents[1]
sys.path.insert(0, str(CH1 / 'tools')); sys.dont_write_bytecode = True
import assets, core
want = sys.argv[1:]; mine = str(SET.relative_to(REPO)); table = core.Table().d; d = json.loads((SET / 'models.json').read_text())
pics = [SET / f for s, k in d['sets'].items() for f in k.values() if not f.startswith('asset:')]; files = [SET / m['file'] for m in d['models']] + pics
files = [f for f in files if not want or f.stem in want]; foreign = [f.stem for f in files if f.stem in table and not table[f.stem]['file'].startswith(mine)]
if foreign: print('these names belong to others, left out:', foreign)
files = [f for f in files if f.stem not in foreign]; lost = [str(f) for f in files if not f.exists()]
if lost: sys.exit('missing: ' + ', '.join(lost))
out = assets.add(files); print(len(files), 'files in the table,', sum('model' in o for o in out), 'models'); print('\n'.join(o for o in out if 'careful' in o))
