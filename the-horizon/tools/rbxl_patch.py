import struct, sys, json
sys.path.insert(0, '.')
import rbxl, zstandard
Z = zstandard.ZstdDecompressor()
def decomp(raw, clen, ulen):
    if clen == 0: return raw
    if raw[:4] == b'\x28\xb5\x2f\xfd': return Z.decompress(raw, max_output_size=ulen)
    return rbxl.lz4_block(raw, ulen)
def patch(src, dst, edits):
    data = open(src, 'rb').read()
    out = bytearray(data[:32])
    p = 32; classes = {}; done = set()
    while p < len(data):
        name = data[p:p+4]; clen, ulen = struct.unpack_from('<II', data, p+4)
        hdr = data[p:p+16]; n = clen if clen else ulen
        raw = data[p+16:p+16+n]; p += 16 + n
        if name in (b'INST', b'PROP'):
            body = decomp(raw, clen, ulen)
            if name == b'INST':
                cid, = struct.unpack_from('<i', body, 0); l, = struct.unpack_from('<I', body, 4)
                q = 8 + l + 1; cnt, = struct.unpack_from('<I', body, q); q += 4
                ids = rbxl.untransform_i32(body[q:q+4*cnt], cnt); acc = 0; real = []
                for d in ids: acc += d; real.append(acc)
                classes[cid] = real
            else:
                cid, = struct.unpack_from('<i', body, 0); l, = struct.unpack_from('<I', body, 4)
                pname = body[8:8+l].decode(); typ = body[8+l]
                refs = classes.get(cid, [])
                if pname == 'Source' and typ == 1 and any(r in edits for r in refs):
                    q = 9 + l; vals = []
                    for _ in refs:
                        sl, = struct.unpack_from('<I', body, q); q += 4
                        vals.append(body[q:q+sl]); q += sl
                    nb = bytearray(body[:9+l])
                    for r, v in zip(refs, vals):
                        if r in edits:
                            v = edits[r].encode('utf-8'); done.add(r)
                        nb += struct.pack('<I', len(v)) + v
                    cz = zstandard.ZstdCompressor(level=6).compress(bytes(nb))
                    out += name + struct.pack('<III', len(cz), len(nb), 0) + cz
                    continue
        out += hdr + raw
        if name == b'END\x00':
            out += data[p:]; break
    open(dst, 'wb').write(out)
    return done
if __name__ == '__main__':
    edits = {int(k): open(v).read() for k, v in json.loads(sys.argv[3]).items()}
    print('patched', patch(sys.argv[1], sys.argv[2], edits))
