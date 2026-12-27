import random,math
random.seed(11);r=random.uniform
P=[(-.2,-.1),(-.22,.04),(-.15,.13),(0,.14),(.15,.17),(.29,.25),(.39,.14),(.43,-.02),(.39,-.16),(.27,-.27),(.14,-.17),(0,-.14),(-.12,-.15)][::-1]
f=lambda L:'['+','.join('('+','.join('%.4f'%v for v in p)+')' for p in L)+']'
rings=[]
for i in range(22):
    z=[.25,.265][i] if i<2 else (1.52 if i==21 else .265+(i-1)*1.24/19);R=.05+.006*math.sin(i*1.3)+(.008 if i<2 else 0);R*=.78 if i in(0,21) else 1;cx=.035*math.sin(z*2.6+.4)-.01*z;cx*=min(1,abs(1.3-z)*1.6)
    rings.append('(%.4f,%s)'%(z,f([(cx+(R+r(-.0035,.0035))*math.cos(a*math.pi/8),(R*.9+r(-.0035,.0035))*math.sin(a*math.pi/8)) for a in range(16)])))
S=['handle = loft([%s]) | mat("wood", color=(0.45,0.3,0.18), roughness=0.85)'%','.join(rings),
'_e = extrude2d(%s, -0.2, 0.2, plane="xz") | move(0,0,1.22)'%f(P),
'_l1 = sphere(0.7, segs=64, rings=40) | scale(1.25,1,1) | move(0.1,0.625,1.22)','_l2 = sphere(0.7, segs=64, rings=40) | scale(1.25,1,1) | move(0.1,-0.625,1.22)',
'_h0 = _e | intersect(_l1) | intersect(_l2)']
n=0
def cut(rad,L):
    global n
    S.append('_h%d = _h%d | cut(sphere(%.3f, segs=18, rings=12), at=%s)'%(n+1,n,rad,f(L)));n+=1
def ring(k,step):
    o=[]
    for i in range(len(P)):
        a,b=P[i],P[(i+1)%len(P)];m=max(1,round(math.dist(a,b)/step))
        for j in range(m):
            t=(j+r(.1,.6))/m;o.append(((a[0]+(b[0]-a[0])*t)*k,(a[1]+(b[1]-a[1])*t)*k))
    return o
for s in(1,-1):
    cut(.17,[(x+r(-.02,.02),s*(.2+r(-.006,.008)),1.22+z+r(-.02,.02)) for x,z in ring(.72,.13) if x>.08 or x<-.1])
    cut(.095,[(x,s*(.108+r(-.003,.008)),1.22+z) for x,z in ring(.98,.062)])
S.append('head = _h%d | mat("stone", color=(0.4,0.4,0.4), roughness=0.9)'%n)
def loop(i,a,b,z,k,dx=0,rad=.0125):
    L=[(dx+a*math.cos(t*math.pi/16),b*math.sin(t*math.pi/16),z+k*math.cos(t*math.pi/16)) for t in range(32)]
    S.append('rope%d = sweep(circle2d(%.4f, segs=8), %s, closed=true) | mat("rope", color=(0.6,0.48,0.3), roughness=1.0)'%(i,rad,f(L)))
i=0
for s in(1,-1):
    for d in(-.026,0,.026): i+=1;loop(i,.068,.097+(.012 if s<0 else 0),1.22+r(-.004,.004),s*.185,d)
for z in(1.045,1.02,.996,.972,.948,1.392,1.416,1.44): i+=1;loop(i,.064,.06,z,r(-.006,.006),0)
open('ark2.sculta','w').write('\n'.join(S))
