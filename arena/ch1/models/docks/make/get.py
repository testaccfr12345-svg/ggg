# Loads the CC0 pictures again that the surfaces are made of (grain of wood, scratches, rust ...): python3 -I get.py      -> <work>/src
# Poly Haven: <id>/<id>_diff_1k.jpg       ambientCG: acg_<ID>/<ID>_1K-JPG_<map>.jpg (only the maps are unpacked)
import io, json, os, sys, urllib.request, zipfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import SRC
H = {'User-Agent': 'Mozilla/5.0 (generic client)'}
PH = ['raw_plank_wall', 'wood_planks', 'wood_planks_grey', 'weathered_planks', 'plywood', 'brown_leather', 'denim_fabric', 'dirty_carpet', 'hessian_230', 'hessian_380']
ACG = ['PaintedMetal004', 'PaintedMetal010', 'PaintedMetal014', 'Scratches002', 'Scratches003', 'SurfaceImperfections003', 'SurfaceImperfections013', 'SurfaceImperfections015', 'Rust006', 'Rust009', 'Metal021', 'Rubber004', 'DiamondPlate008C', 'ThatchedRoof001A', 'Rope001', 'Cardboard004', 'Fabric030', 'Concrete034']
get = lambda u, t=120: urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=t).read()


def main():
    for i in PH:
        p = f'{SRC}/{i}/{i}_diff_1k.jpg'
        if os.path.exists(p) and os.path.getsize(p): continue
        f = json.loads(get('https://api.polyhaven.com/files/' + i)); n = next(k for k in f if k.lower() in ('diffuse', 'diff')); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(get(f[n]['1k']['jpg']['url'])); print(i, 'ok', flush=True)
    for a in ACG:
        d = f'{SRC}/acg_{a}'
        if os.path.isdir(d) and os.listdir(d): continue
        z = zipfile.ZipFile(io.BytesIO(get(f'https://ambientcg.com/get?file={a}_1K-JPG.zip'))); os.makedirs(d, exist_ok=True)
        for n in z.namelist():
            q = os.path.basename(n)
            if q.lower().endswith('.jpg') and not q.endswith('_NormalDX.jpg'): open(f'{d}/{q}', 'wb').write(z.read(n))
        print(a, 'ok', flush=True)


if __name__ == '__main__': main()
