import math, random
from gen import wob, path, curve
def P(pts,s,w=4,closed=False,amp=0.9):
    p=wob(pts,amp,s,closed,step=2)
    return f'<path d="{path(p,closed)}" fill="none" stroke="#fff" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def circle(cx,cy,r,n=48):
    return [(cx+r*math.cos(2*math.pi*k/n-math.pi/2),cy+r*math.sin(2*math.pi*k/n-math.pi/2)) for k in range(n)]
def sym(kind,s):
    o=P(circle(46,58,22),s,closed=True)
    if kind=='m':
        o+=P([(62,42),(84,20)],s+1)+P([(68,20),(84,20),(84,36)],s+2)
    else:
        o+=P([(46,80),(46,104)],s+1)+P([(34,93),(58,93)],s+2)
    return o
def bust(kind,s):
    o=P(circle(50,40,17),s,closed=True)
    o+=P(curve((18,104),(20,66),(50,64))+curve((50,64),(80,66),(82,104)),s+1)
    if kind=='m':
        o+=P(curve((34,34),(40,18),(52,22))+curve((52,22),(62,18),(67,32)),s+2,w=3.4)
    else:
        o+=P(curve((33,40),(30,14),(50,20))+curve((50,20),(70,14),(67,40)),s+2,w=3.4)
        o+=P(curve((33,40),(30,58),(36,66)),s+3,w=3.4)+P(curve((67,40),(70,58),(64,66)),s+4,w=3.4)
    return o
def person(kind,s):
    o=P(circle(50,18,10),s,closed=True)
    if kind=='m':
        o+=P([(38,34),(62,34),(62,66),(56,66),(56,100),(44,100),(44,66),(38,66)],s+1,closed=True)
    else:
        o+=P([(42,34),(58,34),(68,72),(56,72),(56,100),(44,100),(44,72),(32,72)],s+1,closed=True)
    return o
for name,fn in (('sym',sym),('bust',bust),('person',person)):
    for k in 'mf':
        svg=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 110" width="512" height="563">{fn(k,7 if k=="m" else 11)}</svg>'
        open(f's_{name}_{k}.svg','w').write(svg)
print('ok')
