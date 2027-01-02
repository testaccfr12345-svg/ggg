"""make.py: python people/kit/make.py <WHO> [more] [--quick] [--out folder] [--look folder]
Turns people/<WHO>/person.json (+ extra.py) into: <WHO>.fbx, <WHO>_C/_N/_R.png, <WHO>_F.png (faces), sizes and weld places in person.json (build).
--look folder: also two pictures there: <WHO>_look.png (face, front, side, back) and <WHO>_faces.png (three expressions).
--quick: small textures, few samples, no FBX, only for looking."""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try:
    import bpy
except ImportError:
    if os.environ.get("KIT_CHILD") or not os.path.exists(VENV):
        sys.exit("needs Blender as Python module: python3 -m venv X; X/bin/pip install bpy==5.3.1 numpy pillow; KIT_PYTHON=X/bin/python")
    sys.exit(subprocess.call(["nice", "-n", "10", VENV, os.path.abspath(__file__)] + sys.argv[1:], env=dict(os.environ, KIT_CHILD="1")))
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import argparse
import json
import time
import numpy as np
from PIL import Image, ImageFilter
import blend
import core
import face
import show
from person import Person

T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:5.1f}]", *a, flush=True)


def tidy(d):
    """json that people can read: one line per wish"""
    one = lambda v: json.dumps(v, ensure_ascii=False)
    L = []
    for k, v in d.items():
        if k in ("wear", "extras") and isinstance(v, list):
            L.append(f' "{k}": [\n' + ",\n".join("  " + one(q) for q in v) + "\n ]")
        elif k == "build":
            L.append(' "build": {\n' + ",\n".join(f'  "{a}": ' + ("{\n" + ",\n".join(f'   "{x}": {one(y)}' for x, y in b.items()) + "\n  }" if a == "pieces" else one(b)) for a, b in v.items()) + "\n }")
        else:
            L.append(f' "{k}": {one(v)}')
    return "{\n" + ",\n".join(L) + "\n}\n"


def build(who, out=None, quick=False):
    """FBX + pictures of one person. a fresh scene every time"""
    p = Person(who)
    d = p.d
    out = out or p.dir
    os.makedirs(out, exist_ok=True)
    size = d.get("texture", 1024) // (2 if quick else 1)  # clothes. the normals get half of it, the roughness a quarter: nobody sees more
    charts = list(p.charts.values())
    k = core.pack(charts, size)
    blend.start()
    objs = blend.build(p, size)
    tris = sum(i["triangles"] for _, i in objs.values())
    log(f"{who}: {len(p.pieces)} pieces, {tris} triangles, {len(charts)} charts, {k:.0f} pixels per stud")
    if os.environ.get("KIT_LOG"):
        for n, q in p.pieces.items():
            t = {}
            for g in q["grids"]:
                t[g.chart.name] = t.get(g.chart.name, 0) + g.tris()
            log("  ", n, sorted(t.items(), key=lambda i: -i[1]))
    C, N, R = core.paint_all(charts, size, p.seed, log if os.environ.get("KIT_LOG") else None)
    f = lambda n: os.path.join(out, f"{who}_{n}.png")
    b8 = lambda q: Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8))
    b8(C).quantize(256, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE).save(f("C"), compress_level=9)  # a third of the size, nobody sees it
    b8(N).reduce(2).filter(ImageFilter.GaussianBlur(0.8)).save(f("N"), compress_level=9)  # single threads would only flicker
    b8(R).reduce(4).convert("RGB").save(f("R"), compress_level=9)
    if not d.get("noface"):
        F_ = face.sheet(d)
        q = d.get("faces", 1024)
        (F_ if q == 1024 else F_.resize((q, q), Image.LANCZOS)).save(f("F"), compress_level=9)
    log("painted")
    if not quick:
        blend.export(os.path.join(out, who + ".fbx"), objs)
        d["build"] = dict(fbx=who + ".fbx", textures={q: f"{who}_{q}.png" for q in ("CNR" if d.get("noface") else "CNRF")}, triangles=tris, pixels_per_stud=round(k), hide=p.hide(), pieces={n: dict(i, glow=p.glow[n]) if n in p.glow else i for n, (o, i) in objs.items()})
        with open(os.path.join(out, "person.json"), "w") as q:
            q.write(tidy(d))
        log("FBX and person.json written")
        if out == p.dir:
            import subprocess
            subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "round.py"), "--in", who], check=True)  # soft edges like the R6 body of Roblox
    return p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("who", nargs="+")
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--out", help="other folder (for trials)")
    ap.add_argument("--look", help="folder for two pictures of everybody")
    a = ap.parse_args()
    for who in a.who:
        p = build(who, a.out, a.quick)
        if not a.look:
            continue
        os.makedirs(a.look, exist_ok=True)
        q, spp = (0.6, 8) if a.quick else (1, 20)
        s = show.studio([who], a.out, spp)[0]
        hat = bool(p.d.get("hat"))
        tmp = os.path.join(a.look, who + "_tmp.png")
        for name, w, h, views in (("look", 420, 620, [("open", "rest", v) for v in ("face", "front", "side", "back")]), ("faces", 420, 420, [("open", "rest", "facefront"), ("worry", "a", "facefront"), ("hard", "hard", "facefront")])):
            if name == "faces" and (a.quick or d_noface(p)):
                continue
            b = Image.new("RGB", (w * len(views), h), show.GREY)
            for i, (e, mo, v) in enumerate(views):
                s.show(e, mo)
                im = show.picture(v, w, h, spp, tmp, q, hat)
                b.paste(im, (i * w, 0), im)
            b.save(os.path.join(a.look, f"{who}_{name}.png"))
        os.remove(tmp)
        log("pictures done")


def d_noface(p):
    return bool(p.d.get("noface"))


if __name__ == "__main__":
    main()
