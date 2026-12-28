# SafeBig: the old safe of the money house (hero). Sets Safe (1024) and SafeDial (512). python safe.py uv|C|N|R|dial|write
# It came out of a burnt shop: blisters and soot at its lower left corner.
from surfs import *
BURN = ((-2.1, .2, 1.2), 3.1, 1.0)
surf('sgreen', col=(60, 73, 66), rough=.36, photo='green_metal_rust', pmix=.5, psat=.12, tile=3.3, hd=.006, big=.12, wear=.5, wearcol=(118, 112, 100), scr=.5, scrcol=(116, 122, 112), rust=.14, drip=.3, grime=.75, dust=.6, blister=BURN, round=.035)
surf('sinside', col=(122, 116, 102), rough=.62, photo='green_metal_rust', pmix=.35, psat=0, tile=3.3, hd=.004, wear=.4, wearcol=(92, 88, 80), scr=.35, scrcol=(92, 90, 84), grime=.8, drip=.12, dust=.35, ao=.6)
surf('ssteel', 'machined', blister=BURN)
U = {}
DOOR = (-.1, 3.42); HAND = (-.1, 2.12); HINGE = (1.72, 0, 1.64); CY = 2.67


def _db(c, n):   # the front and the mouth are looked at, the back stands at a wall
    if n[2] < -.6: return .30
    if c[2] < .7 and abs(c[0]) < 1.32 and .9 < c[1] < 4.45: return .72
    return 1.5 if n[2] > .6 else .62 if n[1] > .6 else .75


@unit(U, 'Body', floor=True, dens=_db)
def _(s):
    o = rrect(3.8, 4.66, .26, 3, 0, CY); R = lambda w, h: rrect(w, h, .09, 3, 0, CY)
    s.prism(o, -1.62, 1.40, 'sgreen', bev=.1, caps='foot'); s.loft([(o, 1.40), (inset(o, .09), 1.50)], 'sgreen'); s.ring(inset(o, .09), R(3.06, 3.86), 1.5, 'sgreen')
    s.loft([(R(3.06, 3.86), 1.5), (R(3.06, 3.86), 1.28), (R(2.9, 3.7), 1.28), (R(2.9, 3.7), 1.06), (R(2.74, 3.54), 1.06), (R(2.74, 3.54), .82), (R(2.62, 3.42), .82), (R(2.62, 3.42), .76)], 'ssteel')
    s.loft([(R(2.62, 3.42), .76), (R(2.62, 3.42), -1.3)], 'sinside', caps='top')
    for y in (1.95, 3.02):
        s.box((0, y, -.32), (2.6, .05, 1.92), 'sinside'); s.box((0, y - .035, .66), (2.6, .12, .04), 'sinside', .01)
    # a small locker inside, on the left
    s.box((-.78, 3.70, -.36), (1.04, 1.30, 1.84), 'sinside', skip='zYyx'); s.box((-.78, 3.70, .60), (.92, 1.14, .09), 'sinside', .015, skip='z'); s.cyl((-.44, 3.72, .67), .055, .06, 'brass', 'z', 10); s.box((-.44, 3.72, .702), (.012, .05, .008), 'hole'); s.box((-1.18, 3.98, .65), (.05, .2, .04), 'machined', .01); s.box((-1.18, 3.40, .65), (.05, .2, .04), 'machined', .01)
    for y in (1.5, CY, 3.84): s.lathe((-1.368, y, .95), [(.0, 0), (.145, 0)], 'hole', 12, axis='x')
    s.box((0, .17, -.06), (3.46, .34, 2.86), 'iron', .03, skip='yY')
    for y in (1.42, 3.92):
        s.lathe((HINGE[0], y, HINGE[2]), [(0, -.44), (.05, -.42), (.07, -.38), (.13, -.36), (.145, -.33), (.145, -.01), (0, -.01)], 'nickel', 14); s.box((1.66, y - .18, 1.52), (.30, .32, .06), 'nickel', .015, skip='z')


@unit(U, 'Door', dens=lambda c, n: .8 if c[2] < 1.3 and n[2] < .2 else 1.75 if n[2] > .3 else 1.2)
def _(s):
    R = lambda w, h, r=.08: rrect(w, h, r, 3, 0, CY); a, b = R(3.0, 3.8), R(3.0 - .10, 3.8 - .10, .06)
    s.loft([(R(2.68, 3.48), .90), (R(2.68, 3.48), 1.08), (R(2.84, 3.64), 1.08), (R(2.84, 3.64), 1.30), (a, 1.30)], 'ssteel', caps='foot')
    s.loft([(a, 1.30), (a, 1.60), (b, 1.65)], 'sgreen'); p = R(2.52, 3.32, .1); q = R(2.44, 3.24, .08)
    s.ring(b, p, 1.65, 'sgreen'); s.loft([(p, 1.65), (q, 1.61)], 'sgreen', caps='top')
    s.prism(R(2.2, 3.0, .06), .84, .90, 'sinside', caps='foot', bev=.02)
    for x in (-.98, 0, .98):
        for y in (1.27, CY, 4.07):
            if x or y != CY: s.cyl((x, y, .835), .05, .03, 'machined', 'z', 8, caps='foot')
    s.box((-.1, 3.42, .80), (.62, .62, .09), 'iron', .02, skip='Z'); s.cyl((-.1, 2.12, .80), .2, .1, 'machined', 'z', 12, caps='foot'); s.box((-.62, CY, .80), (.10, 2.6, .05), 'machined', .01, skip='Z'); s.box((-.36, 2.12, .80), (.5, .10, .045), 'machined', .01, skip='Z')
    for y in (1.5, CY, 3.84): s.cyl((1.40, y, .99), .10, .16, 'machined', 'x', 10, caps='top')
    # ring of the dial with its mark, foot of the handle, plate
    x, y = DOOR; s.lathe((x, y, 1.61), [(.50, 0), (.50, .035), (.465, .075), (.395, .075), (.385, .02), (0, .02)], 'nickel', 30, axis='z'); s.prism([(x - .035, y + .468), (x, y + .395), (x + .035, y + .468)], 1.68, 1.692, 'mark', caps='top')
    x, y = HAND; s.lathe((x, y, 1.61), [(.27, 0), (.27, .03), (.21, .07), (0, .07)], 'nickel', 22, axis='z')
    s.prism([(.36 * math.cos(tau * i / 22) - .1, .15 * math.sin(tau * i / 22) + 4.18) for i in range(22)], 1.61, 1.635, 'brass', caps='top')
    for i in (-1, 1): s.cyl((-.1 + i * .30, 4.18, 1.638), .018, .012, 'machined', 'z', 6, caps='top')
    for y in (1.42, 3.92):
        s.lathe((HINGE[0], y, HINGE[2]), [(0, .01), (.145, .01), (.145, .33), (.13, .36), (.07, .38), (.05, .42), (0, .44)], 'nickel', 14); s.prism([(1.0, y + .06), (1.62, y + .02), (1.62, y + .32), (1.0, y + .28), (.90, y + .17)], 1.64, 1.70, 'nickel', bev=.015, caps='top'); s.box((1.63, y + .17, 1.665), (.12, .28, .09), 'nickel', .01)
        for x in (1.06, 1.38): s.cyl((x, y + .17, 1.705), .035, .02, 'machined', 'z', 8, caps='top')
    s.decal('pinstripe', (0, CY, 1.61), (2.40, 3.20), worn=.55, only=['sgreen'], depth=.05); s.decal('plate', (-.1, 4.18, 1.635), (.68, .27), only=['brass'])
    s.touch((-.1, 3.1, 1.61), 1.0, .22, ['sgreen']); s.touch((-1.45, 2.4, 1.6), .55, .5, ['sgreen'])


surf('mark', col=(206, 70, 44), rough=.4, grime=.2, drip=0, round=0)


@unit(U, 'Handle')
def _(s):
    x, y = HAND; s.lathe((x, y, 1.66), [(.14, 0), (.125, .06), (.11, .24), (.16, .29), (.175, .34), (.175, .42), (.13, .47), (.05, .49), (0, .49)], 'nickel', 16, axis='z')
    for i in range(5):
        a = math.radians(90 + 72 * i); c, q = math.cos(a), math.sin(a); s.tube([(x + c * r, y + q * r, 1.66 + z) for r, z in ((.13, .37), (.30, .375), (.52, .42))], [.050, .042, .048], 'nickel', 8, caps=False)
        s.lathe((x + c * .56, y + q * .56, 2.09), [(0, -.085), (.052, -.068), (.083, -.02), (.083, .02), (.052, .068), (0, .085)], 'nickel', 10, axis='x', rot=RZ(math.degrees(a)))


@unit(U, 'Bolts')
def _(s):
    for y in (1.5, CY, 3.84): s.cyl((-1.36, y, .99), .115, .52, 'machined', 'x', 12, bev=.025, caps='foot')


D2 = {}
surf('dialblack', col=(20, 20, 21), rough=.34, grime=.5, grimecol=(60, 52, 40), drip=0, wear=.45, wearcol=(130, 122, 104), scr=.25, scrcol=(96, 94, 88), big=.08, dust=0)
surf('grip', col=(28, 28, 29), rough=.38, grime=.5, grimecol=(58, 50, 38), drip=0, wear=.8, wearcol=(140, 130, 110), big=.08)


@unit(D2, 'Dial')
def _(s):
    x, y = DOOR; s.lathe((x, y, 1.635), [(.36, 0), (.375, .02), (.372, .05), (.345, .065), (.17, .085)], 'dialblack', 40, axis='z')
    n = 28; star = lambda r: [((r + (.012 if i % 2 else 0)) * math.cos(tau * i / n / 2) + x, (r + (.012 if i % 2 else 0)) * math.sin(tau * i / n / 2) + y) for i in range(n * 2)]
    s.loft([(star(.165), 1.71), (star(.160), 1.90)], 'grip'); s.loft([(star(.160), 1.90), ([(x + .135 * math.cos(tau * i / n / 2), y + .135 * math.sin(tau * i / n / 2)) for i in range(2 * n)], 1.925)], 'grip', caps='top')
    s.decal('dial', (x, y, 1.70), (.70, .70), only=['dialblack'], depth=.06)


def writer(o):
    with bpy.data.libraries.load(f'{BL}/SafeDial.blend') as (a, b): b.objects = ['Dial']
    d = b.objects[0]; bpy.context.scene.collection.objects.link(d); S = {'set': 'Safe'}
    write('SafeBig', {'Body': (o['Body'], S), 'Door': (o['Door'], S), 'Handle': (o['Handle'], S), 'Bolts': (o['Bolts'], S), 'Dial': (d, {'set': 'SafeDial'})},
          colliders=[((0, 2.5, -.05), (3.8, 5, 3.3))], tags=['cover'], attrs={'Kind': 'safe'},
          hinges=[{'mesh': 'Door', 'with': ['Dial', 'Handle', 'Bolts'], 'at': HINGE, 'axis': [0, 1, 0], 'open': 112, 'note': 'opens to the front (+z), hinge on the right'},
                  {'mesh': 'Handle', 'at': (HAND[0], HAND[1], 1.66), 'axis': [0, 0, 1], 'open': -144, 'note': 'turns with the clock seen from the front; the bolts draw back while it turns'},
                  {'mesh': 'Bolts', 'at': (0, 0, 0), 'slide': [.27, 0, 0], 'note': 'moves to +x (into the door) when the handle turns'},
                  {'mesh': 'Dial', 'at': (DOOR[0], DOOR[1], 1.635), 'axis': [0, 0, 1], 'step': 3.6, 'note': '100 numbers with the clock, 0 is at the mark'}],
          note='shelves: floor y 0.98, 1.98, 3.05; inside 2.6 wide, z -1.3 to 0.7. Cash for it: CashSafe (same pivot). Take cover behind it, it is 5 high')


if __name__ == '__main__':
    m = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if m in ('dial', 'all'):
        sys.argv[1:] = ['uv']; steps('SafeDial', D2, {}, None, 512, 512, 256, margin=.006); sys.argv[1:] = ['CNR']; steps('SafeDial', D2, {}, None, 512, 512, 256, spp=12)
        sys.argv[1:] = [m]
    if m != 'dial': steps('Safe', U, {'Handle': 1.25, 'Bolts': .7}, writer, spp=6)
