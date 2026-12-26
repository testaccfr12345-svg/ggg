import math
from gen import wob, path, curve
def P(pts,s,w=4,closed=False,amp=0.9):
    p=wob(pts,amp,s,closed,step=2)
    return f'<path d="{path(p,closed)}" fill="none" stroke="#fff" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def F(pts,s,w=4,amp=0.9):
    p=wob(pts,amp,s,True,step=2)
    return f'<path d="{path(p,True)}" fill="#000" stroke="#fff" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def circle(cx,cy,r,n=48,a0=-90,a1=270):
    return [(cx+r*math.cos(math.radians(a0+(a1-a0)*k/n)),cy+r*math.sin(math.radians(a0+(a1-a0)*k/n))) for k in range(n+1)]
def spiky(cx,cy,r,n,amp,a0,a1):
    pts=[]
    for k in range(n+1):
        a=math.radians(a0+(a1-a0)*k/n); rr=r+(amp if k%2 else 0)
        pts.append((cx+rr*math.cos(a),cy+rr*math.sin(a)))
    return pts
def zig(x0,x1,y,h,n):
    return [(x0+(x1-x0)*k/n, y+(h if k%2 else 0)) for k in range(n+1)]
def bone(cx,cy,ang,s):
    a=math.radians(ang); dx,dy=math.cos(a)*9,math.sin(a)*9
    o=P([(cx-dx,cy-dy),(cx+dx,cy+dy)],s,w=3.4)
    for sg in (-1,1):
        bx,by=cx+sg*dx*1.15,cy+sg*dy*1.15
        o+=P(circle(bx-dy*0.25,by+dx*0.25,2.6,12),s+3,w=2.6,closed=True)+P(circle(bx+dy*0.25,by-dx*0.25,2.6,12),s+4,w=2.6,closed=True)
    return o
def head(kind,s):
    o=''
    if kind=='m':
        o+=F(spiky(50,46,24,22,6,180,360)+[(74,52),(26,52)],s+1)
        o+=F(circle(50,52,18),s)
        o+=F(curve((32,56),(30,90),(50,94))+curve((50,94),(70,90),(68,56))+[(62,66),(50,70),(38,66)],s+2)
        o+=P(curve((44,76),(50,72),(56,76)),s+3,w=2.4)
        for i,x in enumerate((40,46,54,60)): o+=P([(x,78),(x+1,86)],s+10+i,w=2,amp=0.4)
    else:
        o+=F(spiky(50,48,26,24,6,150,390)+curve((76,60),(82,88),(70,98))+[(60,80),(40,80)]+curve((30,98),(18,88),(24,60)),s+1)
        o+=F(circle(50,54,17),s)
        o+=P(curve((44,64),(50,68),(56,64)),s+3,w=2.4)
        o+=bone(68,32,-35,s+5)
    o+=f'<ellipse cx="44" cy="52" rx="2.4" ry="3" fill="#fff"/><ellipse cx="56" cy="52" rx="2.4" ry="3" fill="#fff"/>'
    o+=P([(39,45),(47,44)],s+20,w=2.6)+P([(53,44),(61,45)],s+21,w=2.6)
    return o
def bust(kind,s):
    o=F(curve((14,108),(16,80),(34,76))+[(66,76)]+curve((66,76),(84,80),(86,108)),s)
    o+=P(zig(24,78,82,7,12),s+6,w=3)
    o+=P([(30,76),(70,100)],s+7,w=3)
    if kind=='m':
        o+=F(spiky(50,34,20,20,5,180,360)+[(70,40),(30,40)],s+1)
        o+=F(circle(50,40,15),s+8)
        o+=F(curve((35,42),(33,70),(50,73))+curve((50,73),(67,70),(65,42))+[(60,50),(50,54),(40,50)],s+2)
        o+=P(curve((45,58),(50,55),(55,58)),s+3,w=2.2)
    else:
        o+=F(spiky(50,36,22,22,5,150,390)+curve((72,46),(76,72),(66,78))+[(58,64),(42,64)]+curve((34,78),(24,72),(28,46)),s+1)
        o+=F(circle(50,42,14),s+8)
        o+=P(curve((45,50),(50,53),(55,50)),s+3,w=2.2)
        o+=bone(66,24,-35,s+5)
    o+=f'<ellipse cx="45" cy="40" rx="2" ry="2.6" fill="#fff"/><ellipse cx="55" cy="40" rx="2" ry="2.6" fill="#fff"/>'
    return o
def figure(kind,s):
    o=''
    o+=F([(38,40),(62,40),(66,76),(34,76)],s+1)
    o+=P(zig(34,66,76,6,8),s+2,w=3)+P([(40,40),(62,62)],s+3,w=3)
    o+=P([(44,80),(42,104)],s+4)+P([(56,80),(58,104)],s+5)
    o+=P([(38,44),(26,66)],s+6)+P([(62,44),(74,66)],s+7)
    if kind=='m':
        o+=P([(74,66),(84,40)],s+8,w=4.5)+F(circle(85,37,5,16),s+9,w=3.4)
        o+=F(spiky(50,22,12,14,4,180,360)+[(62,26),(38,26)],s+10)
        o+=F(circle(50,26,10),s+11)
        o+=F(curve((40,28),(40,44),(50,46))+curve((50,46),(60,44),(60,28)),s+12)
    else:
        o+=F(spiky(50,24,13,16,4,150,390)+curve((63,30),(66,46),(58,50))+[(42,50)]+curve((42,50),(34,46),(37,30)),s+10)
        o+=F(circle(50,27,10),s+11)
        o+=bone(62,12,-35,s+13)
    return o
for name,fn in (('head',head),('bust',bust),('figure',figure)):
    for k in 'mf':
        open(f'c_{name}_{k}.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 110" width="512" height="563">{fn(k,7 if k=="m" else 11)}</svg>')
print('ok')
