import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT = '/tmp/claude-0/s/616169558719/scratchpad/fonts/Unifraktur.ttf'


class Ink:
    def __init__(s, size, skin, ink=(34, 40, 48)):
        s.size, s.skin, s.ink = size, skin, ink
        s.m = Image.new('L', size, 0)
        s.d = ImageDraw.Draw(s.m)

    def P(s, part, k, a, b):
        return part.pix(k, a, b)

    def sc(s, part, k):
        return part.pix(k, 1, 0)[0] - part.pix(k, 0, 0)[0]

    def skull(s, part, k, a, b, r):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        R = r * u
        d = s.d
        d.ellipse([x - R, y - R * 1.05, x + R, y + R * 0.75], fill=255)
        d.rounded_rectangle([x - R * 0.62, y + R * 0.3, x + R * 0.62, y + R * 1.25], radius=R * 0.25, fill=255)
        d.ellipse([x - R * 0.86, y - R * 0.88, x + R * 0.86, y + R * 0.58], fill=0)
        d.rounded_rectangle([x - R * 0.46, y + R * 0.45, x + R * 0.46, y + R * 1.08], radius=R * 0.2, fill=0)
        for sx in (-1, 1):
            d.ellipse([x + sx * R * 0.42 - R * 0.3, y - R * 0.22, x + sx * R * 0.42 + R * 0.3, y + R * 0.3], fill=255)
        d.polygon([(x, y + R * 0.3), (x - R * 0.13, y + R * 0.55), (x + R * 0.13, y + R * 0.55)], fill=255)
        d.line([(x - R * 0.46, y + R * 0.78), (x + R * 0.46, y + R * 0.78)], fill=255, width=max(1, int(R * 0.12)))
        for i in range(-2, 3):
            xx = x + i * R * 0.19
            d.line([(xx, y + R * 0.6), (xx, y + R * 1.0)], fill=255, width=max(1, int(R * 0.09)))
        for i in range(3):
            yy = y - R * 0.62 + i * R * 0.16
            d.line([(x - R * 0.12, yy), (x + R * 0.12, yy)], fill=180, width=max(1, int(R * 0.07)))

    def rose(s, part, k, a, b, r):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        R = r * u
        d = s.d
        w = max(2, int(R * 0.11))
        for sx in (-1, 1):
            lp = [(x + sx * R * 0.5, y + R * 0.75), (x + sx * R * 1.1, y + R * 0.8), (x + sx * R * 1.5, y + R * 1.2), (x + sx * R * 0.95, y + R * 1.3), (x + sx * R * 0.55, y + R * 1.05)]
            d.polygon(lp, fill=255)
            d.line([(x + sx * R * 0.6, y + R * 0.95), (x + sx * R * 1.3, y + R * 1.15)], fill=0, width=max(1, w // 2))
        d.line([(x, y + R * 0.8), (x + R * 0.08, y + R * 1.8)], fill=255, width=w)
        d.ellipse([x - R * 0.72, y - R * 0.95, x + R * 0.72, y + R * 0.15], fill=255)
        cup = [(x - R, y - R * 0.45), (x - R * 0.95, y + R * 0.3), (x - R * 0.5, y + R * 0.85), (x + R * 0.5, y + R * 0.85), (x + R * 0.95, y + R * 0.3), (x + R, y - R * 0.45), (x + R * 0.45, y - R * 0.1), (x - R * 0.45, y - R * 0.1)]
        d.polygon(cup, fill=255)
        d.arc([x - R * 0.42, y - R * 0.75, x + R * 0.42, y - R * 0.05], 160, 380, fill=0, width=w)
        d.arc([x - R * 0.2, y - R * 0.6, x + R * 0.2, y - R * 0.2], 330, 520, fill=0, width=w)
        d.line([(x - R * 0.95, y - R * 0.35), (x - R * 0.55, y + R * 0.15), (x + R * 0.05, y + R * 0.3), (x + R * 0.6, y + R * 0.1), (x + R * 0.95, y - R * 0.35)], fill=0, width=w, joint='curve')
        d.line([(x - R * 0.7, y + R * 0.45), (x, y + R * 0.62), (x + R * 0.7, y + R * 0.45)], fill=0, width=w, joint='curve')

    def dagger(s, part, k, a, b, L, rot=0.0):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        Lp = L * u
        ca, sa = math.cos(rot), math.sin(rot)
        def q(px, py):
            return (x + px * ca - py * sa, y + px * sa + py * ca)
        d = s.d
        d.polygon([q(-0.09 * Lp, -0.05 * Lp), q(0.09 * Lp, -0.05 * Lp), q(0, 0.62 * Lp)], fill=255)
        d.line([q(0, -0.03 * Lp), q(0, 0.5 * Lp)], fill=0, width=max(1, int(Lp * 0.025)))
        d.polygon([q(-0.22 * Lp, -0.1 * Lp), q(0.22 * Lp, -0.1 * Lp), q(0.18 * Lp, -0.04 * Lp), q(-0.18 * Lp, -0.04 * Lp)], fill=255)
        d.polygon([q(-0.05 * Lp, -0.1 * Lp), q(0.05 * Lp, -0.1 * Lp), q(0.045 * Lp, -0.34 * Lp), q(-0.045 * Lp, -0.34 * Lp)], fill=255)
        px, py = q(0, -0.38 * Lp)
        r = 0.06 * Lp
        d.ellipse([px - r, py - r, px + r, py + r], fill=255)

    def shade(s, part, k, a0, b0, a1, b1, seed, amt=110):
        import numpy as np
        x0, y0 = s.P(part, k, a0, b1)
        x1, y1 = s.P(part, k, a1, b0)
        w, h = int(x1 - x0), int(y1 - y0)
        rng = np.random.default_rng(seed)
        n = Image.fromarray((rng.random((max(2, h // 22), max(2, w // 22))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        n = n.point(lambda v: max(0, min(255, int((v - 120) * 2.2)))).filter(ImageFilter.GaussianBlur(14))
        n = n.point(lambda v: int(v * amt / 255))
        cur = s.m.crop((int(x0), int(y0), int(x0) + w, int(y0) + h))
        from PIL import ImageChops
        s.m.paste(ImageChops.lighter(cur, n), (int(x0), int(y0)))

    def star(s, part, k, a, b, r, rot=0.0, filled=True):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        R = r * u
        pts = []
        for i in range(10):
            t = rot - math.pi / 2 + i * math.pi / 5
            rr = R if i % 2 == 0 else R * 0.42
            pts.append((x + rr * math.cos(t), y + rr * math.sin(t)))
        if filled:
            s.d.polygon(pts, fill=255)
        else:
            s.d.polygon(pts, outline=255, width=max(2, int(R * 0.16)))

    def web(s, part, k, a, b, r):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        R = r * u
        w = max(1, int(R * 0.07))
        n = 8
        for i in range(n):
            t = i * 2 * math.pi / n
            s.d.line([(x, y), (x + R * math.cos(t), y + R * math.sin(t))], fill=255, width=w)
        for rr in (0.3, 0.55, 0.8, 1.0):
            for i in range(n):
                t0, t1 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
                p0 = (x + R * rr * math.cos(t0), y + R * rr * math.sin(t0))
                p1 = (x + R * rr * math.cos(t1), y + R * rr * math.sin(t1))
                mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
                cx, cy = x + (mx - x) * 0.9, y + (my - y) * 0.9
                s.d.line([p0, (cx, cy), p1], fill=255, width=w, joint='curve')

    def wire(s, part, k, a0, a1, b, amp=0.05):
        u = s.sc(part, k)
        n = 40
        pts1, pts2 = [], []
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            ph = (a * 6.0) * math.pi
            pts1.append(s.P(part, k, a, b + amp * math.sin(ph)))
            pts2.append(s.P(part, k, a, b - amp * math.sin(ph)))
        w = max(2, int(u * 0.03))
        s.d.line(pts1, fill=255, width=w, joint='curve')
        s.d.line(pts2, fill=255, width=w, joint='curve')
        a = a0 + 1 / 12
        while a < a1:
            x, y = s.P(part, k, a, b)
            L = u * 0.06
            s.d.line([(x - L, y - L), (x + L, y + L)], fill=255, width=w)
            s.d.line([(x - L, y + L), (x + L, y - L)], fill=255, width=w)
            a += 1 / 3

    def band(s, part, k, b0, b1):
        x0, y0 = s.P(part, k, 0, b1)
        x1, y1 = s.P(part, k, part.dims(k)[0], b0)
        s.d.rectangle([x0, y0, x1, y1], fill=255)

    def text(s, part, k, a, b, txt, h, rot=0):
        u = s.sc(part, k)
        x, y = s.P(part, k, a, b)
        f = ImageFont.truetype(FONT, max(8, int(h * u)))
        bb = f.getbbox(txt)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
        t = Image.new('L', (tw + 8, th + 8), 0)
        ImageDraw.Draw(t).text((4 - bb[0], 4 - bb[1]), txt, font=f, fill=255)
        if rot:
            t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        s.m.paste(255, (int(x - t.width / 2), int(y - t.height / 2)), t)

    def flames(s, part, k, a0, a1, b0, h):
        n = 4
        u = s.sc(part, k)
        for i in range(n):
            a = a0 + (a1 - a0) * (i + 0.5) / n
            hw = (a1 - a0) / n * 0.62
            hh = h * (0.75 + 0.25 * math.sin(i * 2.3 + 1))
            lean = 0.12 * math.sin(i * 1.7)
            left, right = [], []
            for j in range(13):
                t = j / 12
                wdt = hw * (1 - t) ** 0.8 * (1 + 0.35 * math.sin(t * math.pi))
                cx = a + lean * t ** 2 + 0.05 * math.sin(t * 5 + i)
                bb = b0 + hh * t
                left.append(s.P(part, k, cx - wdt, bb))
                right.append(s.P(part, k, cx + wdt, bb))
            s.d.polygon(left + right[::-1], fill=255)
            il, ir = [], []
            for j in range(9):
                t = j / 8
                wdt = hw * 0.35 * (1 - t)
                cx = a + lean * 0.6 * t ** 2
                bb = b0 + 0.05 + hh * 0.5 * t
                il.append(s.P(part, k, cx - wdt, bb))
                ir.append(s.P(part, k, cx + wdt, bb))
            s.d.polygon(il + ir[::-1], fill=0)

    def apply(s, img, strength=0.88):
        m = s.m.filter(ImageFilter.GaussianBlur(0.9))
        ink = Image.new('RGB', s.size, s.ink)
        a = m.point(lambda v: int(v * strength))
        img.paste(ink, (0, 0), a)
        return img
