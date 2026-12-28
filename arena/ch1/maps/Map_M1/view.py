#!/usr/bin/env python3
"""view.py OUT.jpg EYE LOOK [W H] [day|night] [rope,shutter,..] : a picture of the finished map in a few seconds, without the engine. EYE and LOOK = x,y,z, or EYE = a name of CAMS (P05_stairs).
It builds the map with the real build step in the simulated world (tests/world.py) and draws every part, mesh and picture, faces from their right side only: good for places, sizes, holes, missing faces.
Light: day = flat, night = the lamps of the map without shadows. The words at the end = flags that are set. Not the look of the game: no wet shine, no rain, no glow."""
import ctypes, hashlib, json, math, os, pickle, subprocess, sys
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path[:0] = [str(HERE), str(CH1 / "tests"), str(CH1 / "tools")]
import core, meshes, world
import data as D
import dump
from PIL import Image
CACHE = core.SCRATCH / "runs/view"
LUA = """
function Inst:CreateMeshPartAsync(uri) local p = Instance.new("MeshPart") p.MeshId = uri return p end
function CFrame.fromMatrix(p, x, y, z) local r, u = x.Unit, y.Unit return mk(p, r, u, (z or cross(r, u)).Unit) end
function Inst:ScaleTo(k)
	local at, f = self:GetPivot(), k / (self._p.props.Scaled or 1)
	self._p.props.Scaled = k
	for _, p in self:GetDescendants() do
		if p:IsA("BasePart") then local rel = at:ToObjectSpace(p.CFrame) p.Size = p.Size * f p.CFrame = at * (CFrame.new(rel.Position * f) * rel.Rotation) end
	end
end
"""
OUT = """
local map = SS.Maps:FindFirstChild("%s")
local function num(...) local t = table.pack(...) for i = 1, t.n do t[i] = string.format("%%.4f", t[i] or 0) end return table.concat(t, " ") end
local function name(x) return x == nil and "" or realtype(x) == "string" and x or x.Name or tostring(x) end
local function flags(p) local s, x = {}, p while x and x ~= map do local f, k = x:GetAttribute("Flag"), x:GetAttribute("Kind") if f then table.insert(s, f .. ":" .. (k or x:GetAttribute("On") or "")) end x = x.Parent end return table.concat(s, ",") end
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") and (p._p.props.Transparency or 0) < 0.97 then
		local a = p:FindFirstChildOfClass("SurfaceAppearance")
		local c, ac = p._p.props.Color, a and a._p.props.Color
		rawprint("PART " .. table.concat({ p.ClassName, name(p._p.props.Shape), p._p.props.MeshId or "", a and a._p.props.ColorMap or "", a and name(a._p.props.AlphaMode) or "", name(p._p.props.Material), p._p.props.MaterialVariant or "", num(p.CFrame:GetComponents()), num(p.Size.X, p.Size.Y, p.Size.Z),
			num(c and c.R or 1, c and c.G or 1, c and c.B or 1, 1 - (p._p.props.Transparency or 0)), ac and num(ac.R, ac.G, ac.B) or "1 1 1", p._p.props.DoubleSided and "1" or "0", flags(p), p:GetFullName() }, "|"))
	end
end
"""
VARIANT = {}  # MaterialVariant -> (picture, tile), out of the build steps
for f in (CH1 / "build").glob("1*_*materials*.lua"):
    import re
    for m in re.finditer(r'\{\s*"(\w+)",\s*"\w+",\s*([\d.]+),\s*"(\w+)"', f.read_text()):
        VARIANT[m[1]] = (m[3] + "_C", float(m[2]))


def sets():
    """the step that makes Marco's shop inside (RS.Sets), in the same simulated world"""
    for l in (world.BUILD / "manifest.txt").read_text().splitlines():
        w = l.split()
        if w and w[0] == "40_film_sets.lua":
            data = {Path(x).name: json.loads((CH1.parents[1] / x).read_text()) for x in w[1:] if x.endswith(".json")}
            return "do local DATA = " + world.literal(data) + "\n" + world.KIT % (world.BUILD / "kit.lua").read_text() + "local mk = (function() " + (world.BUILD / "mapkit.lua").read_text() + "\nend)() mk(K)\n" + (world.BUILD / w[0]).read_text() + "\nend"
    return ""


def parts(map_name="Map_M1", part="m1"):
    out = [(CH1 / "tests/bot_world.luau").read_text().replace("LAG_VALUE", "0"), dump.MORE.replace('do local s, m = Instance', '--').replace("\nend\ndo local", "\nend\n--do local"), LUA] + [x.replace("function Inst:CreateMeshPartAsync() return Instance.new('MeshPart') end", "") for x in world.maps(part)] + [OUT % map_name]
    out.insert(4, sets())
    CACHE.mkdir(parents=True, exist_ok=True)
    text = "local rawprint = print\n" + "\n".join(out)
    key = hashlib.sha1(text.encode()).hexdigest()[:16]
    f = CACHE / f"{key}.txt"
    if not f.exists():
        s = CACHE / f"{key}.luau"
        s.write_text(text)
        r = subprocess.run([str(core.LUAU / "luau"), "-O1", str(s)], capture_output=True, text=True, timeout=300)
        rows = [l[5:] for l in r.stdout.splitlines() if l.startswith("PART ")]
        if r.returncode or not rows:
            sys.exit("it did not build: " + (r.stderr or r.stdout)[-1500:])
        f.write_text("\n".join(rows))
        s.unlink()
    return [l.split("|") for l in f.read_text().splitlines()]


CUBE = [((1, 0, 0), (0, 0, -1), (0, 1, 0)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)), ((0, 1, 0), (1, 0, 0), (0, 0, -1)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (-1, 0, 0), (0, 1, 0))]


def shape(cls, kind, size, tile):
    """triangles of a plain part: (n, 3, 3) places, (n, 3, 2) picture"""
    s = np.array(size) / 2
    if cls == "WedgePart":
        v = np.array([(-1, -1, -1), (1, -1, -1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)]) * s
        f = [(0, 1, 5), (0, 5, 4), (2, 4, 5), (2, 5, 3), (0, 4, 2), (1, 3, 5), (0, 2, 3), (0, 3, 1)]
        t = v[np.array(f)][:, ::-1]
        return t, t[..., [0, 2]] / tile
    if kind == "Cylinder":
        a = np.linspace(0, 2 * math.pi, 13)
        r = np.stack([np.cos(a) * s[1], np.sin(a) * s[2]], 1)
        t = []
        for i in range(12):
            p, q = r[i], r[i + 1]
            A, B, C, E = (-s[0], *p), (-s[0], *q), (s[0], *p), (s[0], *q)
            t += [(A, C, B), (B, C, E), ((-s[0], 0, 0), A, B), ((s[0], 0, 0), E, C)]
        t = np.array(t, float)
        t = t if np.cross(t[0, 1] - t[0, 0], t[0, 2] - t[0, 0]) @ np.array([0, *(r[0] + r[1])]) > 0 else t[:, ::-1]
        return t, t[..., :2] / tile
    T, U = [], []
    for n, a, b in CUBE:
        n, a, b = np.array(n), np.array(a), np.array(b)
        q = [(n + i * a + j * b) * s for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        w, h = abs(a) @ s, abs(b) @ s
        uv = [(i * w / tile, -j * h / tile) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        T += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        U += [(uv[0], uv[1], uv[2]), (uv[0], uv[2], uv[3])]
    T = np.array(T, float)
    if np.cross(T[0, 1] - T[0, 0], T[0, 2] - T[0, 0])[0] < 0:
        T, U = T[:, ::-1], np.array(U)[:, ::-1]
    return T, np.array(U, float)


class Tex(ctypes.Structure):
    _fields_ = [("w", ctypes.c_int), ("h", ctypes.c_int), ("p", ctypes.c_void_p)]


def lib():
    so = CACHE / ("view_%s.so" % hashlib.sha1((HERE / "view.c").read_bytes()).hexdigest()[:10])
    CACHE.mkdir(parents=True, exist_ok=True)
    if not so.exists():
        subprocess.run(["gcc", "-O2", "-shared", "-fPIC", "-o", str(so), str(HERE / "view.c"), "-lm"], check=True)
    return ctypes.CDLL(str(so))


def on(flags, state):
    """is this part there, with these flags set? None = as built, else what its kind does"""
    for f in filter(None, flags.split(",")):
        n, k = f.split(":")
        have = (n[1:] not in state) if n[0] == "!" else n in state
        if k in ("hide", "item", "shutter", "slide") and have or k == "show" and not have or k == "car" and not have:
            return False
    return True


pics, plist, seen = {}, [], {}  # pictures and meshes stay for the next picture


def picture(eye, look, W=896, H=414, night=True, state=(), rows=None, near=130):
    ids = json.loads((CH1 / "assets/ids.json").read_text())
    names = {str(int(v["id"])): k for k, v in ids.items()}
    rows = rows or parts()
    eye, look = np.array(eye, float), np.array(look, float)
    f = (look - eye) / np.linalg.norm(look - eye)
    r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    cam = np.concatenate([eye, r, u, f]).astype(np.float32)
    tris, nrm, col, tex, flag = [], [], [], [], []

    def pic(i):
        if i not in pics:
            p = next((core.STORE / f"{i}{e}" for e in (".png", ".jpg", ".jpeg") if (core.STORE / f"{i}{e}").exists()), None)
            pics[i] = -1
            if p:
                im = Image.open(p).convert("RGBA")
                im = im.resize((512, 512)) if im.size[0] > 512 else im
                plist.append(np.asarray(im).copy())
                pics[i] = len(plist) - 1
        return pics[i]

    for cls, kind, mesh, cmap, alpha, mat, var, cf, size, color, tint, both, flags, full in rows:
        if not on(flags, state):
            continue
        c = [float(x) for x in cf.split()]
        at, R, s = np.array(c[:3]), np.array(c[3:]).reshape(3, 3), [float(x) for x in size.split()]
        if np.linalg.norm(at - eye) - np.linalg.norm(s) / 2 > near or (at - eye) @ f < -np.linalg.norm(s) / 2 - 0.5:
            continue
        rgba = [float(x) for x in color.split()]
        t = -1
        if cls == "MeshPart":
            i = "".join(ch for ch in mesh if ch.isdigit())
            if i not in seen:
                v, tr = meshes.read_mesh(core.STORE / f"{i}.mesh")
                seen[i] = np.array(v, float), np.array(tr, int)
            v, tr = seen[i]
            box = np.maximum(v[:, :3].max(0) - v[:, :3].min(0), 1e-6)
            k = np.where(np.array(s) > 1e-5, np.array(s) / box, 1)
            T, U = (v[:, :3] * k)[tr], v[:, 6:8][tr]
            i = "".join(ch for ch in cmap if ch.isdigit())
            if i:
                t = pic(i)
                q = [float(x) for x in tint.split()]
                rgba = [*q, rgba[3] if alpha != "Transparency" else 1]
        else:
            tile = 1.0
            if var in VARIANT:
                t = pic(str(int(ids[VARIANT[var][0]]["id"])))
                tile = VARIANT[var][1]
            T, U = shape(cls, kind, s, tile)
        P = T @ R.T + at
        n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
        ln = np.linalg.norm(n, axis=1)
        good = ln > 1e-10
        P, U, n = P[good], U[good], n[good] / ln[good, None]
        fl = (1 if mat == "Neon" else 0) | (2 if both == "1" else 0) | (4 if alpha == "Transparency" or rgba[3] < 0.95 else 0)
        tris.append(np.concatenate([P, U], -1)); nrm.append(n)
        col.append(np.tile(rgba, (len(P), 1))); tex.append(np.full(len(P), t)); flag.append(np.full(len(P), fl))
    order = np.argsort(np.concatenate(flag) & 4, kind="stable")
    A = lambda x, ty: np.ascontiguousarray(np.concatenate(x)[order].astype(ty))
    tris, nrm, col, tex, flag = A(tris, np.float32), A(nrm, np.float32), A(col, np.float32), A(tex, np.int32), A(flag, np.int32)
    TX = (Tex * max(1, len(plist)))(*[Tex(p.shape[1], p.shape[0], p.ctypes.data) for p in plist])
    Z, C, N, E = np.zeros((H, W), np.float32), np.zeros((H, W, 3), np.float32), np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.float32)
    ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p)
    foc = H / 2 / math.tan(math.radians(35))
    lib().draw(W, H, ctypes.c_float(foc), ptr(cam), len(tris), ptr(tris), ptr(nrm), ptr(col), ptr(tex), ptr(flag), TX, ptr(Z), ptr(C), ptr(N), ptr(E))
    hit = Z > 0
    px, py = np.meshgrid(np.arange(W) + 0.5 - W / 2, H / 2 - np.arange(H) - 0.5)
    d = 1 / np.maximum(Z, 1e-6)
    pos = eye + (px[..., None] * r + py[..., None] * u) / foc * d[..., None] + d[..., None] * f
    lin = np.clip(C, 0, 1) ** 2.2
    if night:
        L = np.zeros_like(C) + np.array([0.045, 0.055, 0.075])
        zone = next((z[0] for z in D.ZONES if z[1] <= eye[0] <= z[2] and z[3] <= eye[2] <= z[4]), "Street")
        burn = set(D.BURN[zone].split())
        for i, _, p, c, b, rg, an, aim, _, _, _, _ in D.LAMPS:
            if i not in burn or D.LAMP_FLAG.get(i, None) not in (None, *state):
                continue
            v = np.array(p) - pos
            ds = np.linalg.norm(v, axis=-1)
            v /= np.maximum(ds, 1e-6)[..., None]
            w = np.clip(1 - (ds / rg) ** 2, 0, 1) ** 2 * np.clip((v * N).sum(-1), 0, 1) * b * 0.55
            if an:
                a = np.array(aim, float); a /= np.linalg.norm(a)
                w *= np.clip((-(v @ a) - math.cos(math.radians(an / 2))) / 0.15, 0, 1)
            L += w[..., None] * (np.array(c) / 255) ** 2.2
        I = lin * L * 2.2
        sky = np.array([0.012, 0.016, 0.026])
    else:
        k = np.array([0.45, 0.78, -0.43])
        I = lin * (0.55 + 0.6 * np.clip(N @ k, 0, 1) + 0.15 * np.clip(-(N @ k), 0, 1))[..., None]
        sky = np.array([0.32, 0.38, 0.48])
    I = np.where((E > 0)[..., None], lin * 1.3, I)
    fog = np.clip((d - 40) / 260, 0, 0.6)[..., None]
    I = np.where(hit[..., None], I * (1 - fog) + sky * fog, sky)
    return Image.fromarray((np.clip(I, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8))


def main():
    a = sys.argv[1:]
    out, a = a[0], a[1:]
    nums = lambda s: [float(x) for x in s.split(",")]
    if a[0] in D.CAMS:
        (eye, look), a = D.CAMS[a[0]], a[1:]
    else:
        eye, look, a = nums(a[0]), nums(a[1]), a[2:]
    W, H = (int(a[0]), int(a[1])) if len(a) > 1 and a[0].isdigit() else (896, 414)
    a = a[2:] if len(a) > 1 and a[0].isdigit() else a
    state = set(",".join(x for x in a if x not in ("day", "night")).split(",")) - {""}
    picture(eye, look, W, H, "day" not in a, state).save(out, quality=88)
    print(out)


if __name__ == "__main__":
    main()
