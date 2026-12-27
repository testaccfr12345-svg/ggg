import random,math
random.seed(5);r=random.uniform;K=.001564
X=lambda p:(p-828)*K
Z=lambda p:(955-p)*K
f=lambda L:'['+','.join('('+','.join('%.4f'%v for v in p)+')' for p in L)+']'
H=[(955,846,25),(940,846,48),(910,848,56),(860,843,48),(800,838,41),(650,833,43),(500,828,42),(400,828,44),(130,828,37),(75,832,33),(60,833,22)]
A=[r(-.055,.055) for _ in range(28)];rings=[]
for i in range(len(H)-1):
    a,b=H[i],H[i+1];n=max(1,int(abs(a[0]-b[0])/18))
    for j in range(n+(i==len(H)-2)):
        t=j/n;y,x,R=[a[k]+(b[k]-a[k])*t for k in range(3)]
        rings.append('(%.4f,%s)'%(Z(y),f([(X(x)+R*K*(1+A[q]+r(-.025,.025))*math.cos(q*math.pi/14),R*K*(1+A[q]+r(-.025,.025))*math.sin(q*math.pi/14)) for q in range(28)])))
S=['handle = loft([%s]) | mat("wood")'%','.join(rings)]
B=[(880,112),(780,97),(735,85),(704,60),(680,25),(640,35),(605,70),(588,98),(575,120),(562,180),(568,240),(584,270),(595,290),(630,325),(663,348),(685,315),(725,295),(770,280),(880,250)]
B=[(X(a),Z(b)) for a,b in B]
S+=['_e = extrude2d(%s, -0.2, 0.2, plane="xz")'%f(B),'_a = sphere(1.5, segs=96, rings=64) | move(0,1.442,1.2)','_b = sphere(1.5, segs=96, rings=64) | move(0,-1.442,1.2)','_h0 = _e | intersect(_a) | intersect(_b)']
n=0
def cut(R,L):
    global n
    S.append('_h%d = _h%d | cut(sphere(%.3f, segs=28, rings=18), at=%s)'%(n+1,n,R,f(L)));n+=1
hy=lambda x:.058-x*x/3
for s in(1,-1):
    cut(.3,[(x,s*(hy(x)+.3-r(.004,.011)),z) for x,z in [(r(-.38,-.1),r(1.02,1.38)) for _ in range(12)]])
    cut(.05,[(x+r(-.01,.01),s*(.053+r(0,.006)),z+r(-.02,.02)) for x,z in B[4:15] for _ in(0,1)])
S.append('head = _h%d | mat("stone")'%n)
S.append('_q = icosphere(1, 3) | scale(.082,.068,.118) | move(%.4f,0,%.4f)'%(X(908),Z(178)))
S.append('poll = _q | cut(sphere(.2,segs=24,rings=16), at=%s) | mat("stone")'%f([(X(908)+.262*math.cos(a)*1.02,s*.12,Z(178)+.29*math.sin(a)) for a in(-1.2,-.5,.3,1.1) for s in(1,-1)]))
i=0
def band(y,x,R,tx,ty,w):
    global i;i+=1
    S.append('band%d = torus(%.4f,.011,segs=40,rings=10) | scale(1,1,%.2f) | rot(%.1f,%.1f,0) | move(%.4f,0,%.4f) | mat("hide")'%(i,R*K+.003,w,tx,ty,X(x),Z(y)))
for y in range(284,400,17): band(y,828,46+r(-1,2.5),r(-7,7),r(-9,9),r(1.1,1.7))
for y in range(534,775,18): band(y,833,44+r(-1,3),r(-7,7),r(-10,10),r(1.1,1.8))
band(106,829,40,3,-4,1.5)
for s,o in((1,0),(-1,.006)): S.append('strap%d = torus(.079,.009,segs=48,rings=10) | scale(1.75,%.2f,2) | rot(0,%.1f,0) | move(%.4f,0,%.4f) | mat("hide")'%(s+1,1.04+o*12,s*55,X(829),Z(187)))
open('ark3.sculta','w').write('\n'.join(S))
