"""make.py: python people/kit/make.py <WHO> [more] [--quick] [--no-pictures] [--view face,front,side,back] [--out folder]
Turns people/<WHO>/person.json (+ extra.py) into: <WHO>.fbx, <WHO>_C/_N/_R.png, <WHO>_F.png (faces), sizes and weld places in person.json
and one picture <WHO>_look.png (face, front, side, back) + <WHO>_faces.png (three expressions).
--quick: half size textures, few samples, no FBX, only for looking."""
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
os.environ.setdefault("OPENBLAS_NUM_THREADS", "2")
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import argparse
import json
import time
import numpy as np
from PIL import Image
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
    size = d.get("texture", 1024) // (2 if quick else 1)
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
    blocks = {"Head": blend.head_mesh()[0]}
    blocks.update(blend.body_blocks(["Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"]))
    ao = blend.bake_ao(p, objs, blocks, 512 if not quick else 256, 24 if not quick else 8)
    log("soft shadow baked")
    C, N, R = core.paint_all(charts, size, p.seed, log if os.environ.get("KIT_LOG") else None)
    s = np.asarray(Image.fromarray(ao.astype(np.float32)).resize((size, size), Image.BICUBIC))
    s = np.clip(core.blur(s, 1.0 if quick else 1.6), 0, 1)
    dk = d.get("shadow", 0.55)
    C = np.clip(C, 0, 1) * (1 - dk + dk * np.clip(s * 1.10, 0, 1) ** 1.25)[..., None]
    f = lambda n: os.path.join(out, f"{who}_{n}.png")
    save = lambda q, n: Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f(n), compress_level=7)
    save(C, "C")
    save(N, "N")
    save(R, "R")
    face.sheet(d).save(f("F"), compress_level=7)
    log("painted")
    if not quick:
        blend.export(os.path.join(out, who + ".fbx"), objs)
        d["build"] = dict(fbx=who + ".fbx", textures={q: f"{who}_{q}.png" for q in "CNRF"}, triangles=tris, pixels_per_stud=round(k), hide=p.hide(), pieces={n: i for n, (o, i) in objs.items()})
        with open(os.path.join(out, "person.json"), "w") as q:
            q.write(tidy(d))
        log("FBX and person.json written")
    return p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("who", nargs="+")
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--no-pictures", action="store_true")
    ap.add_argument("--view", default="face,front,side,back")
    ap.add_argument("--out", help="other folder (for trials)")
    a = ap.parse_args()
    for who in a.who:
        p = build(who, a.out, a.quick)
        if a.no_pictures:
            continue
        out = a.out or p.dir
        blend.start()
        piv, cam = blend.studio()
        bpy.data.objects["Floor"].hide_render = True
        s = show.Stand(who, out)
        q, spp = (0.6, 8) if a.quick else (1, 20)
        tmp = os.path.join(out, who + "_tmp.png")
        w, h = 420, 620
        for name, ims in (("look", [show.picture(piv, cam, v, w, h, spp, tmp, q, bool(p.d.get("hat"))) for v in a.view.split(",")]), ("faces", [])):
            if name == "faces":
                if a.quick:
                    continue
                w, h = 420, 420
                for e, m in (("open", "rest"), ("worry", "a"), ("hard", "hard")):
                    s.show(e, m)
                    ims.append(show.picture(piv, cam, "facefront", w, h, spp, tmp, q, bool(p.d.get("hat"))))
            b = Image.new("RGB", (w * len(ims), h), (52, 53, 57))
            for i, im in enumerate(ims):
                b.paste(im, (i * w, 0), im)
            b.save(os.path.join(out, f"{who}_{name}.png"))
        os.remove(tmp)
        log("pictures done")


if __name__ == "__main__":
    main()
