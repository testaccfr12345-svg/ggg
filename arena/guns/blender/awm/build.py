from kit import *
import sys,time
T0=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
G=mat('Stock',(.078,.086,.046),.62); K=mat('Metal',(.082,.084,.090),.36,.92); KS=mat('ScopeBlack',(.026,.026,.029),.46,.45); ST=mat('Steel',(.30,.30,.31),.30,1); RB=mat('Rubber',(.020,.020,.021),.80); GL=mat('Glass',(.02,.012,.045),.06,.6); SC=mat('Screw',(.05,.05,.055),.38,.9); MG=mat('Mag',(.115,.117,.124),.40,.92); PL=mat('Plastic',(.016,.016,.017),.55); HO=mat('Hole',(.003,.003,.003),.9)
sm=lambda a,b,x: (lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
# ---------- stock
raw=[(45,36,26),(1010,36,12),(1052,51,12),(1168,51,12),(1232,79,26),(1530,80,60),(1585,69,60),(1907,69,4),(1907,366,5),(1853,366,6),(1836,304,14),(1762,286,20),(1628,286,40),(1500,371,24),(1424,375,60),(1355,400,40),(1288,409,30),(1250,402,13),(1238,312,60),(1222,250,13),(1190,250,14),(1160,271,18),(1066,271,20),(1030,233,14),(977,227,7),(961,199,16),(925,192,16),(886,216,9),(760,206,60),(584,158,80),(380,154,0),(46,154,24)]
outer=fillet([(Y(a),Z(b),r*S) for a,b,r in raw],7)
guard=fillet([(Y(a),Z(b),r*S) for a,b,r in[(1049,173,24),(1193,173,30),(1194,257,30),(1049,257,26)]],8)
thumb=spline([(Y(a),Z(b)) for a,b in[(1307,190),(1322,167),(1349,157),(1387,154),(1424,161),(1449,181),(1463,211),(1465,241),(1454,262),(1438,277),(1416,286),(1384,287),(1357,279),(1335,263),(1316,237),(1306,212)]],5)
stock=Polygon(outer,[guard,thumb])
def H(y,z):
    px=y/S+1130; py=25-z/S
    h=28-3.0*sm(1050,1190,px)*1
    h-= 6.0*sm(1185,1285,px)                      # grip
    h+= 2.6*math.exp(-((px-1290)/46)**2-((py-300)/62)**2) # palm swell
    h-= 3.4*math.exp(-((px-1512)/52)**2)*sm(150,250,py)   # neck behind the thumbhole
    h+= 3.2*sm(1500,1620,px)                      # butt
    h-= 2.8*(1-sm(56,62,py))*sm(66,82,px)*(1-sm(592,616,px)) # the ledge along the forend
    h-= 5.0*sm(168,262,py)*sm(1000,1046,px)*(1-sm(1196,1226,px))*1.0 # slimmer round the trigger
    return h
def R(y,z):
    px=y/S+1130; py=25-z/S
    r=5.5+3.0*sm(120,150,py)*(1-sm(560,760,px))
    g=sm(1195,1262,px)*(1-sm(1560,1650,px)); r=r*(1-g)+13.5*g
    r-= 1.6*sm(168,200,py)*sm(1010,1046,px)*(1-sm(1190,1215,px))
    r-= 2.7*(1-sm(70,110,py))*(1-sm(600,700,px))
    return r
st=slab('Stock',stock,H,R); print('stock raw',tris(st),round(time.time()-T0,1))
ch=lathe('c1',[(Y(20),17),(Y(560),17),(Y(566),20)],seg=40); ca=box('c2',-17.8,17.8,Y(560),Y(1207),-16.5,40)
nb=prism('c3',fillet([(Y(1068),-23,4),(Y(1122),-23,4),(Y(1122),20),(Y(1068),20)],4).tolist(),-60,-10,'X')
well=prism('c4',fillet([(-15.2,Y(764)-1,3),(15.2,Y(764)-1,3),(15.2,Y(1003)+1.2,3),(-15.2,Y(1003)+1.2,3)],3).tolist(),-120,-26,'Z')
cut(st,ch,ca,well); print('stock cut',tris(st),round(time.time()-T0,1))
mod(st,'WELD',merge_threshold=.02)
mod(st,'DECIMATE',decimate_type='COLLAPSE',ratio=min(1,4000/tris(st)),use_symmetry=True,symmetry_axis='X'); print('stock',tris(st),round(time.time()-T0,1))
for px,pz,ln,ra,dp in((92,97,24,19,5.0),(1893,120,40,21,5.0)):
    yy,zz=Y(px),Z(pz); r=ra*S; arc=[(yy+ln*S*(1 if math.cos(t)>0 else -1)+r*math.cos(t),zz+r*math.sin(t)) for t in [math.pi*2*(k+.5)/20 for k in range(20)]]; h0=H(yy-ln*S,zz) if px<500 else H(Y(1850),zz)
    for s in(1,-1): cut(st,prism('pk',arc,s*(h0-dp),s*40,'X'))
bev(st,.7,1,60)
paint(st,G)
# ---------- barrel with flutes, brake
fl=lambda a,w,r: r-(2.3*sm(Y(-905),Y(-868),a)*(1-sm(Y(345),Y(392),a)))*max(0,math.cos(6*w))**2.2
ys=[Y(p) for p in(-1050,-906,-890,-872,-300,340,368,394,470,584)]; rs=[10.4,10.7,10.7,10.8,11.9,13.1,13.15,13.2,14.4,14.6]
ba=lathe('Barrel',list(zip(ys,rs)),seg=36,rad=fl,capa=False); paint(ba,K)
br=lathe('Brake',[(Y(-1044),10.6),(Y(-1046),13.0),(Y(-1064),13.0),(Y(-1068),14.8),(Y(-1190),14.8),(Y(-1196),13.8),(Y(-1196),5.0),(Y(-1150),5.0)],seg=26,capa=False,capb=False)
cs=[]
for i in range(3): cs.append(prism('s%d'%i,fillet([(Y(-1090-i*34)-3.9,-8,3),(Y(-1090-i*34)+3.9,-8,3),(Y(-1090-i*34)+3.9,8,3),(Y(-1090-i*34)-3.9,8,3)],3).tolist(),-30,30,'X'))
inner=lathe('BrakeIn',[(Y(-1185),6.3),(Y(-1070),6.3)],seg=16); paint(inner,HO); paint(br,K)
cut(br,*cs)
for p in br.data.polygons: p.material_index=0
# ---------- receiver, rail
sec=[(-17.5,-16),(17.5,-16),(17.5,3),(12.2,11.6),(-12.2,11.6),(-17.5,3)]
rc=prism('Receiver',sec,Y(584),Y(1119)); 
port=prism('p1',fillet([(Y(722),-5.5,4),(Y(978),-5.5,4),(Y(978),14),(Y(722),14)],4).tolist(),-40,-3.5,'X'); slot=box('p2',-40,-9,Y(1082),Y(1130),-5.6,5.6); tun=lathe('p3',[(Y(640),10.6),(Y(1140),10.6)],seg=28)
cut(rc,port,slot,tun); bev(rc,.8,2); paint(rc,K)
t=[(Y(521),11.5),(Y(521),19.6)]; y=Y(521)+4.6; e=Y(1113)
while y+5.4<e-3: t+=[(y,19.6),(y+.01,16.9),(y+5.2,16.9),(y+5.21,19.6)]; y+=10.0
t+=[(e,19.6),(e,11.5)]
ra=prism('Rail',t,-10.6,10.6,'X'); paint(ra,K)
for v in ra.data.vertices:
    if v.co.z>19: v.co.x*=.80
    elif v.co.z<12: v.co.x*=.82
# ---------- bolt: body, shroud, handle, knob
bo=lathe('BoltBody',[(Y(690),8.2),(Y(692),9.7),(Y(1121),9.7)],seg=28); paint(bo,ST)
sh=prism('Shroud',[(-13,-8.5),(13,-8.5),(14.5,-5),(14.5,4),(9.5,10.8),(-9.5,10.8),(-14.5,4),(-14.5,-5)],Y(1121),Y(1204)); bev(sh,1.3,2); paint(sh,K)
pin=lathe('Pin',[(Y(1203),3.1),(Y(1220),3.1),(Y(1223),2.2)],seg=14,at=(0,0,-2)); paint(pin,ST)
yb=Y(1100); path=[(-6,yb,0),(-17,yb,-.6),(-27,yb+1.5,-4.2),(-35,yb+4,-10.5),(-43,yb+6.5,-18)]; rad=[5.2,5.0,4.8,4.6,4.9]
V=[];F=[];sg=14
from mathutils import noise
P=[Vector(p) for p in path]
for i,p in enumerate(P):
    d=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); u=d.cross(Vector((0,1,0))).normalized(); w=d.cross(u)
    for k in range(sg): a=2*math.pi*k/sg; V.append(p+u*math.cos(a)*rad[i]+w*math.sin(a)*rad[i])
for i in range(len(P)-1):
    for k in range(sg): j=(k+1)%sg; F.append((i*sg+k,i*sg+j,(i+1)*sg+j,(i+1)*sg+k))
hd=obj('Handle',V,F); fixn(hd); paint(hd,ST)
kn=lathe('Knob',[(-12.4,3),(-11.6,7),(-9,10.4),(-4,12.7),(1,13),(6,11.6),(9.6,8.7),(11.7,5.2),(12.3,2.2)],axis='X',seg=22); d=(P[-1]-P[-2]).normalized(); kn.matrix_world=Matrix.Translation(P[-1]+d*11)@Vector((-1,0,0)).rotation_difference(d).to_matrix().to_4x4()@Matrix.Rotation(math.pi,4,'Z'); act(kn); bpy.ops.object.transform_apply(); paint(kn,RB)
# ---------- magazine
q=[(Y(764),Z(120),1),(Y(764),Z(282),2.6),(Y(1003),Z(311),2.6),(Y(1003),Z(120),1)]
mg=prism('MagBox',fillet(q,4).tolist(),-13.2,13.2,'X'); bev(mg,1.6,2,50)
rb=[]
for px in(846,944):
    for s in(1,-1): r=prism('rib',fillet([(Y(px)-2.6,Z(150)),(Y(px)-2.6,Z(268),2.4),(Y(px)+2.6,Z(268),2.4),(Y(px)+2.6,Z(150))],4).tolist(),s*12.5,s*14.3,'X'); bev(r,.7,1,50); rb.append(r)
fp=prism('floor',fillet([(Y(760),Z(276)),(Y(760),Z(284.5),2),(Y(1007),Z(314),2),(Y(1007),Z(305.5))],3).tolist(),-14.6,14.6,'X'); bev(fp,.9,1,50)
mag=join('Magazine',mg,fp,*rb); paint(mag,MG)
# ---------- trigger, magazine catch
tr=[(1118,168),(1132,168),(1139,186),(1143,206),(1140,226),(1130,241),(1118,247),(1117,243),(1126,235),(1132,222),(1134,206),(1130,188),(1122,178)]
tg=prism('Trigger',[(Y(a),Z(b)) for a,b in tr],-3.6,3.6,'X'); bev(tg,.9,2,40); paint(tg,ST)
lv=prism('Catch',[(Y(1016),Z(225)),(Y(1023),Z(225)),(Y(1025),Z(287)),(Y(1019),Z(287))],-7,7,'X'); bev(lv,.8,1); paint(lv,K)
# ---------- cheek piece, butt plate
cp=[D(2154,236)+(9,),D(2163,231)+(12,),D(2368,231)+(30,),D(2399,247)+(20,),D(2399,262)+(3,),D(2172,262)+(3,),D(2154,252)+(5,)]
ck=slab('Cheek',Polygon(fillet([(Y(a),Z(b),r*S) for a,b,r in cp],5)),lambda y,z:20.5,lambda y,z:4+9.5*sm(ZD(258),ZD(243),z),rings=(.7,2.2,4.6,8,12),step=6,area=40); mod(ck,'DECIMATE',ratio=min(1,560/tris(ck)),use_symmetry=True,symmetry_axis='X'); paint(ck,RB)
po=[lathe('post%d'%i,[(ZD(279),4),(ZD(258),4)],axis='Z',seg=12,at=(x,YD(yy),0)) for i,(x,yy) in enumerate(((11,2203),(-11,2203),(11,2322),(-11,2322)))]
for p in po: paint(p,ST)
def layer(n,q,h,rd,m,k,ar=26):
    o=slab(n,Polygon(fillet([(Y(a),Z(b),r*S) for a,b,r in q],5)),lambda y,z:h,lambda y,z:rd,rings=(.7,2.2,4.6,8),step=5,area=ar); mod(o,'DECIMATE',ratio=min(1,k/tris(o)),use_symmetry=True,symmetry_axis='X'); return paint(o,m)
p1=layer('Butt1',[D(2402,254)+(4,),D(2449,252.5)+(3,),D(2449,470)+(3,),D(2402,469)+(4,)],22.6,3.2,PL,300)
p2=layer('Butt2',[D(2446,257)+(2,),D(2466,257)+(2,),D(2466,466)+(2,),D(2446,466)+(2,)],21.2,1.6,PL,150)
p3=layer('Butt3',[D(2462,251)+(5,),D(2494,249)+(20,),D(2510,258)+(16,),D(2504,330)+(90,),D(2507,410)+(90,),D(2519,480)+(9,),D(2512,489)+(7,),D(2486,474)+(20,),D(2462,472)+(5,)],23.6,8.5,RB,700,18)
# ---------- scope
zs=ZD(148); s1=[(1257,46),(1257,50.6),(1262,51.4),(1300,51.4),(1392,50.4),(1500,37.6),(1545,30.6),(1560,30.2),(1606,30.2),(1610,34),(1690,34),(1694,30.2),(1770,30.2),(1822,30.2),(1826,36.4),(1866,36.8),(1870,34.6),(1966,34.8),(1970,36.6),(1982,36.6),(1982,31)]
k=.586
sco=lathe('Tube',[(YD(a),r*k) for a,r in s1],seg=36,at=(0,0,zs),capa=False,capb=False); paint(sco,KS)
hood=lathe('Hood',[(YD(1257),46*k),(YD(1290),45*k),(YD(1290),1)],seg=40,at=(0,0,zs),capa=False); paint(hood,KS)
g1=lathe('Lens1',[(YD(1286),1),(YD(1287),16*k),(YD(1289),32*k),(YD(1292),45.5*k)],seg=40,at=(0,0,zs),capb=False,capa=True); fixn(g1); paint(g1,GL)
g2=lathe('Lens2',[(YD(1974),30.8*k),(YD(1976),15*k),(YD(1976.5),1)],seg=32,at=(0,0,zs),capa=False); paint(g2,GL)
hd2=lathe('Hood2',[(YD(1982),31*k),(YD(1973),30.6*k)],seg=32,at=(0,0,zs),capa=False,capb=False); paint(hd2,KS)
def kturn(n,ax,at,pr,knurl,seg=30):
    f=lambda a,w,r: r-(.55 if knurl[0]<a<knurl[1] and int(round(w/(2*math.pi)*seg))%2 else 0); o=lathe(n,pr,axis=ax,seg=seg,at=at,rad=f); paint(o,KS); return o
yt=YD(1649)
top=kturn('Top','Z',(0,yt,0),[(zs+10,18),(zs+21,18),(zs+21.6,17.2),(zs+33,17.2),(zs+33.3,17.8),(zs+34,18.2),(zs+45,18.2),(zs+46.2,17),(zs+46.4,14),(zs+50,14),(zs+50.8,13)],(zs+33.9,zs+45.1))
lef=kturn('SideL','X',(0,yt,zs),[(10,21),(22,21.4),(22.6,20.6),(24,20.6),(24.4,21.4),(36,21.4),(37.2,20.2)],(24.3,36.1),32)
rig=kturn('SideR','X',(0,yt,zs),[(10,17),(23,17),(23.6,16.2),(24.6,16.2),(25,17),(36,17),(37.2,15.8)],(24.9,36.1),28); rig.matrix_world=Matrix.Translation((0,2*yt,0))@Matrix.Rotation(math.pi,4,'Z'); act(rig); bpy.ops.object.transform_apply(); fixn(rig)
yi=YD(1796); il=kturn('Illum','X',(0,yi,zs),[(12,15),(26,15),(27,14),(27.4,12)],(99,99),24)
zr=join('ZoomRibs',*[prism('zr%d'%i,[(-1.5,0),(1.5,0),(1.0,1.5),(-1.0,1.5)],YD(1829),YD(1863)) for i in range(14)])
i=0
vs=zr.data.vertices
for n in range(14):
    M=Matrix.Rotation(2*math.pi*n/14,4,'Y')@Matrix.Translation((0,0,21.2))
    for v in vs[n*8:n*8+8]: v.co=M@v.co+Vector((0,0,zs))
paint(zr,KS)
# ---------- mount
mb=prism('Mount',[(-13.5,14.2),(13.5,14.2),(14.5,17),(14.5,21),(10,27),(-10,27),(-14.5,21),(-14.5,17)],YD(1558),YD(1768)); bev(mb,.8,1)
rg=[]
for a,b in((1558,1593),(1733,1768)):
    r=lathe('Ring%d'%a,[(YD(a),22.2),(YD(b),22.2)],seg=36,at=(0,0,zs)); ped=prism('Ped%d'%a,[(-13,24),(13,24),(17,zs-14),(20,zs-3),(-20,zs-3),(-17,zs-14)],YD(a),YD(b)); lug=[box('lug%d%d'%(a,s),*sorted((s*19,s*25)),YD(a)+1.5,YD(b)-1.5,zs-5,zs+5) for s in(1,-1)]
    for x in(r,ped,*lug): bev(x,.9,1,40)
    rg+=[r,ped,*lug]
mount=join('MountAll',mb,*rg); paint(mount,K)
# ---------- screws (torx heads), stock and mount
def screw(n,x,y,z,r,s,m):
    pr=[(0,r),(1.3,r-.4),(1.3,r*.5),(.4,r*.45)]; o=lathe(n,pr,axis='X',seg=12 if r>4 else 9,at=(0,0,0),capa=False); M=Matrix.Translation((x,y,z)) if s>0 else Matrix.Translation((x,y,z))@Matrix.Rotation(math.pi,4,'Z'); o.matrix_world=M; act(o); bpy.ops.object.transform_apply(); fixn(o); paint(o,m); o.data.materials.append(HO); o.data.polygons[-1].material_index=1; return o
scr=[]
for a,b,r in[(1221,298,5.4),(1410,298,5.4),(1604,312,5.4),(1808,310,5.4),(2012,299,5.2),(2104,299,5.2),(2303,299,5.2),(2218,392,5.2),(2364,392,5.2),(1995,448,5.2),(2236,299,8.6)]:
    u,v=YD(a),ZD(b)
    for s in(1,): scr.append(screw('sc',s*(H(u,v)-.8),u,v,r,s,SC))
for a in(1572,1663,1754):
    for s in(1,): scr.append(screw('ms',s*14.0,YD(a),19.2,3.6,s,ST))
for a in(1568,1583,1743,1758):
    for s in(1,):
        o=lathe('ls',[(zs+5,2.9),(zs+7.4,2.9),(zs+7.9,2.3)],axis='Z',seg=9,at=(s*22,YD(a),0)); paint(o,ST); scr.append(o)
for a,b,c in((58,126,97),(1836,1909,120)):
    o=lathe('bar',[(Y(a),2.5),(Y(b),2.5)],seg=9,at=(H(Y((a+b)/2),Z(c))-1.9,0,Z(c))); paint(o,K); scr.append(o)
scr=join('Screws',*scr)

def half(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],dist=.004,plane_co=(0,0,0),plane_no=(1,0,0),clear_inner=True); b.to_mesh(o.data); b.free(); return o
ob=bpy.data.objects
SYM=dict(Stock=['Stock'],Metal=['Barrel','Brake','BrakeIn','Rail','Screws','Catch','Butt1','Butt2','Butt3','Cheek','post0','post2'],Scope=['Tube','Hood','Hood2','Top','ZoomRibs','MountAll'],Lens=['Lens1','Lens2'],Bolt=['Shroud','Pin'],Magazine=['Magazine'],Trigger=['Trigger'])
ASY=dict(Metal=['Receiver'],Scope=['SideL','SideR','Illum'],Bolt=['BoltBody','Handle','Knob'])
for x in('post1','post3'): bpy.data.objects.remove(ob[x])
nb.name='NOTCH'; nb.hide_render=True
for g,l in SYM.items():
    for n in l:
        if n!='Screws': half(ob[n])
    act(ob[l[0]]); 
    for n in l: ob[n].select_set(True)
    if len(l)>1: bpy.ops.object.join()
    ob[l[0]].name='S_'+g
for g,l in ASY.items():
    act(ob[l[0]])
    for n in l: ob[n].select_set(True)
    if len(l)>1: bpy.ops.object.join()
    ob[l[0]].name='A_'+g
tot=0
for o in ob:
    if o.name=='NOTCH': continue
    k=tris(o)*(2 if o.name[0]=='S' else 1); tot+=k; print(o.name,k,end=' | ')
print('\nTOTAL',tot,round(time.time()-T0,1)); bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/616169558719/scratchpad/awm/out/parts.blend')
