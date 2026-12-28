#!/usr/bin/env python3
"""run.py TEST [--place P.rbxl] [--secs N] [--all] [--shots 1,2.5,4]: runs tests/actors/TEST.lua on the server of the empty place without pictures, prints what went wrong
and draws the ways of all people from above into <scratch>/show/actors/TEST.png. The place: tools/build.py OUT.rbxl --map none
--shots = small pictures at these seconds, too: the test puts the camera with A.cam(from, to, degrees). They end up side by side in <scratch>/show/actors/TEST_shots.png"""
import argparse, colorsys, math, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
import core, play


def draw(prints, out, title):
    from PIL import Image, ImageDraw
    boxes, marks, trk = [], [], {}
    for l in prints:
        m = re.search(r"(BOX|MARK|TRK) (.+?)(?:  —  .*)?$", l)
        if not m:
            continue
        f = m[2].split("|")
        if m[1] == "BOX":
            boxes.append((f[0], *map(float, f[1:7])))
        elif m[1] == "MARK":
            marks.append((f[0], *map(float, f[1:4])))
        else:
            trk.setdefault(f[0], []).append((float(f[1]), float(f[2]), float(f[3]), float(f[4]), float(f[5]), *f[6:]))
    pts = [(p[1], p[3]) for t in trk.values() for p in t] or [(m[1], m[3]) for m in marks]
    if not pts:
        return None
    x0, x1 = min(p[0] for p in pts) - 8, max(p[0] for p in pts) + 8
    z0, z1 = min(p[1] for p in pts) - 8, max(p[1] for p in pts) + 8
    turn = (z1 - z0) > (x1 - x0) * 1.2  # long places lie on their side
    w, h = (z1 - z0, x1 - x0) if turn else (x1 - x0, z1 - z0)
    k = min(1500 / w, 1000 / h, 28)
    P = (lambda x, z: ((z - z0) * k, (x - x0) * k)) if turn else (lambda x, z: ((x - x0) * k, (z1 - z) * k))
    im = Image.new("RGB", (int(w * k), int(h * k) + 24 + 14 * len(trk)), (24, 24, 26))
    d = ImageDraw.Draw(im)
    for n, a, b, c, e, y0, y1 in boxes:
        q = [P(a, c), P(b, e)]
        d.rectangle([min(q[0][0], q[1][0]), min(q[0][1], q[1][1]), max(q[0][0], q[1][0]), max(q[0][1], q[1][1])], fill=(70, 68, 66) if y1 - y0 > 5 else (56, 60, 52), outline=(110, 108, 104))
    for n, x, y, z in marks:
        q = P(x, z)
        d.ellipse([q[0] - 2, q[1] - 2, q[0] + 2, q[1] + 2], outline=(150, 150, 150))
        d.text((q[0] + 3, q[1] + 2), n, fill=(130, 130, 130))
    for i, (n, t) in enumerate(sorted(trk.items())):
        col = tuple(int(255 * c) for c in colorsys.hsv_to_rgb((i * 0.381) % 1, 0.65, 1))
        for a, b in zip(t, t[1:]):
            if math.hypot(a[1] - b[1], a[3] - b[3]) < 8:
                d.line([P(a[1], a[3]), P(b[1], b[3])], fill=col, width=2)
        told = -9
        for p in t:
            if p[0] - told >= max(1, len(t) / 10 / 40):
                told = p[0]
                q = P(p[1], p[3])
                yaw = math.radians(p[4])
                r = P(p[1] - math.sin(yaw) * 1.4, p[3] - math.cos(yaw) * 1.4)
                d.line([q, r], fill=(255, 255, 255), width=1)
                d.ellipse([q[0] - 2, q[1] - 2, q[0] + 2, q[1] + 2], fill=col)
                d.text((q[0] + 3, q[1] - 10), f"{p[0]:.0f}", fill=col)
        d.text((6, h * k + 20 + 14 * i), f"{n}: {t[0][0]:.1f} to {t[-1][0]:.1f} s", fill=col)
    d.text((6, h * k + 4), title + "   (numbers = seconds, white = where he looks)", fill=(230, 230, 225))
    out.parent.mkdir(parents=True, exist_ok=True)
    im.save(out)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("test")
    p.add_argument("--place", default=str(core.SCRATCH / "work_actors/none.rbxl"))
    p.add_argument("--secs", type=float)
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--lag", type=int, default=0)
    p.add_argument("--all", action="store_true")
    p.add_argument("--shots")
    a = p.parse_args()
    test, lib = (HERE / f"{a.test}.lua").read_text(), (HERE / "lib.lua").read_text()
    for x in re.findall(r"^-- use (\w+)", test, re.M):
        lib += (HERE / f"{x}.lua").read_text()
    code, n = lib + test, lib.count("\n")
    secs = a.secs or float((re.search(r"^-- secs (\d+)", (HERE / f"{a.test}.lua").read_text(), re.M) or [0, 60])[1])
    # as a script of the game, not of the harness: only so it has the same modules in its hands
    code = 'local s = Instance.new("Script") s.Name = "ActorTest" s.Source = ' + quote(code) + ' s.Parent = game:GetService("ServerScriptService")\n' \
        'T.untilTrue(function() return workspace:GetAttribute("TestOver") ~= nil end, 1e9) task.wait(0.1) T.stop(workspace:GetAttribute("TestOver"))\n'
    shots = [float(x) for x in a.shots.split(",")] if a.shots else None
    see = dict(shots=shots, device="none", size="480x270", client=[CAMERA + "@0.4"]) if shots else dict(quick=True)
    r = play.run(a.place, secs=secs if not shots else max(shots) + 0.3, fps=a.fps, server=[str(write(a.test, code)) + "@0.3"], limit=700, lag=a.lag, **see)
    if shots:
        play.sheet([x[1] if isinstance(x, tuple) else x for x in r["shots"]], core.SCRATCH / "show/actors" / f"{a.test}_shots.png", 1920)
    said = [re.sub(r"^\[Server\] |  —  .*$", "", l) for l in r["prints"]]
    for l in said:
        if a.all or not l.startswith(("TRK", "BOX", "MARK")):
            print("  ", l[:400])
    mine = [e for e in r["errors"] if "[Client]" not in e[0] or "People" in e[0]]
    r["others"], r["errors"] = len(r["errors"]) - len(mine), mine  # the client half belongs to other jobs
    r["warnings"] = [w for w in r["warnings"] if "[Client]" not in w[0]]
    for t, k in r["errors"]:
        print("ERROR", k, re.sub(r"ActorTest:(\d+)|ActorTest', Line (\d+)", lambda m: f"{a.test}.lua:{int(m[1] or m[2]) - n}", t)[:900])
    for t, k in r["warnings"]:
        print("WARN", k, t[:500])
    pic = draw(said, core.SCRATCH / "show/actors" / f"{a.test}.png", a.test)
    bad = sum(l.startswith("BAD") for l in said)
    print(f"{a.test}: {bad} bad, {len(r['errors'])} errors, {len(r['warnings'])} warnings ({r['others']} errors of client scripts), {r['secs']:g} s game in {r['took']:.1f} s, server+client work {r['frames'].get('mean_work_ms', 0):.2f} ms a frame, ended {r['value']}, picture {pic}, log {r['folder']}/log.txt")
    return 1 if bad or r["errors"] or not any(l.startswith("OVER") for l in said) else 0


CAMERA = """while true do
	local a, b = workspace:GetAttribute("CamFrom"), workspace:GetAttribute("CamTo")
	if a then T.cam(a, b, workspace:GetAttribute("CamFov")) T.clean() end
	T.wait(0.05)
end
"""


def quote(text):
    n = 0
    while "]" + "=" * n + "]" in text:
        n += 1
    return f"[{'=' * n}[\n{text}]{'=' * n}]"


def write(name, code):
    f = core.RUNS / "actors"
    f.mkdir(parents=True, exist_ok=True)
    f = f / f"{name}.lua"
    f.write_text(code)
    return f


if __name__ == "__main__":
    sys.exit(main())
