"""modded M4A1. photo mm: y forward from the receiver front, z up (bore at z 1). Blender: Y back, X left, Z up, bore = 0"""
from kit import *
import time; T0=time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
AL=mat('Alu',(.060,.060,.061),.58,.35); HG=mat('Guard',(.066,.067,.069),.56,.35); ST=mat('Steel',(.064,.064,.066),.50,.55); CA=mat('Carrier',(.165,.165,.172),.40,.85); PO=mat('Poly',(.048,.048,.049),.62); RB=mat('Rubber',(.032,.032,.033),.80); BR=mat('Brass',(.60,.40,.15),.27,1); GR=mat('Grip',(.050,.050,.051),.64); MA=mat('MagAlu',(.100,.104,.106),.55,.40); CU=mat('Copper',(.50,.22,.10),.30,1); GL=mat('Glass',(.05,.03,.02),.05,.2); RE=mat('Red',(1,.03,.02),.5); HO=mat('Hole',(.004,.004,.004),.9); SC=mat('Screw',(.105,.105,.110),.42,.75); SI=mat('Sight',(.044,.044,.046),.55,.3)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
P=lambda l:[(Y(p[0]),Z(p[1]),*p[2:]) for p in l]
def plate(n,l,x0,x1,b=.8,seg=2,m=None,f=4): o=prism(n,fillet(P(l),f).tolist(),x0,x1,'X'); (bev(o,b,seg,40) if b else 0); return paint(o,m) if m else o
def bx(n,x0,x1,y0,y1,z0,z1,b=.8,m=None,seg=2): o=box(n,x0,x1,min(Y(y0),Y(y1)),max(Y(y0),Y(y1)),Z(z0),Z(z1)); (bev(o,b,seg,40) if b else 0); return paint(o,m) if m else o
def rod(n,prof,m,seg=20,x=0,z=1,**k): return paint(lathe(n,[(Y(a),r) for a,r in prof],seg=seg,at=(x,0,Z(z)),**k),m)
def pinx(n,y,z,r,x0,x1,m,seg=14,ch=.5):
    s=1 if x1>x0 else -1; return paint(lathe(n,[(x0,r),(x1-s*ch,r),(x1,r-ch)],axis='X',seg=seg,at=(0,Y(y),Z(z))),m)
def shrink(o,k): 
    if tris(o)>k: mod(o,'DECIMATE',ratio=k/tris(o),use_symmetry=True,symmetry_axis='X')
    return o
R_={}
# ================= lower receiver
out=fillet(P([(-188,-17.2),(-188,-33.5,3),(-180,-34.3,10),(-168,-39.5,12),(-163,-50,5),(-131.5,-50.5),(-131,-78.3,2),(-123,-78.5,2),(-117,-77.6,4),(-82,-77.6,4),(-77,-79,2.5),(-73,-78.3,2),(-11,-64.8,3),(-10.6,-61.5,1),(-12,-60,1),(-12,-34,8),(-6,-27.5,8),(0.3,-23,6),(0,-17.2)]),5)
hol=spline(P([(-114,-49),(-101,-48.4),(-90,-48.6),(-82,-53),(-77.6,-62),(-79,-71),(-85,-74.4),(-102,-74.9),(-115,-74.7),(-121,-70),(-124,-62),(-121,-53.5)]),4)
def H(yb,z_):
    y=-yb; z=z_+1; return 11.2-3.6*sm(-47,-52,z)*(1-sm(-80,-76,y))*sm(-131,-128,y)
lo=slab('Lower',Polygon(out,[hol]),H,lambda y,z:1.8,rings=(.6,1.8),step=3.4,area=14)
mw=slab('Well',Polygon(fillet(P([(-90,-17.6,1),(-90,-27,8),(-75,-36,10),(-73.6,-77.6,1),(-11.2,-64,1),(-11.6,-34,8),(-5.6,-27.5,8),(0.6,-23,6),(0.2,-17.6,1)]),5)),lambda y,z:15.4,lambda y,z:3.2,rings=(.7,1.9,3.2),step=4,area=30)
lip=plate('Lip',[(-75,-79.6,1.8),(-75,-74.6,1.8),(-9.8,-60.4,1.8),(-9.8,-65.6,1.8)],-17.2,17.2,1.5,2)
for s_ in(1,-1): cut(mw,prism('pn',fillet(P([(-66,-33,4),(-66,-70.5,4),(-18,-60,4),(-18,-33,4)]),4).tolist(),s_*14.5,s_*30,'X'))
well=lambda:prism('w',fillet([(-11.7,Y(-73),2),(11.7,Y(-73),2),(11.7,Y(-14),2),(-11.7,Y(-14),2)],3).tolist(),-100,Z(-21),'Z')
for o in(lo,mw,lip): cut(o,well()); mod(o,'WELD',merge_threshold=.02); paint(o,AL)
bev(mw,.6,1,50); shrink(lo,1200); shrink(mw,760)
HW=lambda y: 15.4 if y>-86 else 11.2
tow=rod('Tower',[(-189,15.4),(-188,16.6),(-179,16.6),(-177,15.0)],AL,28,z=-1.5)
# ================= upper receiver
h_=[(12.6,-17.1),(13.2,-9),(15.0,-4.5),(15.7,1),(15.1,6),(12.9,11),(9.3,15.2),(8.0,18.2),(8.0,22.6)]
sec=[(x,Z(z)) for x,z in h_]+[(-x,Z(z)) for x,z in h_[::-1]]
up=prism('Upper',sec,Y(0),Y(-178)); fr=box('frame',-17.2,-11,Y(-10),Y(-91.5),Z(-9.5),Z(16.5)); bev(fr,1.6,2,40)
tun=lathe('t',[(Y(-179),12.9),(Y(-8),12.9)],seg=30); ch=box('t2',-6.4,6.4,Y(-60),Y(-190),Z(15.0),Z(20.2))
port=prism('p',fillet(P([(-90,-.6,3),(-90,10.8,6),(-15.5,10.8,6),(-15.5,-.6,3)]),4).tolist(),-40,-5,'X'); port2=prism('p',fillet(P([(-90,-.6,3),(-90,10.8,6),(-15.5,10.8,6),(-15.5,-.6,3)]),4).tolist(),-40,-10,'X')
cut(up,tun,ch,port); cut(fr,port2); bev(up,.5,1,45); paint(up,AL); paint(fr,AL)
fl=rod('Flange',[(-11,15.2),(-10,16.3),(-1,16.3),(0,15.6)],AL,30)
W=[(-112,2.5),(-108,15.5),(-91,17.5),(-91,2.5)]; V=[(-13,Y(a),Z(b)) for a,b in W]+[(-14.5,Y(-112),Z(3.5)),(-14.5,Y(-108),Z(14)),(-21.5,Y(-92.5),Z(14.5)),(-21.5,Y(-92.5),Z(4))]
de=obj('Deflector',V,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]); fixn(de); bev(de,1.4,2,20); paint(de,AL)
fa=rod('AssistTube',[(-177,7.2),(-175,8.4),(-140,8.4),(-128,4.5)],AL,18,x=-13.5,z=-1)
def rail(n,y0,y1,m,zb=22.4,zt=28.6):
    t=[(Y(y1),Z(zb)),(Y(y1),Z(zt))]; y=y1-4.7
    while y-5.3>y0+3: t+=[(Y(y),Z(zt)),(Y(y)+.01,Z(zt-2.9)),(Y(y)+5.25,Z(zt-2.9)),(Y(y)+5.26,Z(zt))]; y-=10.0
    t+=[(Y(y0),Z(zt)),(Y(y0),Z(zb))]; o=prism(n,t,-10.6,10.6,'X')
    for v in o.data.vertices:
        if v.co.z>Z(zt)-.1: v.co.x*=.80
        elif v.co.z<Z(zb)+.1: v.co.x*=.77
    return paint(o,m)
ra=rail('RailU',-170,-1,AL)
pins=[]
for y,z,r in((-161,-23.5,5),(-6,-22.5,5.4)): pins.append(pinx('pn',y,z,r,HW(y)-1.5,HW(y)+1.1,SC,16))
for y,z in((-114,-39),(-95.5,-32)): pins.append(pinx('pn',y,z,2.1,9,11.2+(1.9 if y>-100 else 0)+.5,SC,10,.3))
# ================= quad rail handguard, delta ring, cap
CZ=1.5
oc=[(10.6,21.2),(21.2,10.6),(21.2,-10.6),(10.6,-21.2)]
hg=prism('Guard',[(x,Z(CZ+z)) for x,z in oc]+[(-x,Z(CZ+z)) for x,z in oc[::-1]],Y(175),Y(17)); cs=[lathe('i',[(Y(180),18.0),(Y(10),18.0)],seg=28,at=(0,0,Z(CZ)))]
def rad(n,y,ang,rr,seg=11): # round hole looking away from the middle
    o=lathe(n,[(6,rr),(40,rr)],axis='X',seg=seg); o.matrix_world=Matrix.Translation((0,Y(y),Z(CZ)))@Matrix.Rotation(-ang,4,'Y'); act(o); bpy.ops.object.transform_apply(); return fixn(o)
for y in(35,56.2,77.4,98.6,119.8,141,162.2):
    for a in(45,135): cs.append(rad('h',y,math.radians(a),7.7))
for y in(33.5,51.9,70.3,88.7,107.1,125.5,143.9,162.3):
    for a in(-45,-135): cs.append(rad('h',y,math.radians(a),5.9,9))
cut(hg,*cs); paint(hg,HG); rs=[]
for k in range(4):
    o=rail('RailQ',21,175,HG,22.2,29.9); M=Matrix.Translation((0,0,Z(CZ)))@Matrix.Rotation(k*math.pi/2,4,'Y')@Matrix.Translation((0,0,-Z(CZ))); o.matrix_world=M; act(o); bpy.ops.object.transform_apply(); rs.append(o)
rs+=[pinx('ih',y,CZ-1.5+0.2,2.5,20,25.75,HO,12,.01) for y in(57.5,97.5,137.5)]
dg=[(1.2,16),(2.4,23.2),(3.6,24.8)]
for q in range(4): dg+=[(6+q*2.7,24.5-q*.6),(6.7+q*2.7,23.6-q*.6),(7.6+q*2.7,24.2-q*.6)]
dr_=rod('Delta',dg+[(17.0,21.8),(18.0,19.8)],HG,24,z=.8); gp=rod('Cap',[(174,20.4),(179.5,20.4),(181.6,19.2),(182,12)],HG,26,z=1)
ob0=[hg,*rs,dr_,gp]
# ================= barrel and front sight tower
ba=rod('Barrel',[(0,9.2),(228,8.6),(263.5,8.6),(268,7.0),(288.6,7.0),(289.4,8.8),(326,8.8),(327,8.1),(346,8.1)],ST,26); gt=rod('GasTube',[(6,2.4),(200,2.4)],ST,8,z=15)
tw=prism('Tower',fillet(P([(182,10,1),(182,26,4),(207.5,60,5),(212.5,66,5),(218.5,68.3,6),(226.6,62.5,6),(226.7,8.5),(218,8.5),(217,12),(196,12),(192.5,8.5)]),3).tolist(),-5.4,5.4,'X')
wn=prism('tw',fillet(P([(188.6,24.5,3.5),(206,50.6,3.5),(213.6,50.6,1.5),(214,40.5,2.5),(219,38,1.5),(221,35,2.5),(221,25,4),(217,21.6,4),(192,21.6,3)]),2).tolist(),-20,20,'X'); sl0=bx('sl',-3.0,3.0,200,240,57.5,75,0); cut(tw,wn,sl0); bev(tw,.8,1,45); paint(tw,ST)
po_=lathe('Post',[(Z(50),1.5),(Z(57),1.5),(Z(57.2),1.0),(Z(63),1.0)],axis='Z',seg=10,at=(0,Y(217.5),0)); paint(po_,ST)
gh=rod('GasHouse',[(183,5.6),(221,5.6),(222,4.8)],ST,14,z=15.2); b1=rod('Strap1',[(182.4,11.0),(183,11.8),(192.4,11.8),(193,11.0)],ST,22); b2=rod('Strap2',[(217,11.0),(217.8,11.8),(227.2,11.8),(228,11.0)],ST,22); b3=rod('Band',[(203,11.4),(203.8,12.2),(209.6,12.2),(210.4,11.4)],ST,8,z=2); b4=bx('Band2',-5,5,203.6,209.8,10,17.5,.8,ST)
lg_=plate('Lug',[(217.5,-8,1),(236,-9,1.5),(236,-18.6,1.5),(226.4,-19,1),(226,-21.6,1.5),(218,-21.6,1.5)],-5.4,5.4,.8,1,ST); sw=plate('Swivel',[(183,-7),(183,-17,4),(186,-20,4),(191,-18.5,4),(193,-14,3),(193,-7)],-3.8,3.8,.8,1,ST); cut(sw,prism('sh',fillet(P([(185.4,-13.8,1.5),(185.4,-17.2,1.5),(188.8,-17.2,1.5),(188.8,-13.8,1.5)]),3).tolist(),-20,20,'X'))
sp=[pinx('tp',y,-7.8,2.0,9,9.8 if 0 else 11.9,SC,10,.3) for y in(188,223)]
ob1=[ba,gt,tw,po_,gh,b1,b2,b3,b4,lg_,sw]
# ================= birdcage muzzle
mz=rod('Muzzle',[(344.6,8.6),(345.4,9.2),(347.4,9.2),(347.6,9.9),(353.8,9.9),(355,8.3),(356,8.3),(357,9.9),(360,9.9),(361,8.3),(361.8,8.3),(363,9.9),(364.6,9.5),(386,9.8),(387,10.2),(390,10.2),(392,9.2),(392,5.6),(366,5.6)],ST,22,capb=False)
c1=[]
for a in(90,30,150,-30,210):
    o=prism('s',[(Y(367)-0,-1.9),(Y(385.5),-1.9),(Y(387),0),(Y(385.5),1.9),(Y(367),1.9),(Y(365.5),0)],3,20,'X'); o.matrix_world=Matrix.Translation((0,0,Z(1)))@Matrix.Rotation(-math.radians(a),4,'Y'); act(o); bpy.ops.object.transform_apply(); fixn(o); c1.append(o)
cut(mz,*c1); mi=rod('MuzzleIn',[(350,4.2),(368,4.2)],HO,14)
# ================= grip
gr=slab('Grip',Polygon(fillet(P([(-163.5,-47),(-164,-58,14),(-207.5,-126,7),(-201,-132.5,8),(-163,-141.3,4),(-156.6,-134.5,4),(-158.6,-128,5),(-150.5,-109,10),(-146,-102,4),(-137,-101.8,3),(-136,-98,3),(-139.6,-90,7),(-131.8,-79,4),(-131.3,-47)]),6)),lambda y,z:11.8+1.6*math.exp(-((z+90)/34)**2)+1.6*sm(-112,-136,z),lambda y,z:2.6+7.6*sm(-52,-68,z),rings=(.6,2,4.4,7.5,10),step=3.6,area=11); shrink(gr,1200); paint(gr,GR)
# ================= stock on its tube
tb=rod('BufferTube',[(-186,14.6),(-352,14.6),(-353,13.4)],AL,24,z=-1.5); cn=rod('CastleNut',[(-190.5,16.2),(-191,17),(-199,17),(-199.6,16.2)],ST,20,z=-1.5); ep=bx('EndPlate',-16.4,16.4,-187,-191,-33,16,1.0,ST)
s1=fillet(P([(-335,-37.2,3),(-335,-43.6,3),(-293,-43.6,3),(-293,-37.2,3)]),4); s2=fillet(P([(-342.6,-45.5,2.4),(-342.6,-79,2.4),(-336.8,-79,2.4),(-337.6,-45.5,2.4)]),4)
web=fillet(P([(-222,-28,2),(-359,-28,1),(-359,-94,4),(-349,-97,5),(-297,-57,8),(-276,-46.5,20),(-229,-46.5,3)]),5)
sk=slab('StockWeb',Polygon(web,[s1,s2]),lambda y,z:8.8,lambda y,z:2.4,rings=(.7,2.4),step=4.5,area=24); shrink(sk,640); paint(sk,PO)
rim=slab('StockRim',Polygon(fillet(P([(-343.5,-32,1),(-359,-32,1),(-359,-94,4),(-349,-97,5),(-346,-94.6,3),(-350,-88,3)]),4)),lambda y,z:14.2,lambda y,z:3.2,rings=(.8,2.2,3.2),step=5,area=20); shrink(rim,300); paint(rim,PO)
hs=[(20.6,-6),(20.6,-25),(18.4,-31),(13.5,-34.2)]; arc=[(20.6*math.cos(a)**.92,-6+20.6*math.sin(a)) for a in [math.pi/2*k/7 for k in range(1,7)]]; half_=hs[::-1]+arc
dk=[pinx('disc',-326,-57,6,8.0,10.6,PO,18,.9),pinx('disc',-326,-57,2.2,9,11.2,SC,10,.3),plate('rib1',[(-347,-34,1),(-344,-34,1),(-312.5,-65,1),(-315,-67,1)],-10.0,10.0,.7,1,PO),plate('edge',[(-352,-95.5,1.5),(-349,-97,2),(-297,-57.2,1.5),(-299,-55,1.5)],-10.6,10.6,1,1,PO)]
cb=prism('StockComb',[(x,Z(z)) for x,z in half_]+[(0,Z(14.6))]+[(-x,Z(z)) for x,z in half_[::-1]],Y(-203),Y(-359.5)); sc0=plate('x',[(-190,-2),(-203.5,-7),(-219,-36),(-219,-60),(-190,-60)],-30,30,0); tc=lathe('tc',[(Y(-190),15.2),(Y(-349),15.2)],seg=26,at=(0,0,Z(-1.5))); cut(cb,sc0,tc); bev(cb,1.5,2,42); paint(cb,PO)
pd=slab('StockPad',Polygon(fillet(P([(-358,14,4),(-364,13.5,7),(-370,2,16),(-367.5,-80,30),(-363,-98,8),(-352,-101,6),(-347.5,-98,3),(-358,-93,2)]),5)),lambda y,z:18.6-4.0*sm(-60,-95,z),lambda y,z:5.2,rings=(.7,2.4,5),step=5,area=18); shrink(pd,460); paint(pd,RB)
lv=plate('StockLever',[(-228,-36.5,6),(-272,-36.5,14),(-297,-56,5),(-294,-68,5),(-286,-68,8),(-263,-50,14),(-232,-50,5)],-7.4,7.4,1.5,2,PO)
# ================= magazine: curved polymer body, ribs, floor plate, two rounds on top
rear=[(-73,-13),(-73,-60),(-72.6,-79),(-70.6,-100),(-66.8,-120),(-59.6,-145),(-52,-168)]; front=[(4.5,-158),(-2.6,-138),(-8,-118),(-12,-96),(-14,-78),(-14.6,-60),(-14.6,-13)]
mp=Polygon([(Y(a),Z(b)) for a,b in rear+front])
def HM(yb,z_):
    z=z_+1; y=-yb; return 10.9-.0*z+.9*(1-sm(-84,-80,z))
mg=slab('MagBody',mp,lambda y,z:11.0,lambda y,z:2.6,rings=(.5,1.5,2.6),step=5.2,area=40); top=box('mt',-8.6,8.6,Y(-20),Y(-70.5),Z(-21),Z(0)); cut(mg,top); shrink(mg,1300); paint(mg,MA)
def itp(l,z): l=sorted(l,key=lambda p:p[1]); return float(np.interp(z,[p[1] for p in l],[p[0] for p in l]))
rb=[]
zz_=[-84-i*(78/11) for i in range(12)]
for u0,u1 in((.07,.16),(.20,.41),(.45,.68),(.76,.93)):
    a=[(itp(rear,z)*(1-u0)+itp(front,z+u0*11-0)*u0,z+u0*7) for z in zz_]; b=[(itp(rear,z)*(1-u1)+itp(front,z+u1*11)*u1,z+u1*7) for z in zz_]
    rb.append(paint(bev(prism('mrib',[(Y(p),Z(q)) for p,q in a+b[::-1]],-11.9,11.9,'X'),.7,1,50),MA))
fp=plate('floor',[(-53.5,-166.5,1),(5.6,-155.6,1),(7,-161.5,1.5),(-51.5,-172.6,1.5)],-12.8,12.8,.9,1,MA)
lips=[]
for s in(1,-1): lips.append(paint(prism('lip',[(s*8.4,Z(-14)),(s*10.6,Z(-14)),(s*9.4,Z(-8.6)),(s*5.2,Z(-6.6)),(s*5.0,Z(-7.8)),(s*8.2,Z(-9.8))],Y(-34),Y(-70.5)),MA))
fo=bx('follower',-8.4,8.4,-21,-70,-30,-19,.6,HO)
R=[]
for x,z in((2.9,-12.4),(-3.4,-18.8)):
    c=rod('case',[(-69.5,4.0),(-69.2,4.8),(-68,4.8),(-67.6,4.1),(-66.6,4.1),(-66,4.8),(-33,4.45),(-30.4,3.2),(-25.2,3.15)],BR,14,x=x,z=z); b=rod('tip',[(-26,2.85),(-20,2.8),(-15,1.9),(-12.6,.7)],CU,12,x=x,z=z); R+=[c,b]
# ================= moving parts
bc=rod('CarrierBody',[(-172,11.2),(-171,12.3),(-96,12.3),(-95,11.6),(-62,11.6),(-61,12.3),(-36,12.3),(-35,11.0),(-24,10.6),(-23.6,9.2),(-14,9.2),(-13,8.4)],CA,28)
sr=[bx('ser',-12.6,-10.4,-88+i*3.2,-86.6+i*3.2,-3,4,0,ST) for i in range(8)]; key=bx('key',-4,4,-120,-66,12.0,18.2,1.2,CA)
ex=bx('extractor',-10.4,-8.0,-33,-15,1,6,.5,ST)
T=plate('CHbar',[(-176,20),(-176,15.6),(-88,15.6),(-88,20)],-5.9,5.9,.5,1,AL)
hh=prism('CHhead',fillet([(-30,Y(-186),4),(30,Y(-186),4),(33,Y(-178),4),(21,Y(-173),5),(8,Y(-171.5)),(-8,Y(-171.5)),(-21,Y(-173),5),(-33,Y(-178),4)],4).tolist(),Z(13.6),Z(22.4),'Z'); bev(hh,1.3,2,40); paint(hh,AL)
gv=[paint(prism('gv',[(s*(17+i*3.4),Y(-187.0)),(s*(18.6+i*3.4),Y(-187.0)),(s*(18.6+i*3.4),Y(-172.6-i*1.1)),(s*(17+i*3.4),Y(-172.6-i*1.1))],Z(21.6),Z(23.1),'Z'),AL) for s in(1,-1) for i in range(4)]
# dust cover, modelled closed: hinge line x -17.4, z -8
dsec=[(-17.0,-8),(-18.2,-8),(-18.4,1),(-18.1,8),(-16.9,12.4),(-15.9,12.2),(-17.0,7.6),(-17.3,1)]
dc=prism('Cover',[(x,Z(z)) for x,z in dsec],Y(-14.5),Y(-91)); bev(dc,.4,1,50); dr=[rod('hinge',[(-94,1.5),(-11,1.5)],ST,10,x=-18.0,z=-8.6)]; dl=bx('dcl',-20.6,-18,-57,-50,2,9.5,.8,ST); dp=[plate('dcp',[(a,-4.5,2),(a,7,3),(a+27,7,3),(a+27,-4.5,2)],-19.1,-17.9,.4,1,AL,2) for a in(-88,-45.5)]; paint(dc,AL); dp+=[plate('dci',[(a,-4.6,3),(a,8.2,3),(a+w_,8.2,3),(a+w_,-4.6,3)],-17.2,-16.1,.5,1,AL,2) for a,w_ in((-88.5,29),(-45,28))]+[bx('dck',-17.4,-15.0,-56.6,-51.2,-5,9.5,.8,CA),pinx('dcn',-54,8,2.2,-17,-14.4,CA,12,.6)]
tg=plate('Trigger',[(-116,-46),(-105.6,-46),(-107,-52),(-110.2,-58),(-110,-65,20),(-105.8,-73.6),(-107.6,-75),(-112.4,-68,20),(-114.8,-58,20)],-3.4,3.4,.9,2,ST)
sl=[pinx('sel',-141,-34,5.2,11,13.6,SC,18),plate('sell',[(-137,-31.2,2.6),(-137,-37,2.6),(-163,-36.4,2.6),(-163,-31.8,2.6)],12.4,16.2,.9,2,SC),pinx('sel',-141,-34,4.6,-11,-12.2,SC,16)]
bk=[plate('catch',[(-89,-19,2),(-89,-30,2),(-85,-34,1),(-85,-45,2),(-78.5,-45,2),(-78.5,-34,1),(-74.5,-30,2),(-74.5,-19,2)],13.0,15.0,.6,1,SC),plate('catch2',[(-88,-20,2),(-88,-30,2),(-75.5,-30,2),(-75.5,-20,2)],14.6,17.2,.9,2,SC)]
bg=[plate('gr',[(-87,-22-i*2.4),(-87,-23.2-i*2.4),(-76.5,-23.2-i*2.4),(-76.5,-22-i*2.4)],17,17.8,0,1,SC) for i in range(3)]
mb=[plate('btn',[(-86,-31.5,3.9),(-86,-43,3.9),(-78,-43,3.9),(-78,-31.5,3.9)],-13,-17.4,.8,2,SC)]+[plate('btr',[(-85,-34-i*2.6),(-85,-35.2-i*2.6),(-79,-35.2-i*2.6),(-79,-34-i*2.6)],-17.2,-18.0,0,1,SC) for i in range(3)]
fe=plate('Fence',[(-90.5,-28,1),(-90.5,-48,2.5),(-73.5,-48,2.5),(-73.5,-28,1)],-11,-15.4,.9,2,AL); fh=plate('fh',[(-87.6,-20,1),(-87.6,-44.6,4),(-76.6,-44.6,4),(-76.6,-20,1)],-13.2,-30,0); cut(fe,fh)
ab=rod('AssistBtn',[(-176,4.6),(-184,4.6),(-184.6,6.6),(-189.6,6.6),(-190.4,5.6)],SC,18,x=-13.5,z=-1)
# ================= red dot sight on its mount
tz=68
tu=rod('DotTube',[(-111.5,14.2),(-115,14.2),(-115,15.0),(-113.5,15.5),(-104.6,15.5),(-104,18.0),(-102.5,19),(-98.6,19),(-98,18),(-31,18),(-30.4,17.2),(-29,17.2),(-28.4,18.2),(-14.6,18.2),(-14,17.8),(1.5,17.9),(4,16.8),(5.6,16.6),(5.6,15.4),(0,15.0)],SI,28,z=tz,capa=False,capb=False)
ti=rod('DotIn',[(-112,14.2),(0.5,15.0)],HO,28,z=tz,capa=False,capb=False)
for p in ti.data.polygons: p.flip()
f_=lambda y0,y1,d:(lambda a,w,r_: r_-(d if y0<-a<y1 and int(round(w/(2*math.pi)*28))%2 else 0))
bt_=lathe('Battery',[(Y(a),r_) for a,r_ in[(-119,7.6),(-118.2,9.2),(-111.4,9.4),(-111,8.0),(-102,8.0),(-100.6,9.9),(-32,9.9),(-31.4,9.2),(-31,10.1),(-18,10.1),(-16.4,8.2),(-14,7.4),(-13.6,4.4),(-11.4,4.2)]],seg=28,at=(-6.5,0,Z(87.6)),rad=f_(-118.5,-111,.6)); paint(bt_,SI)
sd=plate('Saddle',[(-98,68),(-98,82,3),(-31,82,3),(-31,68)],-15.5,1.5,1.6,2,SI)
cp=pinx('CapSide',-84.5,66.5,10.2,-15,-24.4,SI,26,1.2); cs1=[plate('cross',[(-93.5,66.0),(-93.5,67.0),(-75.5,67.0),(-75.5,66.0)],-24.0,-24.9,0,1,HO),plate('cross',[(-85,57.5),(-84,57.5),(-84,75.5),(-85,75.5)],-24.0,-24.9,0,1,HO)]; cbx=plate('CapBase',[(-96,53,3),(-96,80,3),(-73,80,3),(-73,53,3)],-12,-18.6,1.2,2,SI); cpt=lathe('CapTop',[(Z(80),9.6),(Z(88.6),9.6),(Z(89.6),8.6)],axis='Z',seg=20,at=(11,Y(-84.5),0)); paint(cpt,SI)
ms=[(16.4,23.2),(18.2,26.5),(18.2,30),(16.0,33.8),(11.2,35.4),(11.2,36.4),(10.4,36.9),(10.4,43.4),(11.2,43.9),(11.2,45.5),(17.5,56),(17.5,62)]
mb_=prism('DotMount',[(x,Z(z)) for x,z in ms]+[(-x,Z(z)) for x,z in ms[::-1]],Y(-30.5),Y(-97)); cut(mb_,*[pinx('h',y,40.2,2.1,-30,30,HO,10,0) for y in(-93,-81,-75,-69,-63,-57,-50.6,-44.6,-32.8)],lathe('tc',[(Y(-20),17.6),(Y(-110),17.6)],seg=30,at=(0,0,Z(tz)))); paint(mb_,SI); mk=plate('MKey',[(-69,26.2,2.2),(-69,30.6,2.2),(-60,30.6,2.2),(-60,26.2,2.2)],-17.6,-19.4,.6,1,ST)
g1=lathe('Lens1',[(Y(1.0),15.0),(Y(1.6),8),(Y(1.9),.2)],seg=30,at=(0,0,Z(tz)),capa=False); g2=lathe('Lens2',[(Y(-111.4),14.2),(Y(-112),7),(Y(-112.2),.2)],seg=30,at=(0,0,Z(tz)),capa=False); [paint(x,GL) for x in(g1,g2)]
def disc(n,rr,y,z,seg=12): return paint(obj(n,[(rr*math.cos(2*math.pi*k/seg),Y(y),Z(z)+rr*math.sin(2*math.pi*k/seg)) for k in range(seg)],[tuple(range(seg))]),RE)
rt=[disc('Dot',.42,-40,tz)]
# ================= rear flip sight, folded
iron=[plate('ibody',[(-155,28,1),(-155,41.4,2),(-127,42.4,2),(-121.6,36,2),(-121,28,1)],-9.6,9.6,1,2,SI),plate('iclamp',[(-143,23.4,1),(-143,31,1),(-121,31,1),(-121,23.4,1)],-14.6,14.6,1,1,SI),plate('leaf',[(-136,40),(-131.6,45.6,3),(-126,46.4,3),(-122,43.4,3),(-117,31,1),(-122,31,1)],-6,6,.9,1,SI),plate('itail',[(-174,36.4,1),(-174,39,1),(-160,41,1),(-160,35,1)],-4.6,4.6,.6,1,SI)]
iro=[pinx('drum',-159,33,8.6,-8,-18.2,SI,24,1),pinx('drum2',-159,33,2.2,-17.5,-19,ST,10,.3),pinx('iscr',-133.5,26.8,3.1,-14,-16.6,ST,12,.4),pinx('drumL',-159,33,7.0,8,11,SI,18,1)]
# ================= upright grip with its clamp
gb=slab('GripMount',Polygon(fillet(P([(113,-21.8,2),(113,-44,5),(117,-48,4),(156,-48,4),(160,-44,5),(160,-21.8,2)]),5)),lambda y,z:16.6-3.5*sm(-40,-48,z),lambda y,z:2.6,rings=(.8,2.6),step=5,area=30); chn=bx('gch',-11,11,100,170,-29.5,-10,0); cut(gb,chn); shrink(gb,360); paint(gb,PO)
gs_=[pinx('gscr',137,-30.4,3.6,15,17.6,SC,14,.5),plate('gplate',[(131.5,-30,2),(137,-22.4,2),(142.5,-28,2),(141.5,-36,2),(137,-39.4,2),(132.4,-36,2)],16,17,.4,1,PO)]
gp_=[(-46,15.2)]
for q in range(16): z=-51.2-q*4.9; gp_+=[(z,16.8),(z-2.9,15.4)]
gp_+=[(-130,16.0),(-132.5,18.0),(-137.4,18.2),(-138,17.2),(-139,17.2),(-139.6,18.3),(-153.5,18.3),(-157,15.6),(-158.4,13.6)]
vg=lathe('GripRod',[(Z(z),rr) for z,rr in gp_[::-1]],axis='Z',seg=16,at=(0,Y(137.3),0)); paint(vg,PO)
# ================= groups. S = same left and right (only half is kept and mirrored), A = as it is
SYM=dict(Receiver=[lo,mw,lip,tow,ra,fl,tb,cn,ep,*pins],Handguard=ob0,Barrel=ob1,Muzzle=[mz,mi],Grip=[gr],Stock=[cb,sk,rim,pd,lv,*dk],Foregrip=[gb,vg],Magazine=[mg,*rb,fp,fo],Trigger=[tg],RedDot=[tu,ti,mb_],Glass=[g1,g2],RearSight=iron,Dot=rt,ChargingHandle=[T,hh])
ASY=dict(Receiver=[up,fr,de,fa,fe],Rounds=R,BoltCarrier=[bc,*sr,key,ex],DustCover=[dc,*dr,dl,*dp],Selector=sl,BoltCatch=bk+bg,MagButton=mb,ForwardAssist=[ab],RedDot=[bt_,sd,cp,*cs1,cbx,cpt,mk],RearSight=iro,Barrel=sp,Foregrip=gs_,Magazine=lips,ChargingHandle=gv)
def half(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],dist=.004,plane_co=(0,0,0),plane_no=(1,0,0),clear_inner=True); b.to_mesh(o.data); b.free()
for pre,G in(('S_',SYM),('A_',ASY)):
    for g,l in G.items():
        if pre=='S_':
            for o in l:
                x=[v.co.x for v in o.data.vertices]
                if min(x)<-.01: half(o)
        act(l[0]); [o.select_set(True) for o in l]
        if len(l)>1: bpy.ops.object.join()
        l[0].name=pre+g
tot=0
for o in sorted(bpy.data.objects,key=lambda o:o.name[2:]): k=tris(o)*(2 if o.name[0]=='S' else 1); tot+=k; print(o.name,k,end=' | ')
print('\nTOTAL',tot,round(time.time()-T0,1)); bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/m4/out/parts.blend')
