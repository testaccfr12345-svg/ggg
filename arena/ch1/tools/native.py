#!/usr/bin/env python3
"""native.py: how big our meshes really are on Roblox, and that number into the place file.
Real Roblox draws a MeshPart Size / InitialSize times as big as the points of its mesh. The test engine makes InitialSize out of our own files (studs), but the uploaded meshes are stored
in other units (mostly 100 times bigger): without this step everything stands there as giant shapes (seen on the owner's phone, 29 Dec 2026).

  native.py read DIR      the sizes out of the files <model number>.rbxm that ch1-meshes.yml has fetched > assets/native.json {mesh number: [x, y, z]}. After every upload of models
  native.py check PLACE   every mesh of this place with a real number: does the file say its true size?
build.py --real calls patch(place) at the end: every file that goes to Roblox or to the owner. Files for the tests here stay without it, our store holds our own small meshes
"""
import json, re, struct, sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import core, rbxm

FILE = core.CH1 / "assets/native.json"
NUMBER = re.compile(r"(\d+)$")


def sizes():
    return json.loads(FILE.read_text()) if FILE.exists() else {}


def number(url):
    m = NUMBER.search(url or "")
    return m[1] if m else None


def read(folder):
    old, n = sizes(), 0
    for f in sorted(Path(folder).rglob("*.rbxm")):
        x = rbxm.File(f)
        urls, big = x.values("MeshPart", "MeshContent", "MeshId"), x.values("MeshPart", "InitialSize")
        for i, u in urls.items():
            k = number(u)
            if k and big.get(i) and max(big[i]) > 0:
                old[k] = [float(f"{v:.6g}") for v in big[i]]
                n += 1
    FILE.write_text("{\n" + ",\n".join(f'"{k}": {json.dumps(old[k])}' for k in sorted(old, key=int)) + "\n}\n")
    print(f"{n} meshes read, {len(old)} in {FILE.name}")


def _floats(a):  # like Roblox writes them: the sign goes to the end, first all first bytes, then all second bytes ..
    u = np.asarray(a, "<f4").view("<u4")
    u = ((u << 1) | (u >> 31)).astype(">u4")
    return u.view("u1").reshape(len(a), 4).T.tobytes()


def patch(place):
    """writes the true sizes into InitialSize. -> (meshes changed, numbers nobody knows the size of)"""
    place, know = Path(place), sizes()
    x = rbxm.File(place)
    urls, was = x.values("MeshPart", "MeshContent", "MeshId"), x.values("MeshPart", "InitialSize")
    lost, new, n = set(), [], 0
    for i, v in was.items():  # in the order of the file
        k = number(urls.get(i))
        t = know.get(k)
        if t is None and k and not k.startswith("99"):
            lost.add(k)
        if t is not None and tuple(t) != tuple(v):
            n += 1
        new.append(t or v)
    b, p, out = place.read_bytes(), 32, []
    out.append(b[:32])
    cls, done = {}, False
    many = {i: len(t) for i, (c, t) in x.classes.items() if c == "Model"}
    has = any(q[0] == "Model" and q[2] == "NeedsPivotMigration" for q in x.props)
    while p < len(b):
        name = b[p:p + 4]
        c, u, _ = struct.unpack_from("<III", b, p + 4)
        end = p + 16 + (c or u)
        if name in (b"INST", b"PROP"):
            raw = b[p + 16:end]
            d = rbxm._unpack(raw, u) if c else raw
            i = struct.unpack_from("<I", d)[0]
            w, q = rbxm._word(d, 4)
            if name == b"INST":
                cls[i] = w
            elif w == b"InitialSize" and cls.get(i) == b"MeshPart":
                assert d[q] == rbxm.VECTOR3 and len(d) == q + 1 + 12 * len(new), "InitialSize is written in another way"
                a = np.array(new, "f4")
                d = d[:q + 1] + b"".join(_floats(a[:, k]) for k in range(3))
                out.append(b"PROP" + struct.pack("<III", 0, len(d), 0) + d)
                p, done = end, True
                continue
        if name == b"PRNT" and not has:  # every file of Roblox says it: the pivots in here are final. Without it the engine made its own ones (the pistol lay backwards in his hand)
            for i, k in many.items():
                d = struct.pack("<I", i) + struct.pack("<I", 19) + b"NeedsPivotMigration" + b"\x02" + bytes(k)
                out.append(b"PROP" + struct.pack("<III", 0, len(d), 0) + d)
            has = True
        out.append(b[p:end])
        p = end
    if not done:
        raise core.Trouble("native: no InitialSize in " + place.name)
    place.write_bytes(b"".join(out))
    return n, sorted(lost)


def check(place):
    know, x = sizes(), rbxm.File(place)
    urls, big = x.values("MeshPart", "MeshContent", "MeshId"), x.values("MeshPart", "InitialSize")
    wrong = [i for i, u in urls.items() if (t := know.get(number(u))) and max(abs(a - b) / max(b, 1e-6) for a, b in zip(big[i], t)) > 1e-3]
    none = {number(u) for u in urls.values() if number(u) and number(u) not in know}
    print(f"{len(urls)} meshes, wrong size {len(wrong)}, size not known {len(none)}: {sorted(none)[:8]}")
    return not wrong


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("read", "check"):
        raise SystemExit(__doc__)
    read(sys.argv[2]) if sys.argv[1] == "read" else sys.exit(0 if check(sys.argv[2]) else 1)
