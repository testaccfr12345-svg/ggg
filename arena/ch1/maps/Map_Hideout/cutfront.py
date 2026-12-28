"""cutfront.py SOURCE.fbx: takes the ground floor of Sal's house (x -37 to -7, y 0 to 10) out of the finished front House_R1_street and writes House_R1_open.fbx,
so that a room one can enter stands behind it. Only faces are left away, everything else stays bit for bit as Blender wrote it. Then: tools/assets.py add House_R1_open.fbx"""
import struct, sys, zlib
from pathlib import Path
import numpy as np
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
import meshes

SIMPLE = {b"Y": "<h", b"C": "<b", b"I": "<i", b"F": "<f", b"D": "<d", b"L": "<q"}
LISTS = {b"f": "<f4", b"d": "<f8", b"l": "<i8", b"i": "<i4", b"b": "<i1", b"c": "<i1"}


class N:
    def __init__(s, name, props, kids):
        s.name, s.props, s.kids = name, props, kids

    def get(s, name):
        return next((k for k in s.kids if k.name == name), None)


def read(data):
    version = struct.unpack_from("<I", data, 23)[0]
    head = struct.Struct("<QQQB" if version >= 7500 else "<IIIB")

    def node(p):
        end, n, size, k = head.unpack_from(data, p)
        p += head.size
        if end == 0:
            return None, p + k
        name, p, props = data[p:p + k], p + k, []
        q = p
        for _ in range(n):
            t = data[q:q + 1]
            q += 1
            if t in SIMPLE:
                props.append((t, struct.unpack_from(SIMPLE[t], data, q)[0]))
                q += struct.calcsize(SIMPLE[t])
            elif t in LISTS:
                count, packed, length = struct.unpack_from("<III", data, q)
                raw = data[q + 12:q + 12 + length]
                q += 12 + length
                props.append((t, np.frombuffer(zlib.decompress(raw) if packed else raw, LISTS[t], count)))
            else:
                length = struct.unpack_from("<I", data, q)[0]
                props.append((t, data[q + 4:q + 4 + length]))
                q += 4 + length
        q, kids, any_ = p + size, [], False
        while q < end:
            kid, q = node(q)
            if kid is None:
                any_ = True
                break
            kids.append(kid)
        x = N(name, props, kids)
        x.closed = any_
        return x, end
    p, top = 27, []
    while True:
        n, p = node(p)
        if n is None:
            return top, version
        top.append(n)


def write(top, version, file):
    head = struct.Struct("<QQQB" if version >= 7500 else "<IIIB")
    out = bytearray(b"Kaydara FBX Binary\x20\x20\x00\x1a\x00" + struct.pack("<I", version))

    def prop(t, v):
        if t in SIMPLE:
            return t + struct.pack(SIMPLE[t], v)
        if t in LISTS:
            raw = np.asarray(v, LISTS[t]).tobytes()
            packed = zlib.compress(raw, 1) if len(raw) > 128 else raw
            return t + struct.pack("<III", len(v), 1 if packed is not raw else 0, len(packed)) + packed
        return t + struct.pack("<I", len(v)) + v

    def node(x):
        at = len(out)
        out.extend(b"\0" * head.size + x.name)
        p = b"".join(prop(*q) for q in x.props)
        out.extend(p)
        for k in x.kids:
            node(k)
        if x.kids or x.closed:
            out.extend(b"\0" * head.size)
        head.pack_into(out, at, len(out), len(x.props), len(p), len(x.name))
    for x in top:
        node(x)
    out.extend(b"\0" * head.size)
    out.extend(b"\xfa\xbc\xab\x09\xd0\xc8\xd4\x66\xb1\x76\xfb\x83\x1c\xf7\x26\x7e" + b"\0" * 4)
    pad = -len(out) % 16 or 16
    out.extend(b"\0" * pad + struct.pack("<I", version) + b"\0" * 120 + b"\xf8\x5a\x8c\x6a\xde\xf5\xd9\x7e\xec\xe9\x0c\xe3\x75\x8f\x29\x0b")
    Path(file).write_bytes(bytes(out))


def cut(src, gone, dst):
    """gone(name, corners of the triangles in the map: n x 3 x 3) -> which triangles go"""
    top, version = read(Path(src).read_bytes())
    world = {m["name"]: m["pos"] for m in meshes.read_fbx(Path(src))}
    objects = next(n for n in top if n.name == b"Objects")
    name = lambda n: n.props[1][1].split(b"\0")[0].decode()
    for g in [n for n in objects.kids if n.name == b"Geometry"]:
        pos = world.get(name(g))
        if pos is None:  # the name of the mesh and of the object differ
            raise SystemExit("no mesh called " + name(g) + ": " + ", ".join(world))
        poly = g.get(b"PolygonVertexIndex")
        idx = poly.props[0][1]
        ends = np.nonzero(idx < 0)[0]
        if len(ends) != len(pos) or not np.array_equal(ends, np.arange(len(pos)) * 3 + 2):
            raise SystemExit(name(g) + ": not only triangles")
        keep = ~gone(name(g), pos)
        corner = np.repeat(keep, 3)
        poly.props[0] = (b"i", idx[corner])
        g.kids = [k for k in g.kids if k.name != b"Edges"]
        for l in [k for k in g.kids if k.name.startswith(b"LayerElement")]:
            kind = l.get(b"MappingInformationType").props[0][1]
            ref = l.get(b"ReferenceInformationType").props[0][1]
            mask = {b"ByPolygonVertex": corner, b"ByPolygon": keep}.get(kind)
            if mask is None:
                continue
            index = [k for k in l.kids if k.name.endswith(b"Index")]
            if ref == b"IndexToDirect" and index:
                t, v = index[0].props[0]
                index[0].props[0] = (t, v[mask])
            else:
                for k in l.kids:
                    if k.props and k.props[0][0] in LISTS:
                        t, v = k.props[0]
                        if len(v) % len(mask) == 0 and len(v):
                            k.props[0] = (t, v.reshape(len(mask), -1)[mask].reshape(-1))
        print(name(g), len(keep), "->", int(keep.sum()), "triangles")
    write(top, version, dst)


if __name__ == "__main__":
    def gone(name, p):
        x0, x1, y1 = p[:, :, 0].min(1), p[:, :, 0].max(1), p[:, :, 1].max(1)
        return (x0 > -37.12) & (x1 < -6.98) & (y1 < 10.02)
    cut(sys.argv[1], gone, HERE / "House_R1_open.fbx")
    for m in meshes.read_fbx(HERE / "House_R1_open.fbx"):
        lo, hi = meshes.box(m["pos"])
        print(m["name"], [round(float(v), 2) for v in lo], [round(float(v), 2) for v in hi], len(m["pos"]))
