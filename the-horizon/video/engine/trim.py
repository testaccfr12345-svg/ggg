import struct, sys, json, collections, os
import numpy as np, zstandard
sys.dont_write_bytecode = True
sys.path.insert(0, '/home/user/ggg/the-horizon/tools')
from rbxl_read import chunks

ZC = zstandard.ZstdCompressor(level=3)

def u32(b, p): return struct.unpack_from('<I', b, p)[0]
def ide(b, p, n):
    a = np.frombuffer(b, np.uint8, 4 * n, p).reshape(4, n).astype(np.uint32)
    v = (a[0] << 24) | (a[1] << 16) | (a[2] << 8) | a[3]
    return ((v >> 1).astype(np.int64) ^ -(v & 1).astype(np.int64)).astype(np.int32)
def ien(v):
    v = v.astype(np.int64); u = (((v << 1) ^ (v >> 31)) & 0xffffffff).astype(np.uint32)
    return np.stack([u >> 24, (u >> 16) & 255, (u >> 8) & 255, u & 255]).astype(np.uint8).tobytes()
def refs(b, p, n): return np.cumsum(ide(b, p, n).astype(np.int64))
def rfs(v): return ien(np.diff(v, prepend=0)) if len(v) else b''
def fl(b, p, n):
    a = np.frombuffer(b, np.uint8, 4 * n, p).reshape(4, n).astype(np.uint32)
    v = (a[0] << 24) | (a[1] << 16) | (a[2] << 8) | a[3]
    return ((v >> 1) | (v << 31)).astype(np.uint32).view(np.float32)

IL = {3: [4], 4: [4], 6: [4, 4], 7: [4] * 4, 11: [4], 12: [4] * 3, 13: [4] * 2, 14: [4] * 3, 18: [4], 24: [4] * 4, 26: [1] * 3, 27: [8], 28: [4], 31: [16], 33: [8], 2: [1], 9: [1], 10: [1]}
RAW = {5: 8, 8: 24, 20: 6, 23: 8}

def cframes(b, p, n, keep, quat=False):
    out = []; q = p; pos = []
    for i in range(n):
        s = q; q += 1
        if b[s] == 0: q += 16 if quat else 36
        if keep is not None and keep[i]: out.append(b[s:q])
    v = b[q:q + 12 * n]
    return b''.join(out), v, q + 12 * n
def inter(b, p, n, w, keep):
    a = np.frombuffer(b, np.uint8, w * n, p).reshape(w, n)
    return a[:, keep].tobytes(), p + w * n
def var(b, p, n, keep, size):
    out = []
    for i in range(n):
        q = p + size(b, p)
        if keep[i]: out.append(b[p:q])
        p = q
    return b''.join(out), p

def pp(b, p): return 1 + (0 if not b[p] & 1 else 24 if b[p] & 2 else 20)
def font(b, p):
    q = p; q += 4 + u32(b, q); q += 3; q += 4 + u32(b, q); return q - p

def fprop(t, b, p, n, keep, alive):
    k = int(keep.sum())
    if t in (1, 29): return var(b, p, n, keep, lambda b, p: 4 + u32(b, p))[0]
    if t in IL:
        out = b''
        for w in IL[t]:
            o, p = inter(b, p, n, w, keep); out += o
        return out
    if t in RAW:
        a = np.frombuffer(b, np.uint8, RAW[t] * n, p).reshape(n, RAW[t]); return a[keep].tobytes()
    if t in (16, 17):
        o, v, e = cframes(b, p, n, keep, t == 17)
        for i in range(3): o += inter(v, 4 * n * i, n, 4, keep)[0]
        return o
    if t == 19:
        r = refs(b, p, n)[keep]; r = np.where(alive(r), r, -1); return rfs(r)
    if t == 21: return var(b, p, n, keep, lambda b, p: 4 + 12 * u32(b, p))[0]
    if t == 22: return var(b, p, n, keep, lambda b, p: 4 + 20 * u32(b, p))[0]
    if t == 25: return var(b, p, n, keep, pp)[0]
    if t == 30:
        assert b[p] == 16
        o, v, e = cframes(b, p + 1, n, keep)
        for i in range(3): o += inter(v, 4 * n * i, n, 4, keep)[0]
        assert b[e] == 2
        return b'\x10' + o + b'\x02' + np.frombuffer(b, np.uint8, n, e + 1)[keep].tobytes()
    if t == 32: return var(b, p, n, keep, font)[0]
    if t == 34:
        st = ide(b, p, n); p += 4 * n
        nu = u32(b, p); p += 4; uk = keep[st == 1]; assert nu == len(uk), (nu, len(uk))
        us, p = var(b, p, nu, uk, lambda b, p: 4 + u32(b, p))
        no = u32(b, p); p += 4; ok = keep[st == 2]; o = b''
        if no:
            r = refs(b, p, no); p += 4 * no; r = r[ok]; o = rfs(np.where(alive(r), r, -1))
        ne = u32(b, p); assert ne == 0
        return ien(st[keep]) + struct.pack('<I', int(uk.sum())) + us + struct.pack('<I', int(ok.sum())) + o + struct.pack('<I', 0)
    raise ValueError('type %d' % t)

class Place:
    def __init__(s, path):
        s.head = open(path, 'rb').read(32); s.ch = list(chunks(open(path, 'rb').read()))
        s.cls = {}; s.parent = {}; s.name = {}; s.pos = {}; s.size = {}
        for nm, b in s.ch:
            if nm == b'INST':
                cid = struct.unpack_from('<i', b, 0)[0]; l = u32(b, 4); c = b[8:8 + l].decode(); q = 8 + l
                sv = b[q]; n = u32(b, q + 1); s.cls[cid] = (c, refs(b, q + 5, n), sv, b[q + 5 + 4 * n:])
            elif nm == b'PROP':
                cid = struct.unpack_from('<i', b, 0)[0]; l = u32(b, 4); pn = b[8:8 + l]; t = b[8 + l]; q = 9 + l
                ids = s.cls[cid][1]; n = len(ids)
                if pn == b'Name':
                    for r in ids.tolist(): k = u32(b, q); s.name[r] = b[q + 4:q + 4 + k].decode('utf8', 'replace'); q += 4 + k
                elif pn == b'CFrame' and t == 16:
                    _, v, _ = cframes(b, q, n, None); a = [fl(v, 4 * n * i, n) for i in range(3)]
                    for r, x, y, z in zip(ids.tolist(), *[c.tolist() for c in a]): s.pos[r] = (x, y, z)
            elif nm == b'PRNT':
                n = u32(b, 1); a = refs(b, 5, n); c = refs(b, 5 + 4 * n, n); s.parent = dict(zip(a.tolist(), c.tolist())); s.order = a
        s.kids = collections.defaultdict(list)
        for r in s.order.tolist(): s.kids[s.parent[r]].append(r)
        s.klass = {r: c for c, ids, _, _ in s.cls.values() for r in ids.tolist()}
    def sub(s, r):
        st = [r]
        while st: x = st.pop(); yield x; st += s.kids[x]
    def path(s, r):
        o = []
        while r in s.name or r in s.klass: o.append(s.name.get(r, '?')); r = s.parent.get(r, -1)
        return '/'.join(o[::-1])
    def write(s, out, drop, edit=None):
        drop = set(drop); mx = max(s.klass) + 1; al = np.ones(mx + 1, bool); al[list(drop)] = False
        alive = lambda r: np.where(r < 0, False, al[np.maximum(r, 0)])
        body = b''; parts = []; kc = 0; ki = 0; gone = set()
        def put(nm, b):
            if nm == b'END\x00': parts.append(nm + struct.pack('<III', 0, len(b), 0) + b); return
            c = ZC.compress(b); parts.append(nm + struct.pack('<III', len(c), len(b), 0) + c)
        for nm, b in s.ch:
            if nm == b'INST':
                cid = struct.unpack_from('<i', b, 0)[0]; c, ids, sv, mk = s.cls[cid]; keep = al[ids]
                if not keep.any(): gone.add(cid); continue
                l = u32(b, 4); m = np.frombuffer(mk, np.uint8)[keep].tobytes() if sv else mk
                put(nm, b[:8 + l] + bytes([sv]) + struct.pack('<I', int(keep.sum())) + rfs(ids[keep]) + m); kc += 1; ki += int(keep.sum())
            elif nm == b'PROP':
                cid = struct.unpack_from('<i', b, 0)[0]
                if cid in gone: continue
                l = u32(b, 4); t = b[8 + l]; ids = s.cls[cid][1]; pn = b[8:8 + l].decode(); keep = al[ids]
                e = edit and edit(s.cls[cid][0], pn, t, ids, b, 9 + l)
                if e is not None: b = b[:9 + l] + e
                put(nm, b if keep.all() and t not in (19, 34) else b[:9 + l] + fprop(t, b, 9 + l, len(ids), keep, alive))
            elif nm == b'PRNT':
                k = al[s.order]; a = s.order[k]; p = np.array([s.parent[r] for r in a.tolist()], np.int64)
                put(nm, b'\0' + struct.pack('<I', len(a)) + rfs(a) + rfs(p))
            else: put(nm, b)
        h = bytearray(s.head); struct.pack_into('<ii', h, 16, kc, ki)
        open(out, 'wb').write(bytes(h) + b''.join(parts)); return ki

def cut_ground(idx, raw, x0, x1, z0, z1):
    I = np.fromfile(idx, np.int64).reshape(-1, 5); S = np.memmap(raw, np.uint8, 'r')
    k = (I[:, 0] * 128 >= x0 - 127) & (I[:, 0] * 128 < x1) & (I[:, 2] * 128 >= z0 - 127) & (I[:, 2] * 128 < z1)
    out = [b'\x01\x05']; last = np.zeros(3, np.int64)
    for cx, cy, cz, o, l in I[k].tolist():
        c = np.array([cx, cy, cz]); d = (c - last).astype('>i4'); last = c
        out.append(np.frombuffer(d.tobytes(), np.uint8).reshape(3, 4).T.tobytes()); out.append(S[o + 12:o + l].tobytes())
    return b''.join(out), int(k.sum())
