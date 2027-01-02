"""demo_church.py : proof that the film kit makes other scenes too. 9 s, 3 shots, two people of one recording, a stand-in church. NOT the real scene of Mission 4"""
import sys; from newfilm import *; from film2 import *; from film2 import V,E,L3
import newfilm, film2 as F

person('elena',(206,152,118),(74,60,52),(40,42,50),(34,28,26),1.5,lambda: heads.hair((40,28,24),.78,.40,-.25,-.55,.655,31,.04,.10))
CAM={'C01':(3.5,[(0,(0,5.2,17),(0,4.0,0),30),(3.5,(0,5.0,14.5),(0,4.0,0),30)],.1),'C02':(3.0,[(0,(-4.6,5.0,1.9),(1.6,4.45,-.1),24),(3.0,(-4.5,5.0,1.8),(1.6,4.45,-.1),23)],.12),'C03':(2.5,[(0,(4.4,4.9,1.6),(-1.6,4.4,0),24),(2.5,(4.3,4.9,1.6),(-1.6,4.4,0),24)],.12)}
SUB=[('C01',1.2,3.2,'ELENA','You came.'),('C02',.4,2.8,'ELENA','He burned my husband out, too.')]
def church(): # stand-in: floor, benches, a window that gives the light
    g=Geo(); g.box((0,-.5,0),(30,1,40),(70,66,62),tile=1.4)
    for z in range(-12,14,4):
        for x in(-8,8): g.box((x,1.2,z),(9,.3,1.4),(74,52,36)); g.box((x,2.2,z+.7),(9,1.7,.25),(74,52,36))
    g.box((0,8,-16),(30,18,1),(96,90,84),tile=2); g.box((0,10,-15.4),(4,8,.1),(120,150,190),em=1.3,tile=9); return g
L=lambda: dict(lights=[spot((2,14,-14),(0,2,2),(3.2,3.9,5.6),60,70,.6,1),point((-5,6,7),(1.3,.85,.5),26,0)],amb=(.030,.034,.046),fog=((.03,.035,.05),.006),sky=(.01,.012,.02))
def scene(n):
    def f(t):
        T=F.START[n]+t; g=church(); a,b=pair('18_08~calm','19_08~calm',1.0+T*.8,(0,0),90); look(a,at=b['head'][:3,3]); look(b,at=a['head'][:3,3]); q=F.subs(T); talk=q and int(T*8)%3 or 0
        F.draw(g,a,'you',extra='nohood'); F.draw(g,b,'elena',face=('open','open_say1','open_say2')[talk]); k=L(); return g,k,F.camat(n,t)
    return f
use(CAM,{n:scene(n) for n in CAM},SUB)
if __name__=='__main__': newfilm.run(sys.argv)
