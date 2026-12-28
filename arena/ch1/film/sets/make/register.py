#!/usr/bin/env python3
"""register.py [--force]: puts the models and pictures the film needs into the table of assets (assets/ids.json) and writes film/sets/looks.json:
which picture, colour and material every mesh wears. build/40_film_sets.lua builds with it.
Models of other sets (models/house, square, money) are only put into the table when they are not there yet, under their own names, so nothing is there twice."""
import json, sys
from pathlib import Path
sys.dont_write_bytecode = True
SET = Path(__file__).resolve().parents[1]; CH1 = SET.parents[1]; REPO = CH1.parents[1]
sys.path.insert(0, str(CH1 / 'tools'))
import assets, core
WANT = { # what the film borrows from other sets
    'models/square': 'Hd_BeamPile Hd_BeamLong Hd_BeamBroken Hd_AshHeap Hd_BurntCabinet Hd_BurntShelf Hd_MeltedChair Hd_SootWall Hd_SootCeil Hd_SootFloor Hd_SootBand Hd_ToolBox It_Phone It_Mug It_Backpack',
    'models/house': 'Cot Nightstand WindowSteel ChairWood',
    'models/money': 'OilStain OilDrops',
}
SURFACES = ['Hs_T_Peeled', 'Hs_T_FloorWood']


def main(force=False):
    table = core.Table().d; looks = {}; files = []
    def take(folder, d, m, mine):
        sets = d.get('sets') or d.get('textures'); alpha = {k for k, v in sets.items() if v.get('alpha')}; out = {}; f = folder / m['file']
        need = [f] + [folder / x for v in m['meshes'].values() if 'set' in v for k, x in sets[v['set']].items() if k in 'CNRM' and isinstance(x, str) and not x.startswith('asset:')]; lost = [q.name for q in need if not q.exists()]
        if lost: print('left out:', m['name'], '-', ', '.join(sorted(set(lost)))); return
        for mesh, v in m['meshes'].items():
            if 'set' in v:
                s = sets[v['set']]; stem = Path(s['C']).stem[:-2]; out[mesh] = {'set': stem, **({'alpha': True} if v['set'] in alpha or v['set'] == 'Marks' else {})}
                pics = [folder / f for k, f in s.items() if k in 'CNRM' and isinstance(f, str) and not f.startswith('asset:')]
                files.extend(p for p in pics if mine or force or p.stem not in table)
            else: out[mesh] = {'col': v['color'], 'mat': v.get('material', 'SmoothPlastic'), 'tr': v.get('transparency', 0)}
        looks[m['name']] = out
        if mine or force or m['name'] not in table: files.append(f)
    d = json.loads((SET / 'models.json').read_text())
    for m in d['models']: take(SET, d, m, True)
    for where, names in WANT.items():
        folder = CH1 / where; d = json.loads((folder / 'models.json').read_text()); by = {m['name']: m for m in d['models']}
        for n in names.split(): take(folder, d, by[n], False)
    for s in SURFACES: files += [p for p in sorted((CH1 / 'models/house/tex').glob(s + '_?.*')) if force or p.stem not in table]
    files = list(dict.fromkeys(files))
    out = assets.add(files) if files else []; print(len(files), 'files in the table'); print('\n'.join(o for o in out if 'careful' in o))
    (SET / 'looks.json').write_text('{\n' + ',\n'.join(' ' + json.dumps(k) + ': ' + json.dumps(v) for k, v in looks.items()) + '\n}\n'); print(len(looks), 'models in looks.json')


if __name__ == '__main__': main('--force' in sys.argv)
