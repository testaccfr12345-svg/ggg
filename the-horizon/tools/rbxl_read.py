import struct, sys, zstandard
_Z = zstandard.ZstdDecompressor()
def lz4_block(src, size):
    dst = bytearray(); i = 0; n = len(src)
    while i < n:
        tok = src[i]; i += 1
        lit = tok >> 4
        if lit == 15:
            while True:
                b = src[i]; i += 1; lit += b
                if b != 255: break
        dst += src[i:i+lit]; i += lit
        if i >= n: break
        off = src[i] | (src[i+1] << 8); i += 2
        ml = tok & 15
        if ml == 15:
            while True:
                b = src[i]; i += 1; ml += b
                if b != 255: break
        ml += 4
        start = len(dst) - off
        for k in range(ml): dst.append(dst[start + k])
    return bytes(dst)
def chunks(data):
    assert data[:8] == b'<roblox!', data[:8]
    nclass, ninst = struct.unpack_from('<ii', data, 16)
    p = 32
    while p < len(data):
        name = data[p:p+4]; clen, ulen = struct.unpack_from('<II', data, p+4); p += 16
        if clen == 0:
            body = data[p:p+ulen]; p += ulen
        else:
            raw = data[p:p+clen]; p += clen
            if raw[:4] == b'\x28\xb5\x2f\xfd':
                body = _Z.decompress(raw, max_output_size=ulen)
            else:
                body = lz4_block(raw, ulen)
        yield name, body
        if name == b'END\x00': break
def untransform_i32(b, n):
    out = []
    for k in range(n):
        v = (b[k] << 24) | (b[k+n] << 16) | (b[k+2*n] << 8) | b[k+3*n]
        out.append((v >> 1) ^ -(v & 1))
    return out
def load(path):
    data = open(path, 'rb').read()
    classes = {}; inst_class = {}; props = {}; parent = {}; zstd = 0
    for name, body in chunks(data):
        if body is None:
            zstd += 1; continue
        if name == b'INST':
            cid, = struct.unpack_from('<i', body, 0); l, = struct.unpack_from('<I', body, 4)
            cname = body[8:8+l].decode(); q = 8 + l + 1
            cnt, = struct.unpack_from('<I', body, q); q += 4
            ids = untransform_i32(body[q:q+4*cnt], cnt); acc = 0; real = []
            for d in ids: acc += d; real.append(acc)
            classes[cid] = (cname, real)
            for r in real: inst_class[r] = cname
        elif name == b'PROP':
            cid, = struct.unpack_from('<i', body, 0); l, = struct.unpack_from('<I', body, 4)
            pname = body[8:8+l].decode(); q = 8 + l; typ = body[q]; q += 1
            if typ == 1 and pname in ('Name', 'Source'):
                vals = []
                for _ in classes[cid][1]:
                    sl, = struct.unpack_from('<I', body, q); q += 4
                    vals.append(body[q:q+sl].decode('utf-8', 'replace')); q += sl
                for r, v in zip(classes[cid][1], vals): props.setdefault(r, {})[pname] = v
        elif name == b'PRNT':
            cnt, = struct.unpack_from('<I', body, 1); q = 5
            a = untransform_i32(body[q:q+4*cnt], cnt); q += 4*cnt
            b = untransform_i32(body[q:q+4*cnt], cnt)
            x = 0; y = 0
            for i in range(cnt):
                x += a[i]; y += b[i]; parent[x] = y
    return inst_class, props, parent, zstd
if __name__ == '__main__':
    ic, pr, pa, z = load(sys.argv[1])
    def path(r):
        out = []
        while r is not None and r != -1:
            out.append(pr.get(r, {}).get('Name', ic.get(r, '?'))); r = pa.get(r)
        return '/'.join(reversed(out))
    print('instances', len(ic), 'zstd chunks', z)
    n = 0
    for r, c in ic.items():
        if c in ('Script', 'LocalScript', 'ModuleScript'):
            n += 1
            src = pr.get(r, {}).get('Source', '')
            print(c, path(r), len(src))
    print('scripts', n)
