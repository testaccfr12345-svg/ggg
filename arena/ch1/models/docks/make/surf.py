# The surfaces of the docks. Every function takes the pixels of one surface (paint.Ctx) and gives back a Coat.
# Look of the place: a salt trade. Salt lies on everything that looks up, climbs up from the floor and eats the steel; wood goes grey.
import base
from base import np
from paint import *

ROWS = {'raw_plank_wall': ([24, 79, 128, 185, 243, 302, 358, 408, 464, 515, 555], 7.0, 0), 'wood_planks': ([1, 139, 256, 380, 484, 589, 713, 817, 921, 1023], 6.0, 0),
        'wood_planks_grey': ([0, 204, 409, 614, 818, 1023], 5.2, 1), 'weathered_planks': ([62, 172, 286, 403, 516, 631, 746, 861, 974], 6.0, 1)}


def wood(c, src='raw_plank_wall', col=None, sat=.6, keep=.75, vary=.25, wear=.4, grime=.6, salt=.4, foot=.0, seed=0, rough=.74, split=.5, pick=None):
    """every board gets its own plank out of the photo, grain along the board. col = colour it is pulled to"""
    rows, tile, turn = ROWS[src]; p = pic(PH(src), turn=turn); a = c.lvl(p, tile); H = a.shape[0]; r = np.array(rows, float); r = (1023 - r)[::-1] if turn else r; lo, hi = r[:-1] / 1024 + .004, r[1:] / 1024 - .004
    n = (c.rnd(seed) * len(lo)).astype(int) % len(lo) if pick is None else np.full(c.n, pick); m, h = (lo[n] + hi[n]) / 2, (hi[n] - lo[n]) / 2; y = m + np.clip(c.L[:, 1] / tile, -h, h); u = c.L[:, 0] / tile + c.rnd(seed + 1)
    q = fl.sample(a, u, 1 - y); g = (q @ LUM)[:, None]; k = q / p.mean() if col is not None else q; base_ = lin(col) if col is not None else 1.
    gk = (k @ LUM)[:, None]; C = (gk + (k - gk) * sat) * base_ if col is not None else g + (q - g) * sat
    if col is not None: C = lin(col) * (1 - keep) + C * keep
    s = Coat(c, C, rough); s.C *= (1 + vary * 2 * (c.rnd(seed + 2) - .5))[:, None]; s.C += (((s.C @ LUM)[:, None] * np.float32([.96, 1.0, 1.05]) - s.C) * (c.rnd(seed + 3) * .8)[:, None])
    s.H += .012 * (np.clip(gk[:, 0] if col is not None else g[:, 0] / float(p.mean() @ LUM), 0, 2) - 1)
    if split: f = c.fbm((.25, .25, .25), 2, 5); v = fl.fbm(np.stack([c.L[:, 0] * .5, c.L[:, 1] * 16, c.ch * 3.7], 1), 1., 3, .5, seed + 7); m = step(v, .72, .80) * split; s.mul(1 - .55 * m); s.H -= .012 * m
    if wear: m = np.clip(c.edge * (.3 + 1.2 * c.fbm(4, 3, seed + 8)), 0, 1) * wear; s.C += ((s.C * 1.6 + .03) - s.C) * m[:, None]
    return s.grime(grime, (34, 29, 24), seed, streak=.2).dust(salt, seed=seed).shade(.5) if not foot else s.grime(grime, (34, 29, 24), seed, streak=.2).foot(foot, .8).dust(salt, seed=seed).shade(.5)


def painted(c, col, rough=.42, chips=.32, tile=5.5, seed=0, scratch=.35, sc=(150, 148, 142), fade=.14, grime=.5, streak=.35, dust=.4, foot=0., footc=SALT, run=.6, edge=.9, bare=0., under='rust', primer=None, shade=.55, peel=.06, clouds=.10, patch=1.5, y0=0.):
    s = Coat(c, col, rough).clouds(clouds, .5, seed + 1).clouds(clouds * .5, 3.5, seed + 2)
    if fade: s.over(step(c.N[:, 1], .1, 1) * fade + fade * .5 * c.fbm(.35, 3, seed + 3), np.clip(np.asarray(col) * .75 + 62, 0, 255), rough + .15)
    s.H += peel * .02 * (c.fbm(26, 2, seed + 4) - .5)   # skin of the paint
    if scratch: s.scratch(scratch, sc, seed=seed)
    if chips: s.chips(chips, seed, tile, edge, under, run, primer=primer, patch=patch)
    if bare: s.bare(bare, seed=seed)
    if grime: s.grime(grime, seed=seed, streak=streak)
    if foot: s.foot(foot, .75, footc, seed, y0=y0)
    if dust: s.dust(dust, seed=seed)
    return s.shade(shade)


def steel(c, col=(92, 95, 97), rough=.42, rust=.45, bare=.3, grime=.5, dust=.3, foot=0., seed=0, photo=.5, shade=.55, scratch=.3, tile=3.4, streak=.3):
    s = Coat(c, col, rough).photo(pic(ACG('Metal021')), tile, photo, seed).clouds(.12, .7, seed + 1)
    if scratch: s.scratch(scratch, (168, 168, 164), 4, seed)
    if rust: s.rust(rust, seed)
    if bare: s.bare(bare, seed=seed)
    if grime: s.grime(grime, seed=seed, streak=streak)
    if foot: s.foot(foot, .75, seed=seed)
    if dust: s.dust(dust, seed=seed)
    return s.shade(shade)


def galv(c, col=(134, 139, 141), rough=.46, rust=.22, grime=.5, dust=.3, foot=0., seed=0, shade=.55, streak=.5):
    """zinc: flakes, white bloom, a little rust"""
    s = Coat(c, col, rough); _, _, r = fl.worley(c.P, 7.5, seed); s.mul((.90 + .2 * r)[:, None]); s.R += .10 * (r - .5); s.clouds(.10, .8, seed); s.over(step(c.fbm(1.4, 5, seed + 5), .56, .78) * .35, (176, 178, 174), .7)
    if rust: s.rust(rust, seed)
    s.grime(grime, seed=seed, streak=streak)
    if foot: s.foot(foot, .75, seed=seed)
    if dust: s.dust(dust, seed=seed)
    return s.shade(shade)


def rubber(c, col=(30, 30, 31), rough=.82, dust=.5, grime=.2, seed=0, foot=0., dustc=(150, 146, 138), shade=.6):
    s = Coat(c, col, rough).photo(pic(ACG('Rubber004')), 2.5, .5, seed).clouds(.12, 1.2, seed); s.over(step(c.fbm(1.8, 5, seed + 3), .45, .8) * .35, (78, 76, 72)); s.C += (np.clip(s.C * 2.1, 0, 1) - s.C) * (np.clip(c.edge * c.fbm(5, 3, 3) * 1.4, 0, .5))[:, None]
    if grime: s.grime(grime, seed=seed)
    if foot: s.foot(foot, .7, dustc, seed, crust=False)
    return s.dust(dust, dustc, seed=seed).shade(shade)


def plastic(c, col, rough=.5, scratch=.3, grime=.4, dust=.35, seed=0, shade=.55, sc=None, fade=.1, foot=0.):
    s = Coat(c, col, rough).clouds(.07, .8, seed); s.H += .0035 * (c.fbm(30, 2, seed + 4) - .5)
    if fade: s.over(step(c.N[:, 1], .2, 1) * fade, np.clip(np.asarray(col) * .8 + 50, 0, 255))
    if scratch: s.scratch(scratch, np.clip(np.asarray(col) * .6 + 70, 0, 255) if sc is None else sc, 3.6, seed, rough + .15, h=-.002)
    if foot: s.foot(foot, .6, seed=seed)
    return s.grime(grime, seed=seed, streak=.2).dust(dust, seed=seed).shade(shade)


def cloth(c, col, src=None, tile=1.6, mix=.8, rough=.93, grime=.5, dust=.2, seed=0, shade=.6, h=.010, fold=.02, stain=.3):
    s = Coat(c, col, rough); s.photo(pic(src or PH('hessian_230')), tile, mix, seed, h=h).clouds(.12, .9, seed)
    if fold: f = c.fbm((1.6, .6, 1.6), 3, seed + 9); s.H += fold * (np.abs(f - .5) * 2); s.mul((.88 + .24 * np.abs(f - .5) * 2)[:, None])
    if stain: s.over(step(c.fbm(.9, 5, seed + 12, .6), .55, .75) * stain, np.asarray(col) * .55)
    return s.grime(grime, seed=seed, streak=0).dust(dust, seed=seed).shade(shade)


def lens(c, col, rough=.12, ribs=0): s = Coat(c, col, rough); s.H += ribs * np.abs(np.sin(c.P[:, 0] * 40)) if ribs else 0; return s.clouds(.05, 2).dust(.15).shade(.35)


def flat(c, col, rough=.7, grime=.3, dust=.2, seed=0, shade=.5): return Coat(c, col, rough).clouds(.08, 1.2, seed).grime(grime, seed=seed, streak=.1).dust(dust, seed=seed).shade(shade)


def raw_salt(c, col=(196, 193, 185), seed=0):
    """loose coarse salt: grains, crust, grey and rusty stains"""
    s = Coat(c, col, .86); a, b, r = fl.worley(c.P, 9., seed); a2, _, r2 = fl.worley(c.P, 3.1, seed + 1); s.mul((.90 + .16 * r - .12 * step(a, .35, .7) + .06 * r2)[:, None]); s.H += .030 * (1 - a) + .03 * (1 - a2) + .05 * (c.fbm(1.6, 5, seed) - .5)
    s.over(step(c.fbm(.5, 5, seed + 3, .6), .55, .80) * .45, (158, 148, 134)); s.over(step(c.fbm(1.3, 5, seed + 4, .6), .64, .84) * .30, (140, 116, 92)); s.R -= .25 * step(r, .86, 1) * step(-a, -.35, -.1); return s.shade(.42)
