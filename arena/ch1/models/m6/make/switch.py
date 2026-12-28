"""M6_Switch: the main switch of the house. Slate on an iron frame, two knife switches as thick as a wrist, both levers are own meshes: HOLD with both thumbs, they come down together."""
from mk import *
surf('slate', col=(88, 95, 100), photo='scuffed_cement', tile=5, gain=.5, chroma=.1, rough=.5, bump=.18, wear=.5, wearcol=(112, 116, 118), wearw=.05, grime=.7, dust=.0, big=.22, speck=.12, vary=0, chips=0); surf('copper', col=(126, 96, 76), rough=.34, wear=.6, wearcol=(182, 146, 116), wearr=-.1, grime=.9, grimecol=(46, 44, 36), big=.25, bump=.1)
surf('porcelain', col=(206, 202, 188), rough=.22, wear=.15, wearcol=(120, 110, 96), grime=.8, grimecol=(84, 72, 54), big=.05, bump=.05); surf('gripwood', like='mesquite', gain=.35, col=(74, 40, 30), rough=.30, wear=.8, wearcol=(140, 96, 66), wearw=.09, dust=0); surf('frameiron', like='iron', col=(62, 72, 72), wear=.6, rust=.30, drip=.3, chips=.35); surf('dialw', col=(212, 206, 186), rough=.45, grime=.5, grimecol=(96, 80, 54), big=.06, bump=.03); surf('cloth_', col=(50, 46, 42), rough=.85, photo='rough_linen', tile=.5, gain=1.2, chroma=0, bump=.3)
reset(); A = Atlas('M6_Switch', 1024); s = Shape(); Z = .62 # front face of the slate
for sx in (-1, 1): s.box((sx * 2.86, 4.2, .42), (.16, 8.4, .40), 'frameiron', .02, skip='y', grain='y', share='up'); s.box((sx * 2.86, .08, .42), (.5, .16, .7), 'frameiron', .03, skip='y', share='ft'); [s.box((sx * 2.86, y, .1), (.16, .22, .24), 'frameiron', skip='z', share='wl') for y in (2.6, 7.9)]
for y in (3.0, 8.12): s.box((0, y, .42), (5.6, .16, .40), 'frameiron', .02, skip='xX', share='rl')
s.box((0, 5.56, .50), (5.56, 4.96, .24), 'slate', .04, skip=''); [rivet(s, (sx * 2.5, y, Z), .09, 'z', 'brass', n=8) for sx in (-1, 1) for y in (3.3, 5.6, 7.85)]
for x in (-1.25, 1.25): # jaws: below the turning point, above the contact
    for dx in (-.34, .34):
        s.box((x + dx, 4.35, Z + .04), (.34, .62, .08), 'copper', .02, skip='z', share='foot_'); s.box((x + dx, 5.62, Z + .04), (.34, .54, .08), 'copper', .02, skip='z', share='foot2')
        for e in (-.085, .085): s.box((x + dx + e, 4.35, Z + .24), (.05, .34, .36), 'copper', skip='z', share='jaw'); s.box((x + dx + e, 5.62, Z + .22), (.05, .40, .32), 'copper', rot=RY(3 if e > 0 else -3), skip='z', share='jaw2')
        s.cyl((x + dx, 5.94, Z + .10), .10, .12, 'brass', 'z', 6, share='nut'); s.cyl((x + dx, 4.0, Z + .10), .10, .12, 'brass', 'z', 6, share='nut'); s.box((x + dx, 6.12, Z + .03), (.16, .40, .05), 'copper', skip='zyY', share='bus1')
        s.tube([(x + dx, 3.95, Z + .08), (x + dx, 3.62, Z + .16), (x + dx * 1.1, 3.2, Z + .10), (x + dx * 1.15, 2.5, .50), (x + dx * 1.15, .1, .42)], .085, 'cloth_', 6, share='cab')
s.box((0, 6.34, Z + .04), (4.4, .16, .07), 'copper', .015, skip='z'); s.box((0, 2.0, .44), (3.6, .10, .30), 'frameiron', skip='z', grain='x')
for i in range(6): # fuses between the switches and the clocks
    x = -1.95 + .78 * i; s.box((x, 6.36, Z + .14), (.52, .36, .20), 'porcelain', .05, seg=2, skip='z', share='fus%d' % (i % 2)); s.cyl((x, 6.36, Z + .30), .13, .14, 'porcelain', 'z', 10, share='fcap'); s.cyl((x, 6.36, Z + .38), .06, .03, 'brass', 'z', 6, share='fbut')
for x in (-1.55, 1.55): s.lathe((x, 7.30, Z), [(.60, 0), (.60, .24), (.55, .30), (.50, .30), (.48, .20)], 'brass', 20, 'z', share='clock_'); s.cyl((x, 7.30, Z + .13), .04, .16, 'brass', 'z', 6, share='pin')
s.box((0, 7.32, Z + .06), (1.1, .9, .12), 'frameiron', .03, skip='z') # pilot lamp between them
s.lathe((0, 7.42, Z + .12), [(.26, 0), (.26, .06), (.20, .10)], 'brass', 12, 'z')
for sx, top in ((-1.9, 9.0), (-.6, 9.0), (.6, 9.0), (1.9, 9.0)): s.cyl((sx, 8.6, .42), .13, .84, 'frameiron', 'y', 8, share='con'); s.cyl((sx, 8.28, .42), .19, .16, 'frameiron', 'y', 6, share='conn')
A.add('board', s, floating=True, group='b', cull=False)
s = Shape(); s.add([(.5 * math.cos(math.pi * i / 10), .5 * math.sin(math.pi * i / 10), 0) for i in range(20)], [tuple(range(20))], [[(.5 * math.cos(math.pi * i / 10), .5 * math.sin(math.pi * i / 10)) for i in range(20)]], 'dialw', px=2.2); A.add('dial', s, floating=True, cull=False)
im = Image.new('RGB', (256, 256), (255, 255, 255)); D = ImageDraw.Draw(im)
for i in range(31): a = math.radians(215 - i * 250 / 30); q = 96 if i % 5 else 86; D.line([128 + 108 * math.cos(a), 128 - 108 * math.sin(a), 128 + q * math.cos(a), 128 - q * math.sin(a)], fill=(24, 24, 26), width=4 if i % 5 == 0 else 2)
for i in range(4): a = math.radians(215 - i * 250 / 3); D.text((128 + 66 * math.cos(a), 128 - 66 * math.sin(a)), str(i * 100), fill=(24, 24, 26), font=san(24, True), anchor='mm')
D.text((128, 172), 'V', fill=(24, 24, 26), font=ser(34, True), anchor='mm')
im1 = im
def label(name, text, w=1.3):
    s = Shape(); s.box((0, 0, 0), (w, .30, .03), 'dialw', skip='xXyYz', px=2.2); A.add(name, s, floating=True, cull=False); q = Image.new('RGB', (int(w * 200), 60), (236, 234, 224)); d = ImageDraw.Draw(q); d.rectangle([3, 3, q.width - 4, 56], outline=(40, 62, 74), width=3); d.text((q.width / 2, 31), text, fill=(34, 52, 64), font=san(38, True), anchor='mm'); A.paint(name, q)
label('l1', 'HOUSE'); label('l2', 'GARDEN')
A.paint('dial', im1)
# ---- lever: pivot = the bolt it turns on. two blades, a bar of porcelain, a handle worn by one hand
s = Shape()
for dx in (-.34, .34): s.box((dx, .62, 0), (.085, 1.66, .20), 'copper', .02, grain='y', share='blade', twin='x'); s.cyl((dx, 0, 0), .11, .34, 'brass', 'x', 8, share='bolt')
s.box((0, 1.52, .02), (1.02, .26, .34), 'porcelain', .06, seg=2); s.lathe((0, 1.62, .02), [(.14, 0), (.15, .06), (.10, .12), (.085, .20), (.13, .34), (.165, .62), (.16, .86), (.12, 1.04), (.07, 1.10), (0, 1.11)], 'gripwood', 12, px=1.4); A.add('lever', s, floating=True, group='l', cull=False)
s = Shape(); s.box((0, .17, 0), (.022, .44, .012), 'forged'); s.cyl((0, 0, 0), .035, .03, 'forged', 'z', 6); A.add('needle', s, floating=True, cull=False); A.bake()
M = Model('Switchboard', 'foot, middle, at the wall (+z = room)', 'main switch of the house, 6 wide, 9 high. LeverL and LeverR stand UP = lights on; both turn down towards you (hinge x, 0 to 142). LampOn / LampOff: show one. Needles fall to the left when the current is gone (hinge z). Labels: HOUSE, GARDEN', kind='Metal', tags=['use'], group=G3)
M.part('Board', [put(A['board']), put(A['l1'], (-1.25, 3.36, Z + .29)), put(A['l2'], (1.25, 3.36, Z + .29))] + [put(A['dial'], (x, 7.30, Z + .10)) for x in (-1.55, 1.55)])
for n, x in (('LeverL', -1.25), ('LeverR', 1.25)): M.part(n, put(A['lever'], (x, 4.35, Z + .26))); M.hinge(n, (x, 4.35, Z + .26), (1, 0, 0), (0, 142), 'turn', seconds=.35)
for n, x in (('NeedleL', -1.55), ('NeedleR', 1.55)): M.part(n, put(A['needle'], (x, 7.30, Z + .20, 0, RZ(-38)))); M.hinge(n, (x, 7.30, Z + .20), (0, 0, 1), (0, 160), 'turn', seconds=.9)
def dome(z): s = Shape(); s.lathe((0, 7.42, Z + .16 + z), [(.19, 0), (.17, .10), (.10, .18), (0, .20)], 'opal', 12, 'z'); return plain(s)
M.part('LampOn', dome(0), color=(196, 232, 176), material='Neon'); M.part('LampOff', dome(0), color=(74, 88, 72), material='Glass'); M.e['either'] = ['LampOn', 'LampOff']; M.light((0, 7.42, Z + .6), 'pilot', (196, 232, 176), 7, .5); M.solid((0, 4.3, .45), (6.0, 8.6, .9)); M.write()
