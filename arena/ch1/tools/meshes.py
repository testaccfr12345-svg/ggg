"""meshes.py: reads a binary FBX (Blender's exporter) and writes Roblox .mesh files (version 2.00, normals + UVs).

Same axes as Roblox's own importer: the file is turned 180 degrees about Y, 1 stud = 100 cm x UnitScaleFactor (our FBX files are made in studs).
Every mesh is moved so that the middle of its box is 0, the old middle is kept as `at` (place inside the model).
"""
import os, struct, zlib
import numpy as np


# ---------------------------------------------------------------- FBX file
class Node:
    __slots__ = ("name", "props", "kids")

    def __init__(s, name, props, kids):
        s.name, s.props, s.kids = name, props, kids

    def all(s, name):
        return [k for k in s.kids if k.name == name]

    def one(s, name):
        return next((k for k in s.kids if k.name == name), None)


def parse(data):
    if data[:18] != b"Kaydara FBX Binary":
        raise ValueError("not a binary FBX file")
    big = struct.unpack_from("<I", data, 23)[0] >= 7500
    head = struct.Struct("<QQQB" if big else "<IIIB")
    simple = {"Y": "<h", "C": "<b", "I": "<i", "F": "<f", "D": "<d", "L": "<q"}
    lists = {"f": "<f4", "d": "<f8", "l": "<i8", "i": "<i4", "b": "<i1"}

    def node(p):
        end, n, size, k = head.unpack_from(data, p)
        p += head.size
        if end == 0:
            return None, p + k
        name = data[p:p + k].decode("latin1")
        p += k
        q, props = p, []
        for _ in range(n):
            t = chr(data[q])
            q += 1
            if t in simple:
                props.append(struct.unpack_from(simple[t], data, q)[0])
                q += struct.calcsize(simple[t])
            elif t in lists:
                count, packed, length = struct.unpack_from("<III", data, q)
                q += 12
                raw = data[q:q + length]
                q += length
                props.append(np.frombuffer(zlib.decompress(raw) if packed else raw, lists[t], count))
            elif t in "SR":
                length = struct.unpack_from("<I", data, q)[0]
                props.append(data[q + 4:q + 4 + length])
                q += 4 + length
            else:
                raise ValueError("FBX property type " + t)
        q, kids = p + size, []
        while q < end:
            kid, q = node(q)
            if kid is None:
                break
            kids.append(kid)
        return Node(name, props, kids), end

    p, top = 27, []
    while p < len(data):
        n, p = node(p)
        if n is None:
            break
        top.append(n)
    return Node("", [], top)


def _text(n):
    v = n.props[0] if n is not None and n.props else b""
    return v.decode("latin1") if isinstance(v, bytes) else str(v)


def _props70(n):
    out, p = {}, n.one("Properties70")
    for r in p.all("P") if p else []:
        out[r.props[0].decode("latin1")] = r.props[4:]
    return out


def _euler(deg):
    x, y, z = np.radians(deg)
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Z @ Y @ X


def _mat(rot=None, move=(0, 0, 0)):
    m = np.eye(4)
    if rot is not None:
        m[:3, :3] = rot
    m[:3, 3] = move
    return m


def _vec(p, name, default):
    v = p.get(name)
    return np.array([float(x) for x in v[:3]]) if v is not None and len(v) >= 3 else np.array(default, float)


def _local(p):
    T = lambda n: _vec(p, n, (0, 0, 0))
    return (_mat(move=T("Lcl Translation")) @ _mat(move=T("RotationOffset")) @ _mat(move=T("RotationPivot"))
            @ _mat(_euler(T("PreRotation"))) @ _mat(_euler(T("Lcl Rotation"))) @ np.linalg.inv(_mat(_euler(T("PostRotation"))))
            @ _mat(move=-T("RotationPivot")) @ _mat(move=T("ScalingOffset")) @ _mat(move=T("ScalingPivot"))
            @ _mat(np.diag(_vec(p, "Lcl Scaling", (1, 1, 1)))) @ _mat(move=-T("ScalingPivot")))


def _geometric(p):
    return (_mat(move=_vec(p, "GeometricTranslation", (0, 0, 0))) @ _mat(_euler(_vec(p, "GeometricRotation", (0, 0, 0))))
            @ _mat(np.diag(_vec(p, "GeometricScaling", (1, 1, 1)))))


def _layer(node, values, index, width, corner, vertex, poly):
    """value of every corner of a layer (normals, UVs), None = the layer is missing"""
    if node is None or node.one(values) is None:
        return None
    v = np.asarray(node.one(values).props[0], float).reshape(-1, width)
    kind = _text(node.one("MappingInformationType"))
    at = vertex if kind in ("ByVertice", "ByVertex") else poly if kind == "ByPolygon" else np.zeros_like(corner) if kind == "AllSame" else corner
    if _text(node.one("ReferenceInformationType")) in ("IndexToDirect", "Index") and node.one(index) is not None:
        at = np.asarray(node.one(index).props[0])[at]
    return v[at]


def _ears(p):
    """triangles (index triples) of one flat outline that may be hollow at a corner"""
    n = np.zeros(3)
    for i in range(len(p)):
        a, b = p[i], p[(i + 1) % len(p)]
        n += np.cross(a, b)
    k = int(np.argmax(np.abs(n)))
    u, v = [(1, 2), (2, 0), (0, 1)][k]
    q = p[:, [u, v]] * (1 if n[k] >= 0 else np.array([1, -1]))
    left, out = list(range(len(p))), []
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(left) > 3:
        best = None
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            area = cross(q[a], q[b], q[c])
            if area <= 1e-12:
                continue
            if any(o not in (a, b, c) and cross(q[a], q[b], q[o]) > 1e-12 and cross(q[b], q[c], q[o]) > 1e-12 and cross(q[c], q[a], q[o]) > 1e-12 for o in left):
                continue
            e = [np.linalg.norm(q[a] - q[b]), np.linalg.norm(q[b] - q[c]), np.linalg.norm(q[c] - q[a])]
            good = area / max(max(e) ** 2, 1e-12)
            if best is None or good > best[0]:
                best = (good, i)
        if best is None:  # a flat rest: fan
            for i in range(1, len(left) - 1):
                out.append((left[0], left[i], left[i + 1]))
            return out
        i = best[1]
        out.append((left[i - 1], left[i], left[(i + 1) % len(left)]))
        left.pop(i)
    out.append(tuple(left))
    return out


def _triangles(ids, verts):
    """corner numbers of all triangles. ids = PolygonVertexIndex"""
    ends = np.nonzero(ids < 0)[0]
    starts = np.concatenate([[0], ends[:-1] + 1])
    size = ends - starts + 1
    vertex = np.where(ids < 0, -ids - 1, ids)
    tris = []
    s3 = starts[size == 3]
    if len(s3):
        tris.append(np.stack([s3, s3 + 1, s3 + 2], 1))
    s4 = starts[size == 4]
    if len(s4):
        a, b, c, d = (verts[vertex[s4 + i]] for i in range(4))
        n1 = np.einsum("ij,ij->i", np.cross(b - a, c - a), np.cross(c - a, d - a))  # both halves look the same way?
        n2 = np.einsum("ij,ij->i", np.cross(c - b, d - b), np.cross(d - b, a - b))
        other = (n1 < 0) & (n2 >= 0)
        s, o = s4[~other], s4[other]
        tris += [np.stack([s, s + 1, s + 2], 1), np.stack([s, s + 2, s + 3], 1), np.stack([o + 1, o + 2, o + 3], 1), np.stack([o + 1, o + 3, o], 1)]
    for s, n in zip(starts[size > 4], size[size > 4]):
        tris.append(np.array([[s + i for i in t] for t in _ears(verts[vertex[s:s + n]])]))
    poly = np.repeat(np.arange(len(starts)), size)
    return (np.concatenate(tris) if tris else np.zeros((0, 3), int)), vertex, poly


def read_fbx(path):
    """[{name, pos (n,3,3), nrm (n,3,3), uv (n,3,2)}] in studs, Roblox axes, place = as in the file"""
    top = parse(open(path, "rb").read())
    unit = 1.0
    if top.one("GlobalSettings"):
        v = _props70(top.one("GlobalSettings")).get("UnitScaleFactor")
        unit = float(v[0]) if v else 1.0
    out_m = _mat(np.diag([-1.0, 1.0, -1.0])) @ _mat(np.eye(3) * unit / 100)
    by_id, kids = {}, {}
    for o in top.one("Objects").kids:
        if o.props:
            by_id[int(o.props[0])] = o
    for c in top.one("Connections").all("C"):
        kids.setdefault(int(c.props[2]), []).append(int(c.props[1]))
    out = []

    def walk(i, up):
        n = by_id[i]
        p = _props70(n)
        world = up @ _local(p)
        for k in kids.get(i, []):
            g = by_id.get(k)
            if g is None or g.name != "Geometry" or g.one("Vertices") is None or g.one("PolygonVertexIndex") is None:
                continue
            verts = np.asarray(g.one("Vertices").props[0], float).reshape(-1, 3)
            tri, vertex, poly = _triangles(np.asarray(g.one("PolygonVertexIndex").props[0]).astype(np.int64), verts)
            if not len(tri):
                continue
            m = out_m @ world @ _geometric(p)
            corner = np.arange(len(vertex))
            nrm = _layer(g.one("LayerElementNormal"), "Normals", "NormalsIndex", 3, corner, vertex, poly)
            uv = _layer(g.one("LayerElementUV"), "UV", "UVIndex", 2, corner, vertex, poly)
            if np.linalg.det(m[:3, :3]) < 0:
                tri = tri[:, ::-1]
            pos = (verts @ m[:3, :3].T + m[:3, 3])[vertex][tri]
            flat = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
            long = np.linalg.norm(flat, axis=1)
            keep = long > 1e-12
            flat = np.repeat((flat / np.maximum(long, 1e-12)[:, None])[:, None], 3, 1)
            if nrm is None:
                N = flat
            else:
                N = (nrm @ np.linalg.inv(m[:3, :3]))[tri]
                l = np.linalg.norm(N, axis=2, keepdims=True)
                N = np.where(l > 1e-9, N / np.maximum(l, 1e-9), flat)
            U = np.zeros((len(tri), 3, 2)) if uv is None else np.stack([uv[:, 0], 1 - uv[:, 1]], 1)[tri]
            out.append({"name": n.props[1].split(b"\0")[0].decode("utf8", "replace"), "pos": pos[keep], "nrm": N[keep], "uv": U[keep]})
        for k in kids.get(i, []):
            if k in by_id and by_id[k].name == "Model":
                walk(k, world)

    for i in kids.get(0, []):
        if i in by_id and by_id[i].name == "Model":
            walk(i, np.eye(4))
    return out


# ---------------------------------------------------------------- normals for meshes that only have corners and faces
def crease_normals(pos, angle=35):
    """smooth over soft edges, hard over edges sharper than `angle` degrees"""
    n = len(pos)
    face = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0])
    unit = face / np.maximum(np.linalg.norm(face, axis=1), 1e-12)[:, None]
    span = max(float(np.ptp(pos.reshape(-1, 3), axis=0).max()), 1e-9)
    _, at = np.unique(np.round(pos.reshape(-1, 3) / span * 20000).astype(np.int64), axis=0, return_inverse=True)
    at = at.reshape(-1)
    order = np.argsort(at, kind="stable")
    cut = np.nonzero(np.diff(at[order]))[0] + 1
    out, limit = np.zeros((n * 3, 3)), np.cos(np.radians(angle))
    e = [pos[:, (i + 1) % 3] - pos[:, i] for i in range(3)]
    l = [np.maximum(np.linalg.norm(x, axis=1), 1e-12) for x in e]
    weight = np.stack([np.arccos(np.clip(np.einsum("ij,ij->i", e[i], -e[i - 1]) / l[i] / l[i - 1], -1, 1)) for i in range(3)], 1).reshape(-1)
    for g in np.split(order, cut):
        u = unit[g // 3]
        out[g] = ((u @ u.T >= limit) * weight[g][None]) @ u
    l = np.linalg.norm(out, axis=1, keepdims=True)
    return np.where(l > 1e-9, out / np.maximum(l, 1e-9), np.repeat(unit, 3, 0)).reshape(n, 3, 3)


# ---------------------------------------------------------------- .mesh
def box(pos):
    p = pos.reshape(-1, 3)
    return p.min(0), p.max(0)


def write_mesh(path, pos, nrm, uv, centre=True, scale=1.0):
    """returns (size, at): box of the mesh in studs, its middle before it was moved to 0"""
    lo, hi = box(pos)
    at = (lo + hi) / 2 if centre else np.zeros(3)
    v = np.concatenate([(pos.reshape(-1, 3) - at) * scale, nrm.reshape(-1, 3), uv.reshape(-1, 2)], 1).astype("<f4")
    v[:, 3:6] = np.round(v[:, 3:6], 4)
    v += 0.0  # no minus zero
    rows, index = np.unique(v, axis=0, return_inverse=True)
    n = len(rows)
    rec = np.zeros(n, dtype=[("f", "<f4", 8), ("t", "u1", 4), ("c", "u1", 4)])
    rec["f"], rec["t"], rec["c"] = rows, (127, 127, 127, 255), 255
    face = index.reshape(-1, 3).astype("<u4")
    tmp = os.path.join(os.path.dirname(str(path)) or ".", f".{os.path.basename(str(path))}.{os.getpid()}")  # nobody may read half a file
    with open(tmp, "wb") as f:
        f.write(b"version 2.00\n" + struct.pack("<HBBII", 12, 40, 12, n, len(face)) + rec.tobytes() + face.tobytes())
    os.replace(tmp, path)
    return hi - lo, at


def read_mesh(path):
    """(rows x y z nx ny nz u v, triangles) of a version 2.00 file"""
    d = open(path, "rb").read()
    p = d.index(b"\n") + 1
    head, size, _, nv, nf = struct.unpack_from("<HBBII", d, p)
    p += head
    v = np.frombuffer(d, "u1", nv * size, p).reshape(nv, size)[:, :32].copy().view("<f4")
    f = np.frombuffer(d, "<u4", nf * 3, p + nv * size).reshape(-1, 3)
    return v, f


if __name__ == "__main__":
    import sys
    for f in sys.argv[1:]:
        print(f.split("/")[-1])
        for m in read_fbx(f):
            lo, hi = box(m["pos"])
            print("  %-28s %6d triangles  size %s  at %s" % (m["name"], len(m["pos"]), np.round(hi - lo, 3), np.round((lo + hi) / 2, 3)))
