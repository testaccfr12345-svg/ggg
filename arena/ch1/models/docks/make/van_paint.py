# Paint of Rosa's van. Outside: dark grey over the cream of the laundry it once drove for. The old letters were painted over, not taken off: they still stand out a little.
# Inside nobody ever painted: cream sheet, plywood full of screws and scratches, old shelf boards as benches.
import math, random
from surf import *
import van as V
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import paint as PT
GREY, CREAM, ROAD = (64, 67, 70), (168, 162, 140), (92, 84, 72)
F_ = lambda s, k='sans': ImageFont.truetype(PT.FONT[k], s)


def near_arch(P):
    d = np.full(len(P), 9., np.float32)
    for zc in V.AX: d = np.minimum(d, np.abs(np.hypot(P[:, 2] - zc, (P[:, 1] - V.WR) * 1.04) - 1.50))
    return d


def coat(c, col=GREY, rough=.36, base_chips=.12, road=.75, seed=0, door=False):
    """the grey paint: chalky on top, rust at sill, arches and gutter, road dirt below"""
    P = c.P; s = Coat(c, col, rough).clouds(.09, .35, seed + 1).clouds(.05, 2.7, seed + 2); up = step(c.N[:, 1], .15, .9)
    s.over(.22 * step(P[:, 1], 4.2, 8.2) + .3 * up, (100, 102, 102), .58); s.H += .010 * (c.fbm(9, 3, 41) - .5) * .5 + .055 * (c.fbm((.42, .55, .42), 2, 42) - .5)   # brush and roller marks, tired sheet
    s.R += .10 * (c.fbm((.8, .8, .8), 4, 43) - .5)
    a = base_chips + .34 * step(-P[:, 1], -2.3, -1.35) + .26 * step(-near_arch(P), -.45, -.05) + .22 * step(P[:, 1], 7.55, 7.95) + (.10 * step(c.fbm(.5, 3, 44), .55, .75)); s.scratch(.5, (120, 120, 116), 4.5, seed, .5, .55)
    s.chips(a, seed, 4.6, .75, 'rust', .75, .45, primer=CREAM, patch=1.25, runs=(.10, .25, .5, .85, 1.3)); s.grime(.55, (34, 32, 29), seed, .45)
    q = np.clip(step(-P[:, 1], -3.3, -1.3) * (.35 + .9 * c.fbm(1.5, 5, 45, .6)) + .55 * step(-(np.hypot(P[:, 2] - 6.7, P[:, 1] - 1.6)), -2.1, -.4) + .45 * step(-(np.hypot(P[:, 2] + 4.7, P[:, 1] - 1.6)), -1.8, -.3), 0, 1) * road; s.over(q * (.55 + .6 * c.fbm(7, 3, 46)), ROAD, .88); return s.dust(.30, (150, 144, 132), seed, corners=.2).shade(.55)


def lettering(T, only, at, right, up, w, seed, word='LAVANDERIA'):
    """letters of the old owner under the grey paint: a raised edge, here and there a chip that shows cream"""
    m = text(word, 200, 'sans', track=26); a = np.asarray(m, np.float32) / 255; big = Image.fromarray((nd.gaussian_filter(a, 2.2) * 255).astype(np.uint8)); T.stamp(big, at, right, up, w, None, .35, None, 0, None, .026, only); i = T._near(only)
    T.stamp(m, at, right, up, w, None, .35, (71, 74, 77), .5, .30, 0, only, worn=.30, seed=seed); e = np.clip(np.abs(a - nd.gaussian_filter(a, 5)) * 2.2, 0, 1); T.stamp(Image.fromarray((e * 255).astype(np.uint8)), at, right, up, w, None, .35, (36, 37, 38), .42, None, 0, only); T.stamp(m, at, right, up, w, None, .35, CREAM, .7, .6, -.004, only, worn=.765, seed=seed + 3)


def plate(txt='ALD 358'):
    im = Image.new('RGBA', (560, 130), (196, 190, 170, 255)); d = ImageDraw.Draw(im); d.rounded_rectangle([5, 5, 554, 124], 12, outline=(40, 44, 60, 255), width=5); w = d.textlength(txt, font=F_(104, 'sans')); d.text((280 - w / 2, 10), txt, (34, 36, 52, 255), font=F_(104, 'sans')); return im


def wheelface(T):
    """steel rim: ring of holes, five nuts, dirt from the brake"""
    i = T.on('rim'); P = i.P - np.float32(T_CENTRE); r = np.hypot(P[:, 1], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 1]); R = V.WR; s = Coat(i, (132, 134, 134), .42).clouds(.1, 2).scratch(.3).chips(.36, 5, 2.2, .7, 'rust', 0); k = 12; b = (a / (2 * np.pi) * k) % 1 - .5; hole = step(-np.hypot((r - R * .37) / .070, b * 2 * np.pi / k * R * .37 / .060), -1.15, -.85); s.over(hole, (12, 12, 12), .9, -.05); ring = step(-np.abs(np.hypot((r - R * .37) / .070, b * 2 * np.pi / k * R * .37 / .060) - 1.25), -.3, 0); s.mul(1 - .35 * ring); s.over(np.clip(step(-r, -R * .62, -R * .3) * .3 + step(-i.ao, -.8, -.3) * .5 + .35 * i.fbm(2, 4, 4), 0, .85) * .75, (52, 42, 34), .8); s.shade(.6); T.put(s)
    n = [(T_CENTRE[0] + .19, T_CENTRE[1] + math.cos(t) * R * .185, T_CENTRE[2] + math.sin(t) * R * .185) for t in np.arange(5) * 2 * math.pi / 5]; T.bumps(n, .055, .03, .6, (78, 62, 50), 'Wheel', .5)


T_CENTRE = (0, 0, 0)


def out():
    T = Set('van_out'); blk = lambda c: plastic(c, (40, 40, 41), .58, .35, .4, .35, fade=.35)
    def bumper(c): s = plastic(c, (46, 46, 47), .62, .6, .35, .3, fade=.5, sc=(104, 102, 98)); g = step(c.P[:, 0], 1.75, 1.95) * step(c.P[:, 2], -99, -98); s.over(g * .92, (104, 106, 106), .5); s.over(step(c.fbm(2.2, 5, 9, .6), .62, .70) * g, (40, 40, 40), .6); s.foot(2.0, .7, ROAD, 3, False); return s
    def tyre(c):
        P = c.P; r = np.hypot(P[:, 1], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 1]); s = rubber(c, (34, 34, 35), .85, 0, .2, shade=.45); tr = step(r, V.WR * .955, V.WR * .985); x = P[:, 0]; z = np.minimum(np.abs(np.sin(a * 26 + np.sign(x) * x * 9)), 1); gr = np.maximum(step(-np.abs(np.abs(x) - .085), -.030, -.012), step(-np.abs(x), -.022, -.008)); lam = step(-z, -.34, -.18) * step(np.abs(x), .07, .10); m = np.maximum(gr, lam) * tr; s.H -= .035 * m; s.mul(1 - .55 * m); side = 1 - tr; ring = sum(step(-np.abs(r - V.WR * q), -.016, -.004) for q in (.70, .80, .90)); s.H += .012 * ring * side; s.over(np.clip(.30 + .8 * (c.fbm(2.2, 4, 7) - .4), 0, 1) * (.42 * side + .28 * tr), (112, 102, 88), .92); return s
    def head(c): x = np.abs(np.abs(c.P[:, 0]) - 2.18); y = c.P[:, 1] - 2.9; s = Coat(c, (150, 156, 158), .10); d = np.hypot(x / 1.35, y); s.over(step(-d, -.36, -.30), (206, 210, 208)); s.over(step(-np.abs(d - .34), -.035, -.010), (70, 74, 76)); s.over(step(-d, -.12, -.07), (236, 236, 226)); s.H += .012 * np.abs(np.sin(c.P[:, 0] * 34)) * step(-d, -.36, -.33); return s.clouds(.06, 2).spots(.4, (120, 112, 98), 3).grime(.5, (60, 54, 46)).shade(.4)
    def tail(c): y = c.P[:, 1]; s = Coat(c, (138, 20, 16), .16); s.over(step(y, 3.58, 3.61) * 1., (170, 92, 26)); s.over(step(-y, -3.12, -3.09), (176, 172, 164)); s.H += .010 * np.abs(np.sin(y * 60)); [s.over(step(-np.abs(y - q), -.035, -.02), (30, 20, 18), .4) for q in (3.10, 3.60)]; return s.clouds(.08, 2).scratch(.2).grime(.5, (50, 40, 34)).foot(2.6, .45, ROAD, 2, False, y0=1.6).shade(.4)
    T.paint({'paint': coat, 'door': lambda c: coat(c, seed=0), 'roof': lambda c: coat(c, (74, 77, 79), .55, .24, 0), 'primer': lambda c: primer(c), 'indoor': lambda c: cream(c), 'rib': lambda c: cream(c, seed=9), 'rim': lambda c: Coat(c, (120, 120, 120)), 'lining': lambda c: lining(c), 'lining2': lambda c: plastic(c, (50, 46, 42), .6, .3, .5, .2), 'black': blk, 'bumper': bumper, 'rubber': lambda c: rubber(c, (26, 26, 27), .78, .25), 'well': lambda c: flat(c, (24, 23, 22), .95, .5, .1), 'under': lambda c: flat(c, (32, 30, 28), .9, .6, .2), 'steel': lambda c: steel(c, (104, 106, 106), .4, .5, .4), 'mirror': lambda c: Coat(c, (176, 184, 190), .06).clouds(.05, 2).spots(.3).shade(.3), 'vent': lambda c: galv(c, (120, 122, 122), rust=.4), 'plate': lambda c: flat(c, (190, 184, 166), .45), 'plate2': lambda c: flat(c, (190, 184, 166), .45),
             'tread': lambda c: tread(c), 'tyre': tyre, 'headglass': head, 'tailglass': tail, 'amber': lambda c: lens(c, (168, 88, 24), .16, .008)})
    wheelface(T); T.stamp(plate(), (0, 1.74, -9.23), (-1, 0, 0), (0, 1, 0), 1.66, .37, .12, None, 1, .42, 0, 'Body', .16, 3); T.stamp(plate(), (0, 1.90, 8.85), (1, 0, 0), (0, 1, 0), 1.66, .34, .12, None, 1, .42, 0, 'Body', .16, 5)
    B = 'Body'; T.R[T.on('paint').i] *= 1.
    lettering(T, B, (-V.side(2.5, 5.75), 5.78, 2.65), (0, 0, 1), (-.045, 1, 0), 7.7, 3); lettering(T, B, (V.side(5.6, 5.9), 5.9, 5.55), (0, 0, -1), (.045, 1, 0), 5.3, 8)
    sd = lambda sx, z, y: (sx * V.side(z, y), y, z); fr = lambda x, y: (x, y, V.front(x, y)); only = B
    # seams and pressed lines
    for sx in (1, -1):
        T.groove([sd(sx, z, V.YG - .09) for z in (-4.6, 0, 4, 8.5)], .03, .02, .5, only=B); T.weld([sd(sx, z, V.YS + .16) for z in (-4.3, 0, 3.5)], .05, .012, B)
        if sx < 0: [T.groove([sd(sx, z, y) for y in (1.35, 3, 5, 7.85)], .022, .015, .45, only=B, dirt=.5) for z in (2.46,)]
        T.groove([fr(sx * V.xb(4.87) * .97, 4.87), fr(sx * 2.62, 4.2), fr(sx * 2.45, 3.72), fr(sx * 2.42, 3.46)], .035, .03, .8, only=B)   # bonnet
        T.groove([sd(sx, V.zb(3.46) + .04, 3.46), sd(sx, -7.55, 3.47), sd(sx, -6.02, 3.5)], .02, .012, .4, only=B); T.bumps([sd(sx, z, 1.52) for z in np.arange(-4.4, 3.8, .55)] + [sd(sx, z, 1.52) for z in np.arange(6.95, 8.6, .55)], .028, .010, .4, None, B, None, .7)
    T.groove([fr(x, 3.46) for x in (-2.42, -1.2, 0, 1.2, 2.42)], .035, .03, .8, only=B); T.groove([fr(x, 4.86) for x in (-2.8, -1.4, 0, 1.4, 2.8)], .05, .04, .85, only=B)
    for x in (-1.0, 1.0): [T.groove([fr(x + d, 4.60), fr(x + d + .02, 4.72)], .026, .03, .85, only=B) for d in np.arange(-.55, .56, .11)]   # air slots below the windscreen
    T.bumps([fr(0, 3.62)], .20, -.016, .5, None, B); T.bumps([(-.09, 3.62, V.front(0, 3.62)), (.09, 3.62, V.front(0, 3.62))], .022, -.02, .8, (14, 14, 14), B)   # place of the maker's sign, two holes
    T.tint(lambda P, N: (step(-np.abs(np.hypot((np.abs(P[:, 0])) / 1.0, 0) * 0 + P[:, 1] - 3.62), -.0, .0) * 0, GREY, None), B)
    for x in np.arange(-2.4, 2.5, .6): T.height(lambda P, N, x=x: .03 * step(-np.abs(P[:, 0] - x), -.10, -.03) * step(N[:, 1], .6, .9) * step(P[:, 2], -4.6, -4.0) * step(-P[:, 2], -8.2, -7.7), B)   # ribs of the roof
    # rear doors: hand marks around the handle, washed only where somebody grabs it
    for n in ('DoorRR', 'DoorRL'):
        i = np.nonzero(T._near(n) & (T.N[:, 2] > .5))[0]; P = T.P[i]; f = fl.fbm(P, 1.4, 5, .6, 77); q = np.clip((.25 + .75 * step(-P[:, 1], -6.5, -2.2)) * (.25 + f), 0, .85); q *= 1 - step(-np.hypot((P[:, 0] - .35) / .9, (P[:, 1] - 3.95) / .7), -1.1, -.5) * .9; T.C[i] += (lin(ROAD) - T.C[i]) * (q * .8)[:, None]; T.R[i] += (.9 - T.R[i]) * q
        for y in (2.62, 7.2): T.groove([(x, y, 8.815) for x in ((.2, 2.45) if n == 'DoorRR' else (-2.45, -.2))], .06, -.02, 0, only=n, dirt=.2)
    T.stamp(text('5 6 0', 60, 'sans'), (1.95, 2.45, 8.82), (1, 0, 0), (0, 1, 0), .42, None, .1, (52, 52, 54), .7, only='DoorRR', worn=.3)
    T.save('DK_VanOut')


def cream(c, col=CREAM, seed=3, chips=.24):
    """sheet nobody painted over: old laundry cream, overspray of the grey at the edges"""
    s = Coat(c, col, .5).clouds(.08, .6, seed); s.over(step(c.fbm(.7, 4, seed + 5) + .35 * c.edge, .62, .85) * .55, (92, 94, 94), .6); s.H += .03 * (c.fbm(.5, 2, seed + 6) - .5); return s.scratch(.5, (112, 108, 98), 4, seed).chips(chips, seed, 4, .7, 'rust', .45).grime(.8, (46, 40, 33), seed, .5).dust(.3, (150, 144, 132), seed).shade(.6)


def primer(c):
    s = Coat(c, (116, 119, 119), .72).clouds(.10, .5, 5).clouds(.05, 4, 6); s.over(step(c.fbm((.5, .9, .5), 5, 8, .55), .60, .70) * .4, (106, 100, 94), .8); s.H += .05 * (c.fbm(.45, 2, 12) - .5); return s.scratch(.6, (150, 150, 146), 4.5, 3).chips(.26, 4, 4.4, .8, 'rust', .7).grime(.5, streak=.5).foot(2.6, .35, ROAD, 4, False, y0=1.4).dust(.2).shade(.5)


def lining(c):
    s = Coat(c, (58, 54, 49), .62).photo(pic(PH('brown_leather')), 1.4, .5).clouds(.1, .8); y = c.P[:, 1]; s.over(step(-np.abs(y - 4.62), -.10, -.05), CREAM, .5); s.over(step(y, 4.62, 4.64), CREAM, .5); [s.over(step(-np.abs(y - q), -.03, -.012) * .7, (24, 22, 20)) for q in (3.0, 4.35)]; return s.scratch(.4, (92, 86, 78)).grime(.7, streak=.2).foot(1.0, .5, ROAD, 3, False, y0=1.5).shade(.55)


def tread(c):
    p = pic(ACG('DiamondPlate008C', 'Displacement'), True); s = steel(c, (108, 110, 110), .42, .45, .3, .5, .2); h = c.tri(p, 1.5); s.H += .03 * h; s.mul(.80 + .45 * h); s.R -= .12 * h; return s


def sticker():
    """beside the radio: MARCO'S AUTO. The first three letters were scratched off not long ago. It lies in a free corner of the picture (van.free)"""
    w, h = V.STK[4:]; x0, y0 = V.free(); S = 8; rs = np.random.RandomState(7); C = Image.open(f'{PT.TEX}/DK_VanIn_C.png').convert('RGB'); N = Image.open(f'{PT.TEX}/DK_VanIn_N.png').convert('RGB'); R = Image.open(f'{PT.TEX}/DK_VanIn_R.png').convert('L')
    z = np.load(f'{PT.WORK}/van_in.npz'); nm = [str(n) for n in z['names']]; i = np.nonzero(z['surf'] == nm.index('dash'))[0]; i = i[np.linalg.norm(z['P'][i] - np.float32((1.4, 4.2, -6.18)), axis=1) < .5]; dash = tuple(int(v) for v in np.median(np.asarray(C)[z['ok']][i], 0)) if len(i) else (44, 41, 38)
    im = Image.new('RGB', (w * S, h * S), (204, 188, 146)); d = ImageDraw.Draw(im); f = ImageFont.truetype(PT.FONT['sans'], 19 * S); red = (142, 34, 26); cut = (w - d.textlength("MARCO'S", font=f) / S) / 2 + d.textlength('MAR', font=f) / S - 1.2; d.rectangle([5 * S, 5 * S, (w - 5) * S, (h - 5) * S], outline=red, width=int(1.2 * S))
    for t, y in (("MARCO'S", 6), ('AUTO', 24.5)): x = (w * S - d.textlength(t, font=f)) / 2; d.text((x, y * S), t, red, font=f)
    a = np.asarray(im, np.float32); H, W_ = a.shape[:2]; yy, xx = np.mgrid[0:H, 0:W_].astype(np.float32); q = np.stack([xx / S, yy / S, xx * 0], -1).reshape(-1, 3); n1 = fl.fbm(q, .11, 5, .6, 3).reshape(H, W_); n2 = fl.fbm(q * np.float32((1., .35, 1)), .5, 4, .6, 5).reshape(H, W_); a = a * (.80 + .35 * n1)[..., None]   # yellow with age
    gone = step(-(xx / S) + 10 * (n1 - .5) + 7 * (n2 - .5), -cut - 1.5, -cut + 1.5) * step(-(yy / S) - .12 * (xx / S), -34, -29); fuzz = step(n2, .52, .62) * gone; a += (np.float32(dash) * 1.05 - a) * (gone * (1 - .75 * fuzz))[..., None]; a += (np.float32((172, 164, 146)) - a) * (fuzz * .42)[..., None]
    sc = Image.new('L', (W_, H), 0); d = ImageDraw.Draw(sc)
    for k in range(17): x = rs.uniform(4, 44); y = rs.uniform(4, 26); l = rs.uniform(9, 24); d.line([(x * S, y * S), ((x + l * .55) * S, (y + l * .62) * S)], fill=int(rs.uniform(120, 255)), width=int(rs.uniform(.35, .9) * S))
    m = np.asarray(sc, np.float32) / 255; a += (np.float32((206, 202, 192)) - a) * (m * .8)[..., None]; rd = np.minimum(np.minimum(xx, W_ - 1 - xx), np.minimum(yy, H - 1 - yy)) / S; a += (np.float32(dash) - a) * step(-rd, -3.2, -2.4)[..., None]
    a = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS); C.paste(a, (x0, y0)); PT.base.save_png(C, f'{PT.TEX}/DK_VanIn_C.png'); hh = ((1 - gone) + .5 * fuzz - .5 * m) * step(rd, 2.6, 3.4); hh = np.asarray(Image.fromarray((np.clip(hh, 0, 1) * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), np.float32) / 255; gx, gy = np.gradient(hh, axis=1), np.gradient(hh, axis=0); nn = np.dstack([-gx * .5, gy * .5, np.ones_like(hh)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); N.paste(Image.fromarray(((nn * .5 + .5) * 255 + .5).astype(np.uint8)), (x0, y0)); PT.base.save_png(N, f'{PT.TEX}/DK_VanIn_N.png')
    rr = Image.fromarray((np.clip(.42 + .4 * np.asarray(Image.fromarray((gone * 255).astype(np.uint8)).resize((w, h)), np.float32) / 255, 0, 1) * 255).astype(np.uint8)); k = R.size[0] / 1024; R.paste(rr.resize((int(w * k), int(h * k))), (int(x0 * k), int(y0 * k))); PT.base.save_png(R, f'{PT.TEX}/DK_VanIn_R.png'); print('sticker at', x0, y0, 'dash', dash)


def inside():
    T = Set('van_in'); r = random.Random(4)
    def floor(c):
        s = wood(c, 'wood_planks', (104, 88, 70), .5, .55, 0, 0, .3, 0, 0, 2, .6, 0, 4); s = Coat(c, (92, 78, 62), .58).photo(pic(PH('plywood'), turn=1), 3.2, .55); x, z = c.P[:, 0], c.P[:, 2]; tr = step(-np.abs(np.abs(x) - .75), -.75, -.1) * (.5 + .7 * c.fbm((1.5, 1, .25), 4, 5)); s.over(np.clip(tr, 0, 1) * .5, (138, 124, 104), .7)
        sc = fl.fbm(np.stack([x * 26, z * .55, x * 0], 1), 1, 3, .5, 9); s.over(step(sc, .66, .74) * .55, (158, 142, 118), .75, -.006); s.over(step(fl.fbm(np.stack([x * 9, z * .4, x * 0], 1), 1, 3, .5, 19), .70, .78) * .7, (48, 40, 34), .7, -.012); s.scratch(.5, (150, 136, 112), 4, 3, .7); s.over(step(c.fbm(.6, 5, 11, .6), .56, .80) * .55, (50, 42, 34), .5); s.grime(.6).over(step(c.fbm(1.9, 5, 12, .6), .66, .86) * .22, (150, 140, 122), .9); return s.shade(.6)
    def ply(c):
        s = Coat(c, (142, 118, 88), .66).photo(pic(PH('plywood'), turn=0), 3.4, .7, 1); s.mul(.9 + .2 * c.rnd(3)[:, None]); s.over(step(-c.P[:, 1], -4.2, -2.7) * .35, (72, 60, 48)); s.scratch(.75, (188, 166, 132), 3.6, 5, .75, .8); s.over(step(c.fbm((.6, .9, .6), 5, 8, .6), .57, .78) * .45, (78, 62, 46)); return s.grime(.6, streak=.25).shade(.6)
    def rail(c): s = steel(c, (128, 130, 130), .38, .15, .3, .4, .2, photo=.3); return s
    def blanket(col, seed): return lambda c: quilt(c, col, seed)
    def dash(c): s = Coat(c, (52, 49, 46), .60).photo(pic(PH('brown_leather')), 1.1, .35).clouds(.08, .8); s.over(step(c.N[:, 1], .3, .95) * .35, (92, 86, 78), .78); return s.scratch(.25, (96, 90, 82)).grime(.4, (120, 112, 98), streak=0).dust(.35, (150, 142, 126)).shade(.55)
    def vinyl(c):
        s = Coat(c, (58, 50, 43), .48).photo(pic(PH('brown_leather')), 1.5, .5).clouds(.12, 1.1); s.H += .03 * (c.fbm(1.5, 3, 5) - .5); s.over(step(np.abs(c.L[:, 1] % .42 - .21), .188, .205) * .5, (26, 22, 20), .6, -.012); w = step(c.N[:, 1] * .8 + c.fbm(1.1, 4, 6), .95, 1.35); s.over(w * .5, (96, 84, 72), .38); s.over(step(c.fbm(1.6, 5, 8, .62) + .10 * c.edge, .765, .79), (148, 130, 98), .9, -.012); return s.scratch(.3, (104, 92, 78)).grime(.55, streak=0).shade(.6)
    def rim(c): s = Coat(c, (30, 29, 28), .5).clouds(.1, 2); s.over(step(c.fbm(1.2, 4, 3), .45, .7) * .5, (50, 46, 42), .42); t = step(c.P[:, 0], -1.34, -1.31) * step(-c.P[:, 0], 1.05, 1.08) * step(c.P[:, 1], 4.7, 4.75); s.over(t, (118, 120, 118), .55, .008); return s.shade(.5)
    T.paint({'floor': floor, 'rail': rail, 'skin': lambda c: cream(c, seed=7), 'rib': lambda c: cream(c, seed=9), 'bulk': lambda c: cream(c, seed=11), 'bulkcab': lambda c: cloth(c, (96, 88, 76), PH('dirty_carpet'), 2.6, .35, grime=.6), 'ply': ply, 'frame': lambda c: steel(c, (44, 45, 46), .5, .5, .5, .5, .2, photo=.2), 'steel': lambda c: steel(c, (112, 114, 114), .4, .4, .5, .5, .1), 'rubber': lambda c: rubber(c, (28, 28, 29), .8, .2),
             'shelf': lambda c: wood(c, 'wood_planks', (152, 132, 102), .65, .9, .12, .7, .7, .10, 0, 5, .55), 'blanket': blanket((62, 74, 90), 3), 'blanket2': blanket((120, 104, 78), 6), 'strap': lambda c: webbing(c, (58, 78, 96)), 'strapy': lambda c: plastic(c, (150, 122, 48), .55, .4, .6, .2), 'toolbox': lambda c: painted(c, (92, 40, 32), .4, .42, 2.6, 3, bare=.4, dust=.5), 'mat': lambda c: mat(c), 'hump': lambda c: cloth(c, (64, 58, 50), PH('dirty_carpet'), 1.8, .8, grime=.6, h=.02, dust=0), 'dash': dash, 'gauges': lambda c: Coat(c, (12, 12, 13), .3), 'wheelrim': rim, 'black': lambda c: plastic(c, (34, 34, 35), .55, .3, .4, .4), 'vinyl': vinyl, 'tie': lambda c: cloth(c, (150, 34, 40), mix=.3, dust=0),
             'liner': lambda c: cloth(c, (150, 142, 124), PH('hessian_380'), 1.2, .4, grime=.5, stain=.5), 'visor': lambda c: plastic(c, (124, 116, 100), .7, .2, .6, .2), 'mirror': lambda c: Coat(c, (170, 180, 186), .06).clouds(.05, 2).shade(.3), 'fan': lambda c: fan(c), 'map': lambda c: Coat(c, (206, 200, 178), .8), 'thermos': lambda c: painted(c, (58, 80, 72), .32, .3, 2, 5, run=0, dust=.1, bare=.4), 'roomlamp': lambda c: Coat(c, (214, 200, 160), .4).clouds(.06, 2).grime(.6, streak=0).shade(.3)})
    # screws, sheet edges, holes of the rails, tie rings
    sc = []
    for sx in (1, -1):
        for z in np.arange(-2.0, 8.5, .62): sc += [(sx * (V.side(z, y) - .16), y, z) for y in (2.62, 4.88)]
    T.bumps(sc, .035, -.008, .5, (70, 64, 56), 'Cargo', .5, .6); T.bumps([(x, V.FLOOR, z) for x in (-2.85, -1.9, -.1, .1, 1.9, 2.0) for z in np.arange(-2.0, 8.5, .8)], .035, -.01, .6, (66, 60, 54), 'Cargo', .5, .5)
    for z in (1.6, 5.6): T.groove([(-3.2, V.FLOOR, z), (3.2, V.FLOOR, z)], .03, .02, .75, only='Cargo')
    T.groove([(0, V.FLOOR, -2.3), (0, V.FLOOR, 8.5)], .03, .02, .75, only='Cargo')
    for x in (-1.55, 1.55): T.bumps([(x, V.FLOOR + .024, z) for z in np.arange(-1.95, 8.2, .21)], .055, -.03, .5, (10, 10, 10), 'Cargo', .9)
    lab = Image.new('RGBA', (900, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(lab); x = 6   # price labels of the old shelf still stick in the rail
    while x < 860: w = r.randint(40, 90); (d.rectangle([x, 8, x + w, 52], fill=(206, 200, 184, 255)), d.line([(x + 8, 26), (x + w - 10, 26)], fill=(70, 66, 60, 255), width=4), d.line([(x + 8, 38), (x + w * .6, 38)], fill=(70, 66, 60, 255), width=4)) if r.random() < .45 else None; x += w + r.randint(20, 120)
    for sx, z in ((-1, 2.4), (1, 4.8)): T.stamp(lab, (sx * (2.98 - 1.415), 3.86, z), (0, 0, sx * -1 if sx > 0 else 1), (0, 1, 0), 4.2 if sx > 0 else 8.6, .19, .06, None, .9, .8, 0, 'Cargo', .24, 3, .2)
    t = Image.new('L', (420, 200), 0); d = ImageDraw.Draw(t)   # tally in pencil beside the rear door
    for q in range(5):
        for i in range(4): d.line([(18 + q * 80 + i * 14, 40 + r.randint(-6, 6)), (14 + q * 80 + i * 14 + r.randint(-3, 3), 150 + r.randint(-8, 8))], fill=210, width=5)
        if q < 4: d.line([(8 + q * 80, 128), (72 + q * 80, 62)], fill=210, width=5)
    T.stamp(t, (-(V.side(7.6, 4.5) - .16), 4.45, 7.62), (0, 0, 1), (0, 1, 0), 1.05, None, .2, (58, 50, 44), .8, None, 0, 'Cargo')
    T.stamp(gauges(), (-1.62, 4.75, -6.155), (1, 0, 0), (0, 1, 0), 1.34, .52, .12, None, 1, .30, 0, 'Cab', 0, 0, .1); T.stamp(radio(), (.05, 4.20, -6.19), (1, 0, 0), (0, 1, 0), 1.02, .60, .06, None, 1, .5, .0, 'Cab'); T.stamp(roadmap(0), (1.58, 4.84, -6.66), (1, 0, .06), (0, 1, -1), .92, .44, .10, None, .95, .8, 0, 'Cab', 0, 0, .1)
    i = T.on('map'); T.C[i.i] *= (.86 + .2 * i.fbm(3, 3, 2))[:, None]; T.groove([(1.02, 4.20, -6.18), (2.48, 4.20, -6.18)], .02, .01, .3, only='Cab')
    T.save('DK_VanIn'); sticker()


def quilt(c, col, seed): s = cloth(c, col, ACG('Fabric030'), 1.4, .5, seed=seed, fold=.02, grime=.5); u, v = c.L[:, 0], c.L[:, 1]; z = np.minimum(np.abs(np.sin((u + v) * 7)), np.abs(np.sin((u - v) * 7))); s.H += .04 * step(z, 0, .45); s.mul(.72 + .3 * step(z, 0, .3)); return s
def webbing(c, col): s = cloth(c, col, ACG('Fabric030'), .8, .5, fold=0, grime=.6); s.over(step(-np.abs(np.abs(c.L[:, 1] - np.median(c.L[:, 1])) - .05), -.012, -.004) * .5, (150, 150, 140)); return s
def mat(c): s = rubber(c, (32, 31, 30), .85, .3, .5); u = np.where(np.abs(c.N[:, 1]) > .5, c.P[:, 0], c.P[:, 1]); s.H += .02 * step(np.abs(np.sin(u * 22)), .3, .8); s.mul(.85 + .25 * step(np.abs(np.sin(u * 22)), .3, .8)); s.over(step(c.fbm(1.1, 5, 5, .6), .5, .8) * .6 * step(c.N[:, 1], .3, .9), (104, 94, 78), .95); return s


def fan(c):
    P = c.P - np.float32((.62, 5.28, -6.58)); r = np.hypot(P[:, 0], P[:, 1]); a = np.arctan2(P[:, 1], P[:, 0]); s = Coat(c, (24, 24, 25), .6); bl = step(np.sin(a * 4 + r * 9), .1, .5); s.over(bl * .6, (74, 76, 78), .4); g = np.maximum(step(np.abs(np.sin(r * 75)), .82, .95), step(np.abs(np.sin(a * 9)), .97, .995)); s.over(g, (150, 150, 146), .35, .01); return s.dust(.4).shade(.4)


def gauges():
    """speed, revs, fuel and heat, a few lamps, kilometres"""
    im = Image.new('RGBA', (1072, 416), (14, 14, 15, 255)); d = ImageDraw.Draw(im); wh = (214, 208, 190)
    def dial(x, y, R, n, t0, t1, lab, val, step_):
        d.ellipse([x - R, y - R, x + R, y + R], fill=(22, 22, 24), outline=(72, 72, 74), width=6)
        for i in range(n * 5 + 1):
            t = math.radians(t0 + (t1 - t0) * i / n / 5); a, b = (R * .74 if i % 5 == 0 else R * .84), R * .92; d.line([(x + a * math.cos(t), y + a * math.sin(t)), (x + b * math.cos(t), y + b * math.sin(t))], fill=wh, width=6 if i % 5 == 0 else 3)
            if i % 5 == 0 and step_: s = str(i // 5 * step_); f = F_(int(R * .19)); d.text((x + R * .56 * math.cos(t) - d.textlength(s, font=f) / 2, y + R * .56 * math.sin(t) - R * .11), s, wh, font=f)
        t = math.radians(t0 + (t1 - t0) * val); d.line([(x, y), (x + R * .8 * math.cos(t), y + R * .8 * math.sin(t))], fill=(206, 70, 40), width=9); d.ellipse([x - R * .1, y - R * .1, x + R * .1, y + R * .1], fill=(40, 40, 42)); f = F_(int(R * .13)); d.text((x - d.textlength(lab, font=f) / 2, y + R * .34), lab, (150, 146, 134), font=f)
    dial(330, 208, 178, 7, 140, 400, 'KM/H', .0, 20); dial(716, 208, 178, 6, 140, 400, 'RPM x1000', .0, 1); dial(948, 116, 88, 4, 200, 340, 'FUEL', .30, 0); dial(948, 312, 88, 4, 200, 340, 'TEMP', .45, 0); d.rectangle([268, 316, 392, 350], fill=(30, 30, 30)); d.text((274, 316), '418206', wh, font=F_(32, 'mono'))
    for i, c in enumerate(((170, 40, 30), (60, 120, 60), (190, 120, 30), (50, 80, 150), (170, 40, 30), (190, 120, 30))): d.ellipse([54, 40 + i * 58, 88, 74 + i * 58], fill=tuple(int(q * .5) for q in c))
    return im


def radio():
    im = Image.new('RGBA', (816, 480), (38, 37, 36, 255)); d = ImageDraw.Draw(im); d.rounded_rectangle([40, 30, 776, 250], 10, fill=(18, 18, 19), outline=(84, 82, 78), width=5); [(d.ellipse([x - 48, 92, x + 48, 188], fill=(54, 53, 52), outline=(110, 108, 102), width=5), d.line([(x, 140), (x + 24, 104)], fill=(206, 200, 186), width=7)) for x in (112, 704)]
    d.rectangle([192, 60, 624, 112], fill=(58, 66, 50)); [d.line([(204 + i * 22, 66), (204 + i * 22, 84 if i % 4 else 98)], fill=(150, 160, 120), width=3) for i in range(19)]; d.line([(372, 62), (372, 110)], fill=(206, 70, 40), width=5); d.rectangle([222, 140, 594, 214], fill=(8, 8, 8), outline=(60, 60, 60), width=4); [d.rectangle([208 + i * 82, 224, 272 + i * 82, 242], fill=(96, 94, 90)) for i in range(5)]
    for i in range(3): x = 170 + i * 238; d.ellipse([x - 62, 296, x + 62, 420], fill=(26, 26, 27), outline=(90, 88, 84), width=5); d.rectangle([x - 8, 300, x + 8, 358], fill=(200, 194, 178)); d.arc([x - 84, 274, x + 84, 442], 200, 340, fill=(150, 146, 136), width=5)
    return im


def roadmap(seed):
    r = random.Random(seed + 2); im = Image.new('RGBA', (736, 352), (208, 204, 184, 255)); d = ImageDraw.Draw(im); d.polygon([(0, 260), (180, 232), (330, 290), (520, 262), (736, 312), (736, 352), (0, 352)], fill=(150, 176, 186))
    for _ in range(16): x, y = r.randint(0, 700), r.randint(0, 240); d.rectangle([x, y, x + r.randint(20, 80), y + r.randint(14, 50)], fill=r.choice(((186, 196, 160), (196, 188, 168), (190, 184, 170))))
    def road(w, c): 
        p = [(r.randint(-20, 60), r.randint(0, 250))]
        while p[-1][0] < 736: p.append((p[-1][0] + r.randint(50, 150), min(300, max(0, p[-1][1] + r.randint(-70, 70)))))
        d.line(p, fill=c, width=w, joint='curve')
    [road(5, (150, 146, 138)) for _ in range(9)]; [road(10, (196, 150, 70)) for _ in range(3)]; road(13, (170, 74, 54)); [d.line([(x, 0), (x, 352)], fill=(176, 172, 156), width=3) for x in (184, 368, 552)]; d.ellipse([392, 206, 444, 258], outline=(176, 34, 28), width=8); return im
