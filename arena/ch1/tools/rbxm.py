"""rbxm.py: looks into Roblox's binary files (.rbxm models, .rbxl places) without an engine. It only reads.

  f = File("x.rbxl")
  f.values("MeshPart", "Name")       {number of the thing in the file: value}. Words, contents ("rbxassetid://1", None = empty) and Vector3
  f.words()                          every word and content of the file: (class, property, value)
  f.up                               {thing: the thing it lies in, -1 = top}
Format: github.com/rojo-rbx/rbx-dom/blob/master/docs/binary.md. One thing differs there: the kind of a Content is written like a whole number (address = 2 in the file), measured in files Roblox itself had saved.
"""
import ctypes, struct
from pathlib import Path

import numpy as np

WORD, VECTOR3, CONTENT = 0x01, 0x0E, 0x22
ZSTD = b"\x28\xb5\x2f\xfd"


def _library(name):
    try:
        return ctypes.CDLL(name)
    except OSError:
        raise ValueError(f"{name} is missing on this computer (apt-get install liblz4-1 libzstd1)")


def _unpack(raw, size):
    out = ctypes.create_string_buffer(size)
    if raw[:4] == ZSTD:
        f = _library("libzstd.so.1").ZSTD_decompress
        f.restype = ctypes.c_size_t
        n = f(out, ctypes.c_size_t(size), raw, ctypes.c_size_t(len(raw)))
    else:
        n = _library("liblz4.so.1").LZ4_decompress_safe(raw, out, len(raw), size)
    if n != size:
        raise ValueError("a part of the file is broken")
    return out.raw


def _word(b, p):
    n = struct.unpack_from("<I", b, p)[0]
    if p + 4 + n > len(b):
        raise ValueError("a word is longer than the file")
    return b[p + 4:p + 4 + n], p + 4 + n


def _columns(b, p, n):
    """n numbers of 4 bytes whose first bytes come first, then all second bytes ..."""
    return np.frombuffer(b, "u1", 4 * n, p).reshape(4, n).T.copy().view(">u4").reshape(n).astype(np.int64)


def _whole(b, p, n):
    a = _columns(b, p, n)
    return (a >> 1) ^ -(a & 1)


def _floats(b, p, n):
    a = _columns(b, p, n)
    return ((a >> 1) | ((a & 1) << 31)).astype("<u4").view("<f4")


def _things(b, p, n):
    return [int(x) for x in np.cumsum(_whole(b, p, n))]


class File:
    def __init__(s, path):
        d = Path(path).read_bytes()
        if d[:8] != b"<roblox!":
            raise ValueError("not a binary Roblox file" + (", but the text form (.rbxmx .rbxlx)" if d[:8].startswith(b"<roblox") else ""))
        s.classes, s.props, s.up, s._kept = {}, [], {}, {}
        p, whole = 32, False
        while p + 16 <= len(d):
            name = d[p:p + 4].rstrip(b"\0")
            packed, size = struct.unpack_from("<II", d, p + 4)
            p += 16
            raw = d[p:p + (packed or size)]
            p += packed or size
            if name == b"END":
                whole = True
                break
            if name not in (b"INST", b"PROP", b"PRNT"):
                continue
            b = _unpack(raw, size) if packed else raw
            if name == b"INST":
                i = struct.unpack_from("<I", b)[0]
                c, q = _word(b, 4)
                n = struct.unpack_from("<I", b, q + 1)[0]
                s.classes[i] = (c.decode(), _things(b, q + 5, n))
            elif name == b"PROP":
                i = struct.unpack_from("<I", b)[0]
                k, q = _word(b, 4)
                s.props.append((s.classes[i][0], s.classes[i][1], k.decode(), b[q], b, q + 1))
            else:
                n = struct.unpack_from("<I", b, 1)[0]
                s.up = dict(zip(_things(b, 5, n), _things(b, 5 + 4 * n, n)))
        if not whole:
            raise ValueError("the file ends too early")

    def _read(s, x):
        cls, things, prop, kind, b, p = x
        n = len(things)
        if kind == WORD:
            out = []
            for _ in range(n):
                v, p = _word(b, p)
                out.append(v)
            return out
        if kind == CONTENT:
            what = _whole(b, p, n)
            m = struct.unpack_from("<I", b, p + 4 * n)[0]
            p, out = p + 4 * n + 4, []
            for _ in range(m):
                v, p = _word(b, p)
                out.append(v)
            out = iter(out)
            return [next(out) if k == 1 else None for k in what]
        if kind == VECTOR3:
            return [tuple(float(v) for v in r) for r in np.stack([_floats(b, p + 4 * n * i, n) for i in range(3)], 1)]
        return None

    def values(s, cls, *names):
        """the first of these properties the class has: {thing: value}"""
        for want in names:
            for x in s.props:
                if x[0] == cls and x[2] == want:
                    v = s._read(x)
                    if v is not None:
                        return {t: w.decode("utf8", "replace") if isinstance(w, bytes) else w for t, w in zip(x[1], v)}
        return {}

    def words(s):
        for x in s.props:
            if x[3] in (WORD, CONTENT):
                for v in s._read(x):
                    if v:
                        yield x[0], x[2], v.decode("utf8", "replace")
