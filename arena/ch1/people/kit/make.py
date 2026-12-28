"""make.py: python people/kit/make.py <WHO> [--quick] [--no-pictures] [--view front,threequarter] [--faces]
Turns people/<WHO>/person.json (+ extra.py) into: <WHO>.fbx, <WHO>_C/_N/_R.png, <WHO>_F.png (faces), sizes and weld places in person.json
and pictures: _front _side _back _threequarter (700 px high) and _face (three expressions).
--quick: half size textures, few samples, only for looking. Big work files go to $KIT_WORK (default: a temp folder)."""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try:
    import bpy  # noqa
except ImportError:
    if os.environ.get("KIT_CHILD") or not os.path.exists(VENV):
        sys.exit("needs Blender as Python module: python3 -m venv X; X/bin/pip install bpy==5.3.1 numpy pillow; KIT_PYTHON=X/bin/python")
    sys.exit(subprocess.call(["nice", "-n", "10", VENV, os.path.abspath(__file__)] + sys.argv[1:], env=dict(os.environ, KIT_CHILD="1")))
os.environ.setdefault("OPENBLAS_NUM_THREADS", "2")
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import argparse
import json
import tempfile
import time
import numpy as np
from PIL import Image
import blend
import core
import face
from person import Person

T0 = time.time()


def log(*a):
    print(f"[{time.time() - T0:5.1f}]", *a, flush=True)


def tidy(d):
    """json that people can read: one line per wish"""
    def one(v):
        return json.dumps(v, ensure_ascii=False)
    L = []
    for k, v in d.items():
        if k in ("wear", "extras") and isinstance(v, list):
            L.append(f' "{k}": [\n' + ",\n".join("  " + one(q) for q in v) + "\n ]")
        elif k == "build":
            L.append(' "build": {\n' + ",\n".join(f'  "{a}": ' + ("{\n" + ",\n".join(f'   "{x}": {one(y)}' for x, y in b.items()) + "\n  }" if a == "pieces" else one(b)) for a, b in v.items()) + "\n }")
        else:
            L.append(f' "{k}": {one(v)}')
    return "{\n" + ",\n".join(L) + "\n}\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("who")
    ap.add_argument("--quick", action="store_true")
    ap.add_argument("--no-pictures", action="store_true")
    ap.add_argument("--view", default="front,side,back,threequarter,face")
    ap.add_argument("--out", help="other folder (for trials)")
    a = ap.parse_args()
    who = a.who
    p = Person(who)
    d = p.d
    out = a.out or p.dir
    os.makedirs(out, exist_ok=True)
    size = d.get("texture", 1024) // (2 if a.quick else 1)
    charts = list(p.charts.values())
    k = core.pack(charts, size)
    log(f"{who}: {len(p.pieces)} pieces, {len(charts)} charts, {k:.0f} pixels per stud")
    sc = blend.start()
    objs = blend.build(p, size)
    tris = sum(i["triangles"] for _, i in objs.values())
    if os.environ.get("KIT_LOG"):
        for n, q in p.pieces.items():
            t = {}
            for g in q["grids"]:
                t[g.chart.name] = t.get(g.chart.name, 0) + g.tris()
            log("  ", n, sorted(t.items(), key=lambda i: -i[1]))
    log("triangles", tris, {n: i["triangles"] for n, (o, i) in objs.items()})
    blocks = {"Head": blend.head_mesh()[0]}
    ao = blend.bake_ao(p, objs, blocks, 512 if not a.quick else 256, 24 if not a.quick else 8)
    log("soft shadow baked")
    C, N, R = core.paint_all(charts, size, p.seed, log if os.environ.get("KIT_LOG") else None)
    log("painted")
    s = np.asarray(Image.fromarray(ao.astype(np.float32)).resize((size, size), Image.BICUBIC))
    s = np.clip(core.blur(s, 1.0 if a.quick else 1.6), 0, 1)
    dk = d.get("shadow", 0.62)
    C = np.clip(C, 0, 1) * (1 - dk + dk * np.clip(s * 1.10, 0, 1) ** 1.25)[..., None]
    f = lambda n: os.path.join(out, f"{who}_{n}.png")
    save = lambda q, n: Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f(n), compress_level=7)
    save(C, "C")
    save(N, "N")
    save(R, "R")
    face.sheet(d).save(f("F"), compress_level=7)
    log("textures and faces saved")
    if not a.quick:
        blend.export(os.path.join(out, who + ".fbx"), objs)
        d["build"] = dict(fbx=who + ".fbx", textures={q: f"{who}_{q}.png" for q in "CNRF"}, triangles=tris, pixels_per_stud=round(k), hide=p.hide(), pieces={n: i for n, (o, i) in objs.items()})
        with open(os.path.join(out, "person.json"), "w") as q:
            q.write(tidy(d))
        log("FBX and person.json written")
    if a.no_pictures:
        return
    # ------------------------------------------------ pictures
    m = blend.material("Clothes", f("C"), f("N"), f("R"))
    skin = blend.material("Skin", color=p.skin, rough=0.62)
    fm = blend.material("Face", color=p.skin, over=f("F"), rough=0.62)
    for n, (o, i) in objs.items():
        o.data.materials.clear()
        o.data.materials.append(skin if n.startswith("Skin_") else m)
    for o in blocks.values():
        o.data.materials.append(skin)
    pl = blend.face_plates()
    for n, (o, i) in pl.items():
        o.data.materials.append(fm)

    def show(e, mo):
        for n, (o, i) in pl.items():
            o.hide_render = n not in ("Eyes_" + e, "Mouth_" + mo)
    piv, cam = blend.studio(18 if not a.quick else 6)
    q = 1 if not a.quick else 0.6
    show("open", "rest")
    V = dict(front=0, side=90, back=180, threequarter=-35)
    for v in a.view.split(","):
        if v in V:
            blend.look(piv, cam, V[v], (0, -0.42, 0), 17.5, 1.7, 92)
            blend.shoot(f(v), int(480 * q), int(700 * q))
            log("picture", v)
        elif v == "face":
            ims = []
            for (e, mo), t in zip(d.get("show", [["open", "rest"], ["worry", "a"], ["hard", "hard"]]), (-24, 0, 26)):
                show(e, mo)
                blend.look(piv, cam, t, (0, 1.50, 0), 6.2, 0.10, 88)
                ims.append(blend.shoot(f("tmp"), int(440 * q), int(480 * q)))
            os.remove(f("tmp"))
            b = Image.new("RGB", (sum(i.width for i in ims), ims[0].height))
            x = 0
            for i in ims:
                b.paste(i, (x, 0))
                x += i.width
            b.save(f("face"))
            show("open", "rest")
            log("picture face")
    log("done")


main()
