#!/usr/bin/env python3
"""Free sources (all CC0) for the set "house": python3 fetch.py            gets everything of the lists below that is not there yet
Folder of the downloads: HOUSE_WORK/src (see paths.py). Nothing of it goes into git, only links in ../../CREDITS_house.md"""
import json, os, sys, urllib.request, zipfile, io
from concurrent.futures import ThreadPoolExecutor
from paths import SRC
H = {'User-Agent': 'Mozilla/5.0 (generic client)'}
# surfaces of Poly Haven: grain, colour and relief for the baked pictures
PH_TEX = '''dark_wood walnut_veneer oak_veneer_01 rough_wood plywood old_wooden_floor_02 raw_plank_wall fabric_leather_02 brown_leather
rough_linen hessian_230 poly_wool_herringbone floral_jacquard painted_plaster_wall plastered_wall_03 damaged_plaster decrepit_wallpaper tiled_floor_001
floor_tiles_06 terrazzo_tiles granular_concrete scuffed_cement rusty_metal_04 green_metal_rust palm_bark'''.split()
# finished models of Poly Haven
PH_MODEL = '''sofa_02 ArmChair_01 modern_arm_chair_01 painted_wooden_chair_01 painted_wooden_chair_02 wooden_table_02 round_wooden_table_02 painted_wooden_cabinet painted_wooden_cabinet_02
GothicCommode_01 GothicCabinet_01 painted_wooden_nightstand gallinera_chair WoodenTable_01 metal_office_desk Television_01 television_02 vintage_microwave
electric_stove vintage_electric_kettle ceiling_fan mantel_clock_01 vintage_grandfather_clock_01 ornate_mirror_01 horse_head horse_statue_01 lantern_chandelier_01
street_lamp_02 potted_plant_04 planter_pot_clay ceramic_vase_02 antique_ceramic_vase_01 pot_enamel_01 brass_pot_01 desk_lamp_arm_01'''.split()
ACG = 'Rust006 Marble016 Travertine009'.split()
def get(u):
    for k in range(4):
        try: return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=60).read()
        except Exception as e:
            err = e
    raise err
def put(p, u):
    if not os.path.exists(p):
        os.makedirs(os.path.dirname(p), exist_ok=True); b = get(u); open(p + '.tmp', 'wb').write(b); os.replace(p + '.tmp', p)
def tex(i, res='1k'):
    f = json.loads(get('https://api.polyhaven.com/files/' + i))
    for k, s in (('Diffuse', 'diff'), ('Displacement', 'disp'), ('Rough', 'rough')):
        q = f.get(k) or (next((f[c] for c in ('col_01', 'col_1', 'Color') if c in f), None) if k == 'Diffuse' else None)     # cloths with several colours: the first one
        if q: put(f'{SRC}/{i}/{i}_{s}.jpg', q[res]['jpg']['url'])
    return i
def model(i, res='1k'):
    f = json.loads(get('https://api.polyhaven.com/files/' + i))['gltf'][res]['gltf']; put(f'{SRC}/{i}/{i}.gltf', f['url'])
    for k, v in f['include'].items(): put(f'{SRC}/{i}/{k}', v['url'])
    return i
def acg(i):
    d = f'{SRC}/acg_{i}'
    if not os.path.exists(d): 
        z = zipfile.ZipFile(io.BytesIO(get(f'https://ambientcg.com/get?file={i}_1K-JPG.zip'))); os.makedirs(d)
        for n in z.namelist():
            if n.endswith('.jpg') and '/' not in n: open(f'{d}/{n}', 'wb').write(z.read(n))
    return i
def safe(f, i):
    try: return f(i), None
    except Exception as e: return i, repr(e)[:160]
if __name__ == '__main__':
    only = sys.argv[1:]
    with ThreadPoolExecutor(8) as p:
        for f, l in ((tex, PH_TEX), (model, PH_MODEL), (acg, ACG)):
            for i, e in p.map(lambda i: safe(f, i), [x for x in l if not only or x in only]):
                if e: print('NOT', i, e)
    print('ready')
