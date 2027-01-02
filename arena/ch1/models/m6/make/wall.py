"""M6_Wall1 (ground floor) and M6_Wall2 (upper floor): lime wash of the house front, 20 x 12 studs each = two bays (A left, B right). Every bay ends in the same strip, so any two fit together without a seam."""
from mk import *
def clouds(h, w, c, seed, oct=5): return noise(h, w, c, seed, oct)
def make(name, seed, top):
    H, W = 1228, 2048; q = 102.4; o = []                     # 102.4 pixels = 1 stud
    d = L_(pic('plastered_wall_03', 'diff', 1536)); hh = pic('plastered_wall_03', 'disp', 1536, 'L'); d = d / d.reshape(-1, 3).mean(0); hh = hh - hh.mean(); w2 = L_(pic('worn_plaster_wall', 'diff', 1024)); w2 = w2 / w2.reshape(-1, 3).mean(0); ps = L_(pic('plastered_stone_wall', 'diff', 1024)); ps /= ps.reshape(-1, 3).mean(0); ph = pic('plastered_stone_wall', 'disp', 1024, 'L')
    def bay(k): # one picture of 10 x 12 studs, a little wider than the bay
        sh = 211 * k + 97 * seed; T = lambda a, x=0, y=0: a[(np.arange(H) + y) % a.shape[0]][:, (np.arange(W // 2) + x) % a.shape[1]]; n = W // 2; y = (H - np.arange(H)[:, None]) / q; x = np.arange(n)[None] / q
        c = np.array(L_(np.float32(np.array([188, 188, 178]) / 255))) * (T(d, sh * 3, sh) ** .30) * (T(w2, sh, sh * 2) ** .35); h = T(hh, sh * 3, sh) * 1.0; r = np.full((H, n), .88, np.float32); K = seed * 17 + k * 101
        big = clouds(H, n, 3, K + 1); c = c * (.80 + .40 * big)[..., None]
        if not top: # painted foot band, 3.3 high, brushed by hand: the colour of the shutters, washed out
            edge = 3.3 + .05 * np.sin(x * 2.1 + k) + (clouds(H, n, 30, K + 2, 2) - .5) * .10; m = smooth(edge - y, -.02, .04); wear = smooth(clouds(H, n, 9, K + 3) + .20 * smooth(y, 1.1, .1) + .10 * (clouds(H, n, 60, K + 4, 2) - .5), .63, .71); br = .84 + .32 * clouds(H, n, 5, K + 5, 4, ) * 1; p = L_(np.float32(np.array([66, 84, 88]) / 255)) * (br * (.75 + .5 * T(d, sh * 3, sh).mean(-1)))[..., None]
            a = (m * (1 - .85 * wear))[..., None]; c = c * (1 - a) + p * a; h = h + a[..., 0] * .10; line = np.exp(-((y - edge - .16) / .035) ** 2) * (clouds(H, n, 14, K + 6) > .42); c = c * (1 - .55 * line[..., None])
        # plaster that fell off: bricks of mud and stone behind it
        spots = [((2.2, .7, .9, .5),), ((7.9, .6, .7, .6), (1.7, 10.9, .5, .3))][k] if not top else [((8.6, 11.5, .7, .4),), ((1.6, 2.6, .35, .45),)][k]
        e = np.full((H, n), 9.0, np.float32)
        for a, b, rx, ry in spots: e = np.minimum(e, np.hypot((x - a) / rx, (y - b) / ry) + (clouds(H, n, 8, K + 7) - .5) * 1.5 + (clouds(H, n, 40, K + 8, 2) - .5) * .3)
        hole = smooth(e, .92, .86)[..., None]; rim = np.exp(-((e - .97) / .07) ** 2)[..., None]; st = L_(np.float32(np.array([112, 98, 84]) / 255)) * T(ps, sh, sh * 5) ** 1.2; c = c * (1 - hole) + st * hole * .9; c = c * (1 + .28 * rim * (1 - hole)); h = h * (1 - hole[..., 0]) + (T(ph, sh, sh * 5) * .9 - 1.5) * hole[..., 0]; r = r + .06 * hole[..., 0]
        # cracks
        rr = np.random.RandomState(K); im = Image.new('L', (n, H), 0); D = ImageDraw.Draw(im)
        for _ in range(5):
            X, Y = rr.rand() * n * .8 + n * .1, rr.rand() * H; a = rr.rand() * 6.3
            for s in range(34): a += rr.normal(0, .34); X2, Y2 = X + 13 * math.cos(a), Y + 13 * math.sin(a); D.line([X, Y, X2, Y2], fill=int(230 * (1 - s / 40)), width=3 if s < 9 else 2); X, Y = X2, Y2
        cr = np.asarray(im.filter(ImageFilter.GaussianBlur(.8))).astype(np.float32) / 255; c = c * (1 - .62 * cr[..., None]); h = h - cr * .5
        # rain: runs down from the top, black algae; damp and moss at the foot
        dr = noise(H, n, 26, K + 9, 3, (1, .07)); f = smooth(y, 7.2, 12.0) * (.55 if top else .35) + (.12 if not top else .10); a = (smooth(dr, .50, .74) * f + (smooth(y, 11.0, 12.0) * .15 if top else 0))[..., None]; c = c * (1 - a) + c * L_(np.float32(np.array([92, 94, 82]) / 255)) * 2.0 * a
        if not top: a = (smooth(y + (clouds(H, n, 6, K + 10) - .5) * 2.4, 1.5, .1) * .75)[..., None]; c = c * (1 - a) + L_(np.float32(np.array([58, 62, 46]) / 255)) * (.6 + .8 * clouds(H, n, 40, K + 11, 3))[..., None] * a; r = r - .10 * a[..., 0]
        return c.astype(np.float32), h, r
    A, B, E = bay(0), bay(1), bay(0) ; n = W // 2; wz = int(1.1 * q); xs = np.arange(n); w = np.clip(np.minimum(xs, n - 1 - xs) / wz, 0, 1); w = w * w * (3 - 2 * w)
    out = []
    for i in range(3): # strip at the border: A rolled by half a bay, so its middle lies on the seam
        e = np.roll(A[i], n // 2 + 90, 1); f = w[None, :, None] if i == 0 else w[None]; out.append(np.concatenate([Z[i] * f + e * (1 - f) for Z in (A, B)], 1))
    c, h, r = out; N = normal(h.astype(np.float32), 5.5); save3(name, S_(c), N, np.clip(r + (clouds(H, W, 5, 3) - .5) * .1, .3, .97), 1024)
if __name__ == '__main__': make('M6_Wall1', 1, False); make('M6_Wall2', 2, True)
