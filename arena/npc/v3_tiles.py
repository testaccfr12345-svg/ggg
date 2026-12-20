# Seamless fabric tiles for the Soldier v3 clothes (drawn by hand in code, 1024 px, 4x supersampled).
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, random
random.seed(3)
N = 1024; S = 2; M = N * S
def wrap_draw(draw_fn):
    img = Image.new("RGBA", (M, M), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    for ox in (-M, 0, M):
        for oy in (-M, 0, M):
            draw_fn(d, ox, oy)
    return img
def bez(p0, p1, p2, n=24):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [k / n for k in range(n + 1)]]
def tear(k=1.0):
    # paisley teardrop in unit space (y up): round bulb at the bottom, tip up and curling to the right
    arc = [(math.cos(math.radians(a)) * k, math.sin(math.radians(a)) * k) for a in range(20, -201, -6)]
    L = arc[-1]; R = arc[0]; T = (0.85 * k, 2.3 * k)
    up = bez(L, (-1.0 * k, 1.7 * k), T)
    down = bez(T, (1.35 * k, 1.15 * k), R)
    return arc + up[1:] + down[1:-1]
def paisley(d, cx, cy, s, rot, col, line, accent):
    c, si = math.cos(rot), math.sin(rot)
    def P(u, v): x, y = u * s, -v * s; return (cx + x * c - y * si, cy + x * si + y * c)
    outer = [P(u, v) for (u, v) in tear(1.0)]
    d.polygon(outer, fill=col, outline=line)
    d.line(outer + [outer[0]], fill=line, width=max(1, int(s * 0.05)))
    inner = [P(u * 0.62 - 0.05, v * 0.62 - 0.12) for (u, v) in tear(1.0)]
    d.line(inner + [inner[0]], fill=line, width=max(1, int(s * 0.04)))
    ring = tear(1.0)
    for k in range(0, len(ring), 3):                                  # dotted border just inside the outline, in gold
        u, v = ring[k]; x, y = P(u * 0.82, v * 0.82); r = s * 0.032; d.ellipse((x - r, y - r, x + r, y + r), fill=accent)
    fx, fy = P(-0.05, -0.15)                                          # little flower in the bulb
    for k in range(6):
        a = k * math.pi / 3; x, y = fx + math.cos(a) * s * 0.14, fy + math.sin(a) * s * 0.14; r = s * 0.08
        d.ellipse((x - r, y - r, x + r, y + r), fill=line)
    r = s * 0.06; d.ellipse((fx - r, fy - r, fx + r, fy + r), fill=accent)
def shirt_tile():
    base = Image.new("RGBA", (M, M), (14, 14, 17, 255))
    motifs = []
    grid = 5
    for gy in range(grid):
        for gx in range(grid):
            cx = (gx + 0.5 + (0.5 if gy % 2 else 0)) * M / grid + random.uniform(-20, 20) * S
            cy = (gy + 0.5) * M / grid + random.uniform(-20, 20) * S
            motifs.append((cx % M, cy % M, random.uniform(0.0, 2 * math.pi), random.uniform(0.85, 1.1)))
    def draw(d, ox, oy):
        for cx, cy, rot, sc in motifs:
            paisley(d, cx + ox, cy + oy, 52 * S * sc, rot, (27, 26, 31, 255), (58, 54, 52, 255), (150, 112, 44, 255))
            # small filler sprigs between motifs
            for k in range(3):
                a = rot + k * 2.1; x = cx + ox + math.cos(a) * 150 * S; y = cy + oy + math.sin(a) * 150 * S
                d.ellipse((x - 5 * S, y - 5 * S, x + 5 * S, y + 5 * S), fill=(44, 42, 44, 255))
    layer = wrap_draw(draw)
    img = Image.alpha_composite(base, layer)
    # silk weave: fine horizontal + vertical threads, slight brightness noise
    w = Image.effect_noise((M, M), 18).convert("L").filter(ImageFilter.GaussianBlur(0.6))
    img = Image.blend(img.convert("RGB"), Image.merge("RGB", (w, w, w)).point(lambda p: p * 0.25 + 8), 0.08)
    return img.resize((N, N), Image.LANCZOS)
def denim_tile():
    img = Image.new("RGB", (M, M), (34, 50, 82)); d = ImageDraw.Draw(img)
    # twill: diagonal threads, light weft showing between dark warp
    for i in range(-M, M * 2, 5 * S):
        c = random.randint(-8, 8); col = (44 + c, 62 + c, 98 + c)
        d.line([(i, 0), (i - M, M)], fill=col, width=2 * S)
    for k in range(9000):
        x, y = random.randrange(M), random.randrange(M); l = random.randint(3, 10) * S; c = random.randint(70, 120)
        d.line([(x, y), (x + l, y - l)], fill=(c - 30, c - 10, c + 20), width=1)
    n = Image.effect_noise((M, M), 30).convert("L").filter(ImageFilter.GaussianBlur(3))
    img = Image.blend(img, Image.merge("RGB", (n, n, n)).point(lambda p: p * 0.5), 0.12)
    return img.resize((N, N), Image.LANCZOS)
def leather_tile():
    img = Image.new("RGB", (M, M), (96, 58, 28)); n = Image.effect_noise((M, M), 60).convert("L")
    pores = n.filter(ImageFilter.GaussianBlur(1.2)); big = Image.effect_noise((M, M), 40).convert("L").filter(ImageFilter.GaussianBlur(14))
    img = ImageChops.multiply(img, Image.merge("RGB", (pores, pores, pores)).point(lambda p: 150 + p * 0.4))
    img = ImageChops.multiply(img, Image.merge("RGB", (big, big, big)).point(lambda p: 170 + p * 0.33))
    return img.resize((N, N), Image.LANCZOS)
def cotton_tile():
    img = Image.new("RGB", (M, M), (214, 211, 202)); n = Image.effect_noise((M, M), 25).convert("L").filter(ImageFilter.GaussianBlur(0.8))
    return Image.blend(img, Image.merge("RGB", (n, n, n)), 0.1).resize((N, N), Image.LANCZOS)
shirt_tile().save("tile_shirt.png"); denim_tile().save("tile_denim.png"); leather_tile().save("tile_leather.png"); cotton_tile().save("tile_cotton.png")
print("ok")
