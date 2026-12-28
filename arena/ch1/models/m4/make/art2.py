# pictures for the booth, the deck and the small things. python art2.py
from art import *
KAL = '/tmp/claude-0/s/397983799441/scratchpad/rig/home/.local/share/rustudio/studio/content/fonts/Kalam-Regular.ttf'
hand = lambda s: ImageFont.truetype(KAL, int(s))
INK = (34, 36, 44, 255); G2 = {}


def board(w, h, col, r=0, edge=None, ew=10):
    im = new(w, h); d = ImageDraw.Draw(im); d.rounded_rectangle([2, 2, w - 3, h - 3], r, fill=(*col, 255), outline=(*edge, 255) if edge else None, width=ew); return im, d


def paper(w, h, seed, col=(216, 210, 192)):
    n = fractal(w, h, seed, 5, 6, .6)[..., None]; a = np.zeros((h, w, 4), np.float32); a[..., :3] = np.array(col) * (.86 + .2 * n); a[..., 3] = 255; im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA'); return im, ImageDraw.Draw(im)


@art
def signs():
    CR, PG = (206, 202, 182), (34, 74, 72)
    im, d = board(900, 1200, CR, 24, PG, 18); d.rectangle([18, 18, 882, 230], fill=(*PG, 255)); text(d, (450, 128), 'PAY AT THE BOOTH', font(BOLD, 98), (*CR, 255), 2)
    for i, (a, b) in enumerate((('1 HOUR', '2'), ('EVENING', '6'), ('UNTIL 24:00', '8'), ('MONTH', '90'))):
        y = 330 + i * 150; d.text((70, y), a, font=font(BOLD, 104), fill=INK, anchor='lm'); d.text((830, y), b, font=font(BOLD, 120), fill=INK, anchor='rm'); d.line([(70, y + 70), (830, y + 70)], fill=(*PG, 255), width=4)
    d.rounded_rectangle([60, 930, 840, 1130], 14, fill=(*PG, 255)); text(d, (450, 990), 'LOST YOUR TICKET?', font(BOLD, 74), (*CR, 255), 3); text(d, (450, 1078), 'YOU PAY THE FULL DAY', font(BOLD, 74), (*CR, 255), 2); save(im, 'rates')
    im, d = board(1500, 560, PG, 40, CR, 16); d.text((60, 285), '2', font=font(BOLD, 640), fill=(*CR, 255), anchor='lm'); d.text((430, 170), 'LEVEL TWO', font=font(BOLD, 190), fill=(*CR, 255), anchor='lm'); d.text((430, 330), 'remember your row', font=font('Carlito', 118), fill=(*CR, 255), anchor='lm'); d.text((430, 455), 'A   B   C   D', font=font(BOLD, 124), fill=(206, 176, 88, 255), anchor='lm'); save(im, 'level2')
    im, d = board(1800, 210, (206, 202, 182), 0); [d.polygon([(x, 0), (x + 90, 0), (x + 10, 210), (x - 80, 210)], fill=(30, 32, 34, 255)) for x in range(80, 460, 180)]; [d.polygon([(x, 0), (x + 90, 0), (x + 10, 210), (x - 80, 210)], fill=(30, 32, 34, 255)) for x in range(1420, 1900, 180)]; d.rectangle([470, 0, 1330, 210], fill=(206, 202, 182, 255)); text(d, (900, 108), 'HEIGHT 2.8 m', font(BOLD, 138), (30, 32, 34, 255), 4); save(im, 'height')
    im, d = board(700, 260, (190, 160, 96), 16, (92, 66, 30), 10); text(d, (350, 92), 'LIGHT', font(SERIF, 104), (52, 36, 18, 255), 16); text(d, (350, 190), 'ONE COIN', font(SERIF, 74), (52, 36, 18, 255), 10); save(im, 'light')
    im = new(512, 512); d = ImageDraw.Draw(im); d.ellipse([4, 4, 508, 508], fill=(214, 210, 194, 255)); f = font(BOLD, 74)
    for i in range(60): a = i / 60 * math.tau; r0 = 206 if i % 5 else 190; d.line([(256 + r0 * math.sin(a), 256 - r0 * math.cos(a)), (256 + 226 * math.sin(a), 256 - 226 * math.cos(a))], fill=INK, width=4 if i % 5 else 10)
    for i in range(1, 13): a = i / 12 * math.tau; d.text((256 + 150 * math.sin(a), 256 - 150 * math.cos(a)), str(i), font=f, fill=INK, anchor='mm')
    text(d, (256, 330), 'QUARTZ', font(SANS, 24), INK, 5); save(im, 'dial')


@art
def keys():
    im = new(1300, 950); d = ImageDraw.Draw(im); f = font(BOLD, 92)
    for i in range(12): x, y = 160 + i % 6 * 196, 96 + i // 6 * 440; d.rounded_rectangle([x - 70, y - 46, x + 70, y + 46], 10, fill=(212, 206, 184, 255)); text(d, (x, y + 4), str(i + 1), f, INK)
    save(im, 'hooks')
    for n in (2, 5, 8, 11): im = new(256, 256); d = ImageDraw.Draw(im); text(d, (128, 136), str(n), font(BOLD, 270 if n < 10 else 220), (30, 30, 34, 255), -4); save(im, f'tag{n}')
    im = new(256, 256); d = ImageDraw.Draw(im); c = (206, 206, 198, 255); d.rounded_rectangle([84, 118, 172, 206], 14, outline=c, width=16); d.arc([98, 56, 158, 176], 180, 330, fill=c, width=16); save(im, 'padlock')
    im = new(256, 256); d = ImageDraw.Draw(im); c = (206, 206, 198, 255); d.polygon([(70, 106), (110, 106), (150, 66), (150, 190), (110, 150), (70, 150)], fill=c); [d.arc([120 - 0, 128 - r, 120 + 2 * r * .8, 128 + r], -50, 50, fill=c, width=12) for r in (50, 80)]; save(im, 'horn')
    # ticket out of the machine
    im, d = paper(620, 950, 5, (222, 216, 200)); d.rectangle([0, 0, 620, 150], fill=(36, 78, 76, 255)); text(d, (310, 80), 'HOLLIS GARAGE', font(BOLD, 82), (222, 216, 200, 255), 3)
    for t, y, s, f in (('LEVEL 2   BAY 2', 220, 58, MONO), ('SUNDAY', 330, 62, MONO), ('in    23:04', 410, 58, MONO), ('paid until', 540, 84, BOLD), ('24:00', 680, 210, BOLD)): text(d, (310, y), t, font(f, s), INK, 2)
    for i in range(70):
        x = 40 + i * 7.8; w = random.Random(i).choice((2, 3, 5)); d.rectangle([x, 800, x + w, 900], fill=INK)
    [d.polygon([(x, 950), (x + 10, 936), (x + 20, 950)], fill=(0, 0, 0, 0)) for x in range(0, 620, 20)]; save(im, 'ticket')
    # papers of the night man
    im, d = paper(700, 520, 9, (222, 206, 142)); [d.text((46, 36 + i * 84), t, font=hand(68), fill=(36, 48, 92, 255)) for i, t in enumerate(('Phones do not work', 'below the ramp.', 'Shout.'))]; d.text((400, 390), 'nights: Ivo', font=hand(50), fill=(36, 48, 92, 255)); save(im, 'note')
    im, d = paper(620, 800, 13); text(d, (310, 70), 'NIGHTS, DECEMBER', font(BOLD, 62), INK, 1)
    for i in range(8): d.line([(30, 130 + i * 82), (590, 130 + i * 82)], fill=(70, 70, 76, 255), width=3)
    for i, t in enumerate(('Mo  Ivo', 'Tu  Ivo', 'We  Ivo', 'Th  Ivo', 'Fr  nobody', 'Sa  Ivo', 'Su  sent home')): d.text((50, 134 + i * 82), t, font=hand(58), fill=(36, 48, 92, 255) if i not in (4, 6) else (150, 34, 30, 255))
    save(im, 'rota')
    im = new(400, 400); d = ImageDraw.Draw(im)     # a black thumb on the peak: oil of the workshop
    for r_, a0, a1 in [(r, r * 7 % 40 - 20, 330 + r * 11 % 40) for r in range(14, 176, 15)]: d.arc([200 - r_ * .74, 200 - r_, 200 + r_ * .74, 200 + r_], a0, a1, fill=(14, 12, 12, 255), width=11)
    u = new(400, 400); ImageDraw.Draw(u).ellipse([70, 30, 330, 370], fill=(16, 13, 13, 120)); u = u.filter(ImageFilter.GaussianBlur(14)); u.alpha_composite(im); save(eat(u.filter(ImageFilter.GaussianBlur(1.0)), 7, .08, 10, .25), 'thumb')
    im = new(512, 512); d = ImageDraw.Draw(im); C = (226, 214, 190, 255); d.ellipse([20, 20, 492, 492], outline=C, width=18); text(d, (256, 170), "MARCO'S", font(BOLD, 104), C, 2); text(d, (256, 262), 'AUTO', font(BOLD, 112), C, 14); d.line([(130, 330), (380, 330)], fill=C, width=8); d.polygon([(150, 360), (196, 350), (214, 372), (330, 384), (346, 366), (384, 376), (366, 398), (384, 422), (340, 420), (326, 404), (210, 394), (188, 412)], fill=C); save(im, 'capbadge')
    im = new(256, 256); d = ImageDraw.Draw(im); C = (62, 44, 24, 255); text(d, (128, 122), '1', font(SERIF, 190), C); d.ellipse([12, 12, 244, 244], outline=C, width=6); [d.ellipse([128 + 106 * math.cos(a) - 4, 128 + 106 * math.sin(a) - 4, 128 + 106 * math.cos(a) + 4, 128 + 106 * math.sin(a) + 4], fill=C) for a in np.linspace(0, math.tau, 37)]; save(im, 'coin')
    im = new(1024, 128); d = ImageDraw.Draw(im); [d.polygon([(x, 0), (x + 64, 0), (x + 0, 128), (x - 64, 128)], fill=(28, 30, 32, 255)) for x in range(0, 1100, 128)]; save(im, 'hazb')


@art
def steel():
    im, d = board(900, 404, (206, 202, 182), 10, (120, 34, 30), 14); text(d, (450, 130), 'LEAVE THE KEY.', font(BOLD, 128), (120, 34, 30, 255), 2); text(d, (450, 268), 'WE MOVE THE CARS.', font(BOLD, 90), INK, 1); save(im, 'leave')
    im = new(1200, 120); d = ImageDraw.Draw(im); [text(d, (158 + i * 294, 60), f'ROW {i + 1}', font(BOLD, 92), INK, 2) for i in range(4)]; save(im, 'rows')
    im, d = paper(1050, 180, 21, (222, 206, 142)); d.text((30, 14), 'Row 3 falls out when it rains.', font=hand(66), fill=(36, 48, 92, 255)); d.text((30, 92), 'Hit the lid. Ivo', font=hand(60), fill=(36, 48, 92, 255)); save(im, 'fuse')
    im = new(450, 400); d = ImageDraw.Draw(im); d.polygon([(225, 14), (438, 386), (12, 386)], fill=(196, 160, 66, 255)); d.line([(225, 14), (438, 386), (12, 386), (225, 14)], fill=(30, 30, 30, 255), width=16, joint='curve'); d.polygon([(250, 110), (170, 262), (222, 262), (196, 356), (290, 218), (236, 218)], fill=(30, 30, 30, 255)); save(im, 'bolt')
    im = new(1200, 900); d = ImageDraw.Draw(im); t = Image.new('RGBA', (1000, 300)); q = ImageDraw.Draw(t); q.text((20, 60), 'Friday the 23rd.', font=hand(128), fill=(38, 34, 78, 255)); t = t.rotate(4, expand=True); im.alpha_composite(t, (110, 260)); text(d, (600, 846), 'HOLLIS PHOTO  9 x 12', font('Carlito', 40), (150, 142, 124, 255), 6); save(im, 'friday')


if __name__ == '__main__':
    for n in sys.argv[1:] or ('signs', 'keys', 'steel'): DO[n]()
