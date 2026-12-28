# contact sheet of all models, each with a man of five studs beside it. python sheet.py shoot [NAME ..] | join OUT.png
from look import *
from PIL import Image, ImageDraw
CELLS = WORK + '/cells'; os.makedirs(CELLS, exist_ok=True); W, H = 300, 250
YAW = {'GarageStair': 40, 'GarageBooth': 32, 'GarageFan': 26, 'FuseCabinet': 24, 'PhotoPrint4': 6, 'ParkingTicket': 6, 'CarFob': 14}
OPEN = {'FuseCabinet'}
CARS = {'HerCar', 'StationWagon', 'StationWagonB', 'DeliveryCar', 'StationWagonParked', 'StationWagonBParked', 'DeliveryCarParked'}
FLAT = {'PhotoPrint4', 'PhotoPrintB', 'PhotoPrintC', 'ParkingTicket', 'OldCoin', 'MarcoCap'}


def cell(name):
    reset(); d = manifest(); e = [m for m in d['models'] if m['name'] == name][0]; obs = load(e, d, name in OPEN); bpy.context.view_layer.update(); lo = [min((o.matrix_world @ v.co)[i] for o in obs for v in o.data.vertices) for i in range(3)]; hi = [max((o.matrix_world @ v.co)[i] for o in obs for v in o.data.vertices) for i in range(3)]
    big = max(hi[i] - lo[i] for i in range(3)); stage(); hang = e['foot'] < -.05 or 'light' in e['pivot'] or 'wall' in e['pivot'] or 'ceiling' in e['pivot']
    up = {'KeyBoard12': 5, 'BoothClock': 6, 'BoothWindow6': 5.6, 'BoothWindow7': 5.6, 'RampMirror': 7, 'LevelSign': 7, 'HeightBar': 8, 'GarageFan': 5, 'CoinBox': 3.2, 'AltarSpot': 7, 'FuseCabinet': 4.5}.get(name, 0 if lo[2] > -.02 else -lo[2])
    for o in obs: o.location.z += up
    m = man((lo[0] - 2.35, 0, 0)); bpy.context.view_layer.update(); mid = ((lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2 + up, -(lo[1] + hi[1]) / 2)
    if big < 2.2: shoot(f'{CELLS}/{name}.png', obs, YAW.get(name, 24), 58 if name in FLAT else 16, W, H, 12, .86)       # small thing: the man is seen as far as he fits into the picture
    elif big > 6: shoot(f'{CELLS}/{name}.png', [*obs, m], 145 if name in CARS else YAW.get(name, 24), 9, W, H, 12)
    else: shoot(f'{CELLS}/{name}.png', [*obs, m], YAW.get(name, 24), 13, W, H, 12)
    print('cell', name, flush=True)


def join_all(out, cols=7):
    from art import font, BOLD as CARLITO
    d = manifest(); ms = sorted(d['models'], key=lambda m: (m['group'], m['name'])); rows = -(-len(ms) // cols); O = Image.new('RGB', (cols * (W + 6) + 6, rows * (H + 30) + 46), (24, 25, 28)); q = ImageDraw.Draw(O); q.text((10, 22), f'set m4 (Mission 4): {len(ms)} models, {sum(m["triangles"] for m in ms)} triangles. The grey man is 5 studs high', font=font(CARLITO, 24), fill=(230, 228, 220), anchor='lm')
    for i, m in enumerate(ms):
        x, y = 6 + i % cols * (W + 6), 46 + i // cols * (H + 30); f = f'{CELLS}/{m["name"]}.png'
        if os.path.exists(f): O.paste(Image.open(f).convert('RGB').resize((W, H)), (x, y + 22))
        q.text((x + 3, y + 11), f"{m['name']}  {m['size'][0]:.1f} x {m['size'][1]:.1f} x {m['size'][2]:.1f}  {m['triangles']}", font=font(CARLITO, 16), fill=(222, 218, 206), anchor='lm')
    os.makedirs(os.path.dirname(out), exist_ok=True); O.save(out, optimize=True); print(out, O.size)


if __name__ == '__main__':
    if sys.argv[1] == 'join': join_all(sys.argv[2])
    else: [cell(n) for n in (sys.argv[2:] or [m['name'] for m in manifest()['models']])]
