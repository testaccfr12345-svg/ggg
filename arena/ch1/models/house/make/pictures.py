"""Hs_Pictures: landscapes painted by painter.py, in frames. The salt works are the only big picture: it hangs behind Vargo."""
from kit import *; from parts import *; import surfs, painter
surf('canvas', col=(255, 255, 255), rough=.52, grime=.35, grimecol=(60, 48, 30), ao=.55, aod=.35, big=.05, bump=.1); surf('gilt', col=(150, 112, 52), rough=.38, wear=.75, wearcol=(108, 48, 34), grime=.95, grimecol=(40, 28, 16), big=.2, speck=.12, bump=.25); surf('darkframe', like='mesquite', col=(48, 32, 24), wear=.4, dust=.3); surf('cheap', like='oak', col=(134, 98, 62), wear=.4, dust=.3); surf('backing', col=(110, 88, 62), rough=.9)
reset(); A = Atlas('Hs_Pictures', 1024)
GILT = [(0, 0), (0, .07), (.06, .10), (.10, .07), (.20, .10), (.34, .22), (.42, .24), (.50, .18), (.56, 0)]; DARK = [(0, 0), (0, .06), (.05, .10), (.26, .14), (.32, .10), (.32, 0)]; CHEAP = [(0, 0), (0, .07), (.16, .09), (.18, .06), (.18, 0)]
def picture(name, pic, w, h, prof, mat, note, px=1.0, rich=True):
    s = Shape(); s.add([(-w / 2, -h / 2, .05), (w / 2, -h / 2, .05), (w / 2, h / 2, .05), (-w / 2, h / 2, .05)], [(0, 1, 2, 3)], [[(0, 0), (w, 0), (w, h), (0, h)]], 'canvas', px=px); g = name; A.add(name + '_c', s, floating=True, group=g); A.paint(name + '_c', pic, .10)
    s = Shape(); s.sweep([(-w / 2, -h / 2, 0), (-w / 2, h / 2, 0), (w / 2, h / 2, 0), (w / 2, -h / 2, 0)], prof, mat, closed=True)
    if mat == 'gilt': # beads in the hollow and leaves on the corners
        for sx in (-1, 1):
            for sy in (-1, 1): s.lathe((sx * (w / 2 + .30), sy * (h / 2 + .30), .10), [(.26, 0), (.24, .09), (.12, .15), (.10, .12), (0, .17)], mat, 8, 'z', share='boss')
    A.add(name + '_f', s, floating=True, group=g); LIST.append((name, note, w, h, prof))
LIST = []
picture('PictureSalt', painter.salt_pans(), 6.0, 4.0, GILT, 'gilt', 'the salt works in the morning. Big: behind Vargo\'s desk', .95); picture('PictureRanch', painter.ranch_road(), 3.6, 2.4, GILT, 'gilt', 'road to the ranch', 1.25); picture('PictureHorse', painter.two_horses(), 3.6, 2.4, DARK, 'darkframe', 'horse at the water', 1.25)
picture('PictureHarbour', painter.harbour(), 3.0, 2.0, DARK, 'darkframe', 'the harbour before rain', 1.4); picture('PictureStorm', painter.storm_hill(), 2.4, 3.6, GILT, 'gilt', 'the house on the hill', 1.25); picture('PictureFields', painter.fields(), 2.4, 1.6, CHEAP, 'cheap', 'fields, a print in a cheap frame for ordinary rooms', 1.5)
A.bake()
for name, note, w, h, prof in LIST: M = Model(name, 'middle of the picture, at the wall (+z = room)', note + '. Hang the middle 5 to 6 high', kind='Wood', group='6 cloth'); M.part('Picture', [put(A[name + '_c']), put(A[name + '_f'])]); M.write()
