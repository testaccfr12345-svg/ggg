#!/usr/bin/env python3
"""Fetches the free (CC0) pictures and models this set is made from: python3 sources.py [name ..]
They go into the work folder (HIT_WORK_MONEY/src), never into the repo. Everything is from Poly Haven (polyhaven.com, CC0)."""
import json, os, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor

WORK = os.environ.get('HIT_WORK_MONEY', '/tmp/claude-0/s/397983799441/scratchpad/work_models/money')
SRC = WORK + '/src'
H = {'User-Agent': 'Mozilla/5.0 (generic client)'}
TEX = ('wood_table_worn wood_cabinet_worn_long fine_grained_wood kitchen_wood plywood old_planks_02 '
       'sandstone_blocks_08 sandstone_cracks worn_plaster_wall rough_plaster_broken '
       'concrete_wall_006 concrete_layers_02 dirty_concrete '
       'rough_linen velour_velvet cotton_jersey poly_wool_herringbone brown_leather '
       'blue_metal_plate green_metal_rust metal_plate_02 rusty_metal_04').split()
MODELS = ('metal_office_desk plastic_container brass_candleholders lantern_chandelier_01 korean_fire_extinguisher_01 '
          'WetFloorSign_01 CashRegister_01 desk_lamp_arm_01').split()


def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=60).read()


def save(url, path):
    if os.path.exists(path) and os.path.getsize(path):
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    d = get(url)
    with open(path + '.part', 'wb') as f:
        f.write(d)
    os.replace(path + '.part', path)


def texture(n):
    f = json.loads(get('https://api.polyhaven.com/files/' + n))
    for kind, ext in (('Diffuse', 'jpg'), ('nor_gl', 'jpg'), ('Rough', 'jpg'), ('Displacement', 'png')):
        if kind in f:
            save(f[kind]['1k'][ext]['url'], f'{SRC}/{n}/{kind}.{ext}')
        else:
            print('   no', kind, 'for', n)
    return n


def model(n):
    f = json.loads(get('https://api.polyhaven.com/files/' + n))['gltf']['1k']['gltf']
    save(f['url'], f'{SRC}/{n}/{n}.gltf')
    for k, i in f['include'].items():
        save(i['url'], f'{SRC}/{n}/{k}')
    return n


if __name__ == '__main__':
    want = sys.argv[1:]
    jobs = [(texture, n) for n in TEX if not want or n in want] + [(model, n) for n in MODELS if not want or n in want]
    with ThreadPoolExecutor(5) as p:
        for r in p.map(lambda j: j[0](j[1]), jobs):
            print('ok', r, flush=True)
