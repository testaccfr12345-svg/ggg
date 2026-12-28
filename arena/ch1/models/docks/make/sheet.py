# Contact sheet of the whole set: every model with a man of 5 studs beside it, clean light. python -I sheet.py OUT.png [names]
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base, look
from base import np
from PIL import Image, ImageDraw, ImageFont
W, H, COLS, HEAD = 330, 262, 8, 34
VIEW = {'RosaVan': [('RosaVan', 38, 12), ('RosaVan~rear open', 205, 12)], 'ContClosed': [('ContClosed@' + s, 40, 12) for s in ('Rust', 'Petrol', 'Pale')], 'ContOpen': [('ContOpen', 215, 12)], 'GunCrate': [('GunCrate', 205, 18), ('GunCrate~open', 205, 26)], 'NailCrate': [('NailCrate~open', 205, 24)], 'GunStackC': [('GunStackC', 205, 18)], 'SaltHeap': [('SaltHeap', 200, 16)], 'SaltSlide': [('SaltSlide', 215, 18)], 'ChasePickup': [('ChasePickup', 38, 12), ('ChasePickup', 215, 16)], 'ChaseSaloon': [('ChaseSaloon', 38, 12), ('ChaseSaloon', 215, 12)], 'Forklift': [('Forklift', 38, 12)], 'LoadRamp': [('LoadRamp', 40, 16)], 'Loader': [('Loader', 38, 12)], 'Locker': [('Locker+', 205, 10)], 'QuayCrane': [('QuayCrane', 40, 8)], 'FishingBoat': [('FishingBoat', 40, 10)], 'PierPiece': [('PierPiece', 35, 18)], 'SteelStairs': [('SteelStairs', 215, 12)], 'RollerGate': [('RollerGate~half', 200, 8)], 'SteelWallWin': [('SteelWallWin', 205, 8), ('SteelWallWin', 28, 8)], 'SteelWallDoor': [('SteelWallDoor+', 205, 8)], 'GuardHut': [('GuardHut', 230, 10)], 'DockGate': [('DockGate~half', 205, 10)], 'HallSkylight': [('HallSkylight', 215, 30)], 'GuardCamera': [('GuardCamera', 215, -6)], 'HangLamp': [('HangLamp', 200, -8)], 'Floodlight': [('Floodlight', 200, -6)]}
ORDER = ['van', 'chase', 'cont', 'mach', 'goods', 'salt', 'office', 'hall', 'quay']
FAM = {'van': ('RosaVan',), 'chase': ('ChasePickup', 'ChaseSaloon'), 'cont': ('ContClosed', 'ContOpen'), 'mach': ('Forklift', 'Loader', 'LoadRamp', 'RackEmpty', 'RackBoxes', 'RackSacks', 'RackFull', 'RackLow'), 'salt': ('SaltHeap', 'SaltHeapYard', 'SaltSlide', 'SaltHeapSmall'), 'office': ('SteelDesk', 'OfficeChair', 'Locker', 'RadioSet', 'WallClock', 'NoticeBoard', 'HangLamp', 'Floodlight', 'GuardCamera', 'AlarmHorn', 'Charge'), 'hall': ('SteelWall', 'SteelWallWin', 'SteelWallDoor', 'SlideDoor', 'RollerGate', 'RoofTruss', 'SteelColumn', 'HallSkylight', 'GuardHut'), 'quay': ('QuayCrane', 'FishingBoat', 'PierPiece', 'PierLadder', 'Bollard', 'MooringRope', 'TyreFender', 'MooringChain', 'SteelStairs', 'Catwalk', 'CatwalkOne', 'CatwalkCorner', 'CatwalkBracket', 'DockFence', 'DockGate')}


def main():
    L = {m['name']: m for m in base.load_list()['models']}; first = [n for f in ORDER for n in FAM.get(f, ()) if n in L]; rest = [n for n in L if n not in first]; k = first.index('SaltHeap') if 'SaltHeap' in first else len(first); names = first[:k] + sorted(rest) + first[k:]; names = [n for n in names if not sys.argv[2:] or n in sys.argv[2:]]
    T = [v for n in names for v in VIEW.get(n, [(n, 205, 14)])]; rows = (len(T) + COLS - 1) // COLS; S = Image.new('RGB', (W * COLS, HEAD + rows * H), (236, 237, 238)); d = ImageDraw.Draw(S); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', s); d.text((12, 7), f'SET docks: {len(names)} models. The grey man is 5 studs high', (40, 44, 48), font=F(18))
    for i, (a, yaw, pitch) in enumerate(T):
        q, _, skin = a.partition('@'); q, _, po = q.partition('~'); op = q.endswith('+'); q = q.rstrip('+'); e = L[q]; T_, _ = look.model(q, 1. if op else 0., skin or None, e['poses'][po] if po else None); lo, hi = look.box_of(T_)
        if lo[1] < -.01 or lo[1] > .3: T_ = [(p - [0, lo[1], 0], n, u, h) for p, n, u, h in T_]; hi = hi - [0, lo[1], 0]; lo = lo - [0, lo[1], 0]
        y_ = np.radians(yaw); right = np.array([-np.cos(y_), 0, -np.sin(y_)]); q_ = np.concatenate([t[0].reshape(-1, 3) for t in T_]); mid = (lo + hi) / 2; ext = ((q_ - mid) @ right).max(); at = mid + right * (ext + 1.7); T2 = T_ + look.man(at[0], 0, at[2])   # beside it as the camera sees it
        eye, c = look.orbit(T2, W, H, yaw, pitch, 1., 28); im = look.render(T2, W, H, eye, c, 28, 1.4, back=(222, 225, 229), ground_col=(150, 151, 151), amb=1.15, expo=.92, shadow=1000); x, y = i % COLS * W, HEAD + i // COLS * H; S.paste(im, (x, y)); d.rectangle([x, y, x + W - 1, y + H - 1], outline=(255, 255, 255)); d.text((x + 7, y + 5), q + (' ' + (po or skin or '')).rstrip(), (28, 32, 36), font=F(13)); d.text((x + 7, y + 22), f"{' x '.join('%.1f' % v for v in e['size'])}   {e['triangles']} tri", (70, 74, 78), font=F(11)); print(a, flush=True)
    S.save(sys.argv[1], optimize=True); print(sys.argv[1], S.size)


if __name__ == '__main__': main()
