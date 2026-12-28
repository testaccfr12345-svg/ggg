#!/usr/bin/env python3
"""papers.py [OUTFOLDER]: the notices and the painted name of the laundry were made for older fronts and hung in front of windows and doors.
Here every sheet gets a place on the bare wall; shape and picture stay. It changes only the points inside the .fbx, no Blender needed.
Result: M1_Papers_Street, M1_Papers_Yard, M1_Paint_Street (.fbx), then once `python3 tools/assets.py add` for each file."""
import struct, sys, zlib
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
CH1 = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(CH1 / "tools"))
import assets, meshes
# mesh -> [(middle of the sheet in the map, how far it moves, how much bigger)]
MOVE = {
    "Papers_Street": [((-9.4, 4.8, -0.08), (-8.3, 0, 0), 1)],  # WATER OFF: from the diner's window to the wall beside its door
    "Papers_Yard": [((3.07, 4.6, 133.8), (0, 0, -4.2), 1), ((42.8, 4.8, 110.1), (-6.5, 0, 0), 1)],  # the boxing bill off the door, the notice off the window
    "Paint_Street": [((32, 6.6, -0.1), (-18.6, 0.5, 0), 1.45)],  # ALDER STREET LAUNDRY: from the arch of the window to the bare corner by the alley
}


def points(data):
    """where the array of points stands in the file: (place of the property, its length, the points)"""
    at = data.index(b"\x08Vertices") + 9
    assert data[at:at + 1] == b"d"
    n, packed, size = struct.unpack_from("<III", data, at + 1)
    raw = data[at + 13:at + 13 + size]
    return at, 13 + size, np.frombuffer(zlib.decompress(raw) if packed else raw, "<f8").reshape(-1, 3).copy()


def put(data, at, old, v):
    """the same file with other points; every place behind it moves by the difference"""
    raw = zlib.compress(v.astype("<f8").tobytes(), 1)
    new = b"d" + struct.pack("<III", v.size, 1, len(raw)) + raw
    more, out = len(new) - old, bytearray(data[:at] + new + data[at + old:])
    head = at - 9 - 12  # the record that holds the points: end, count, length of its properties
    wide = struct.unpack_from("<I", data, 23)[0] >= 7500
    assert not wide
    struct.pack_into("<I", out, head + 8, struct.unpack_from("<I", data, head + 8)[0] + more)

    def walk(p, end):  # all records: their end is a place in the file
        while p < end:
            e, n, l = struct.unpack_from("<III", data, p)
            if e == 0:
                return p + 13
            k = data[p + 12]
            q = p if p <= at else p + more
            struct.pack_into("<I", out, q, e + (more if e > at else 0))
            body = p + 13 + k + l
            if body < e:
                walk(body, e)
            p = e
        return p
    walk(27, len(data))
    return bytes(out)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else CH1 / "maps/Map_M1/models"
    out.mkdir(parents=True, exist_ok=True)
    for name, moves in MOVE.items():
        src = assets.source(f"work:m1/build/models/things/M_{name}.fbx")
        data = src.read_bytes()
        world = np.concatenate([m["pos"].reshape(-1, 3) for m in meshes.read_fbx(src)])
        at, old, v = points(data)
        # points in the file -> map: axes, one size and the place of the object, found by trying which one lands on the finished mesh
        a, b, best = world.min(0), world.max(0), None
        for p in ((0, 1, 2), (0, 2, 1)):
            for s in np.array(np.meshgrid((1, -1), (1, -1), (1, -1))).T.reshape(-1, 3):
                q = v[:, p] * s
                k = (b - a).max() / (q.max(0) - q.min(0)).max()
                t = a - q.min(0) * k
                off = np.abs((q * k + t)[:, None] - world[None]).max(-1).min(1).max()
                if best is None or off < best[0]:
                    best = off, p, s, k, t
        off, p, s, k, t = best
        assert off < 0.02, (name, off)
        w = v[:, p] * s * k + t
        par = list(range(len(w)))

        def root(i):
            while par[i] != i:
                par[i] = par[par[i]]
                i = par[i]
            return i
        # one sheet = points close to each other, over any number of steps; painted letters are one big sheet with four corners
        d = np.abs(w[:, None] - w[None]).max(-1)
        for i, j in zip(*np.where(d < (1.2 if name.startswith("Papers") else 8))):
            par[root(i)] = root(j)
        r = np.array([root(i) for i in range(len(w))])
        for mid, by, big in moves:
            mid = np.array(mid)
            g = min(set(r), key=lambda g: np.linalg.norm((w[r == g].min(0) + w[r == g].max(0)) / 2 - mid))
            box = w[r == g]
            c = (box.min(0) + box.max(0)) / 2
            assert np.linalg.norm(c - mid) < 0.6, (name, mid, c)
            w[r == g] = (box - c) * [big, big, 1] + c + by
            print(name, "points", int((r == g).sum()), "of", len(w), "from", c.round(2), "to", ((w[r == g].min(0) + w[r == g].max(0)) / 2).round(2))
        back = np.empty_like(v)
        back[:, p] = (w - t) * s / k
        f = out / f"M1_{name}.fbx"
        f.write_bytes(put(data, at, old, back))
        new = np.concatenate([m["pos"].reshape(-1, 3) for m in meshes.read_fbx(f)])
        print("  ", f, "box", new.min(0).round(2), new.max(0).round(2), "before", a.round(2), b.round(2))


main()
