"""bridge.py: how real people sit down and get up: share of the way down and back, how far they lean over, what the head does. Prints curves for Life.WAYS.
bridge.py [--look OUT.png]"""
import sys
import numpy as np
import bvh
import man
import gaits

CLIPS = ["13_04", "13_05", "13_06", "14_30", "14_31", "14_32", "14_36", "14_29", "75_17", "75_19", "75_18", "143_18", "143_19", "113_15", "111_09", "111_10", "111_11", "114_04", "114_05", "114_06", "141_17", "13_01", "13_02", "13_03", "14_27", "14_28", "15_10", "86_09", "18_12", "22_01", "23_02"]


def events(n):
    c = bvh.clip(n)
    b = man.body(c)
    f = c["fps"]
    y = man.smooth(b["hip"][:, 1], int(f * 0.15) | 1)
    v = np.gradient(y) * f
    hi, lo = np.percentile(y, 97), np.percentile(y, 3)
    out = []
    if hi - lo < 0.35:
        return out, b, c
    mid = (hi + lo) / 2
    s = y > mid
    for i in np.nonzero(s[1:] != s[:-1])[0]:
        down = s[i]
        a = i
        while a > 0 and abs(v[a]) > 0.12 and i - a < f * 2.0:
            a -= 1
        e = i
        while e < len(y) - 1 and abs(v[e]) > 0.12 and e - i < f * 2.0:
            e += 1
        if abs(y[e] - y[a]) > 0.35 and e - a > f * 0.35:
            out.append(("down" if down else "up", a, e))
    return out, b, c


def curves(pad=0.15):
    R = {"down": [], "up": []}
    for n in CLIPS:
        try:
            ev, b, c = events(n)
        except Exception as x:
            print(n, x)
            continue
        f = c["fps"]
        for k, a, e in ev:
            a, e = max(0, int(a - pad * f)), min(c["T"] - 1, int(e + pad * f))
            t = np.linspace(a, e, 25)
            g = lambda q: np.interp(t, np.arange(c["T"]), q)
            j = a if k == "down" else e
            d = -(b["belt"][min(j, c["T"] - 1)][:, 2])
            d = man.unit(d * [1, 0, 1])
            y = g(b["hip"][:, 1])
            z = g(-(b["hip"] @ d))  # + = back
            p = man.ang(b["tor"])
            # lean seen along the way he faces
            up = b["tor"][:, :, 1]
            lean = np.degrees(np.arctan2(-(up @ d), up[:, 1]))
            H = np.degrees(man.ang(b["head"])[:, 0])
            dy, dz = y[-1] - y[0], z[-1] - z[0]
            hand = {}
            R[k].append(dict(clip=n, T=(e - a) / f, y=(y - y[0]) / dy, z=(z - z[0]) / dz if abs(dz) > 0.25 else None, dz=dz, dy=dy, lean=g(lean), head=g(H), t0=a / f, t1=e / f))
    return R


if __name__ == "__main__":
    R = curves()
    for k in ("down", "up"):
        L = R[k]
        print("==", k, len(L))
        for r in L:
            print(f"  {r['clip']} {r['t0']:.1f}-{r['t1']:.1f}  T {r['T']:.2f}  dy {r['dy']:+.2f} dz {r['dz']:+.2f}  lean {r['lean'][0]:+.0f} peak {r['lean'].min():+.0f}@{np.argmin(r['lean']) / 24:.2f} end {r['lean'][-1]:+.0f}  head {r['head'][0]:+.0f} {r['head'].min():+.0f} {r['head'][-1]:+.0f}")
        ok = [r for r in L if r["z"] is not None and 0.9 < r["T"] < 3 and abs(r["dy"]) > 0.6]
        m = lambda q: np.median(np.array(q), 0)
        base = [r["lean"] - np.linspace(r["lean"][0], r["lean"][-1], 25) for r in ok]
        hb = [r["head"] - np.linspace(r["head"][0], r["head"][-1], 25) for r in ok]
        print("  used", len(ok), "T", np.round(np.median([r["T"] for r in ok]), 2))
        for nme, v in (("y", m([r["y"] for r in ok])), ("z", m([r["z"] for r in ok])), ("lean", m(base)), ("head", m(hb))):
            print("  ", nme, np.round(v[::2], 3 if nme in "yz" else 0).tolist())
    if "--look" in sys.argv:
        import draw
        rows = []
        for k in ("down", "up"):
            for r in R[k][:9]:
                o = man.take(r["clip"], r["t0"], r["t1"], fps=30)
                row = []
                for i in np.linspace(0, o["n"] - 1, 12).astype(int):
                    p = man.row(o, i)
                    row.append(draw.label(draw.picture([draw.person(man.solve(p))], az=80, el=6, W=100, H=120, look=(p["hip"][0], 2.3, p["hip"][2]), dist=11.5), f"{r['clip'] + ' ' + k if i == 0 else ''}{i / 30:.1f}"))
                rows.append(row)
        draw.sheet(rows, sys.argv[sys.argv.index("--look") + 1])
