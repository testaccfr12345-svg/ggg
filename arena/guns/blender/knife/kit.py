"""small modelling kit: everything in mm, +Y = to the butt, +X = left side of the gun, +Z = up, bore = z 0"""
import bpy,bmesh,math,numpy as np,shapely,triangle
from shapely.geometry import Polygon,LineString
from mathutils import Vector,Matrix
S=1.0
Y=lambda y:y
Z=lambda z:z
D=lambda x,y:(1.483*x-1660,1.483*y-330)      # point of the small photo -> trace pixels
YD=lambda x:Y(1.483*x-1660)
ZD=lambda y:Z(1.483*y-330)
def link(o): bpy.context.scene.collection.objects.link(o); return o
def obj(n,v,f):
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(map(float,p)) for p in v],[],[tuple(map(int,q)) for q in f]); me.update(); me.validate(); return link(bpy.data.objects.new(n,me))
def fillet(pts,seg=6):
    """polygon corners (x,y[,r]) -> points with round corners"""
    out=[]; n=len(pts)
    for i in range(n):
        p=np.array(pts[i][:2],float); r=pts[i][2] if len(pts[i])>2 else 0
        a=np.array(pts[i-1][:2],float)-p; b=np.array(pts[(i+1)%n][:2],float)-p; la,lb=np.linalg.norm(a),np.linalg.norm(b); a/=la; b/=lb
        c=np.clip(a@b,-1,1); half=math.acos(c)/2
        if r<=0 or half>1.55: out.append(p); continue
        t=min(r/math.tan(half),la*.49,lb*.49); r=t*math.tan(half); m=a+b; m/=np.linalg.norm(m); ce=p+m*r/math.sin(half); s,e=p+a*t-ce,p+b*t-ce
        ang=math.atan2(s[0]*e[1]-s[1]*e[0],s@e)
        for k in range(seg+1):
            w=ang*k/seg; out.append(ce+np.array([s[0]*math.cos(w)-s[1]*math.sin(w),s[0]*math.sin(w)+s[1]*math.cos(w)]))
    return np.array(out)
def spline(p,n=12):
    p=np.array(p,float); N=len(p); o=[]
    for i in range(N):
        a,b,c,d=p[i-1],p[i],p[(i+1)%N],p[(i+2)%N]
        for k in range(n):
            t=k/n; o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(o)
def slab(n,poly,H,R,rings=(.5,1.6,3.4,6,9.5,14),step=3.5,area=16,lines=()):
    """rounded plate from a side outline. H(y,z) half thickness, R(y,z) edge radius"""
    def res(g):
        L=g.length; k=max(8,int(L/step)); return np.array([g.interpolate(L*i/k).coords[0] for i in range(k)])
    V=[];E=[]
    def add(p):
        s=len(V); V.extend(p.tolist()); E.extend([(s+i,s+(i+1)%len(p)) for i in range(len(p))])
    def ringsof(g): 
        for q in (g.geoms if hasattr(g,'geoms') else [g]):
            if q.is_empty or q.area<20: continue
            for l in [q.exterior,*q.interiors]: yield l
    B=[res(l) for l in ringsof(poly)]
    for b in B: add(b)
    nb=len(V)
    P0=Polygon(B[0],B[1:])
    for d in rings:
        g=P0.buffer(-d,join_style=1)
        for l in ringsof(g): add(res(l))
    for l in lines:
        s=len(V); V.extend([list(p) for p in l]); E.extend([(s+i,s+i+1) for i in range(len(l)-1)])
    holes=[Polygon(h).representative_point().coords[0] for h in B[1:]]
    t=dict(vertices=np.array(V),segments=np.array(E)); 
    if holes: t['holes']=np.array(holes)
    r=triangle.triangulate(t,'pq12a%f'%area); v,f=r['vertices'],r['triangles']
    d=shapely.distance(shapely.points(v),P0.boundary); h=np.array([H(*q) for q in v]); rr=np.minimum(np.array([R(*q) for q in v]),h*.98)
    u=np.clip(1-d/rr,0,1); x=h-rr+rr*np.sqrt(1-u*u)
    onb=d<1e-6; N=len(v)
    A=np.c_[x,v]; Bm=np.c_[-x,v]
    p1,p2=v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]; ar=p1[:,0]*p2[:,1]-p1[:,1]*p2[:,0]; f=np.where((ar>0)[:,None],f,f[:,::-1])
    F=[tuple(q) for q in f]+[tuple(q[::-1]+N) for q in f]
    ed={}
    for q in f:
        for a,b in((q[0],q[1]),(q[1],q[2]),(q[2],q[0])): ed[(a,b)]=1
    for a,b in ed:
        if (b,a) not in ed: F.append((b,a,a+N,b+N))
    return obj(n,np.r_[A,Bm],F)
def lathe(n,prof,axis='Y',seg=32,at=(0,0,0),capa=True,capb=True,phase=0,rad=None):
    """prof = [(along, radius)]; rad(along, angle, r) may change the radius"""
    v=[];f=[]
    for a,r in prof:
        for i in range(seg):
            w=2*math.pi*(i+phase)/seg; q=rad(a,w,r) if rad else r; c,s=q*math.cos(w),q*math.sin(w)
            v.append({'Y':(c,a,s),'X':(a,-c,s),'Z':(c,-s,a)}[axis])
    for k in range(len(prof)-1):
        for i in range(seg): j=(i+1)%seg; f.append((k*seg+i,(k+1)*seg+i,(k+1)*seg+j,k*seg+j))
    if capa: f.append(tuple(range(seg)))
    if capb: f.append(tuple(reversed([(len(prof)-1)*seg+i for i in range(seg)])))
    o=obj(n,np.array(v)+np.array(at),f); fixn(o); return o
def prism(n,sec,a,b,axis='Y',at=(0,0,0)):
    """2D section pushed from a to b. axis Y: section (x,z). axis X: section (y,z). axis Z: section (x,y)"""
    m=len(sec); v=[]
    for t in(a,b):
        for p in sec: v.append({'Y':(p[0],t,p[1]),'X':(t,p[0],p[1]),'Z':(p[0],p[1],t)}[axis])
    f=[tuple(range(m)),tuple(reversed(range(m,2*m)))]+[(i,i+m,(i+1)%m+m,(i+1)%m) for i in range(m)]
    o=obj(n,np.array(v)+np.array(at),f); fixn(o); return o
def box(n,x0,x1,y0,y1,z0,z1): return prism(n,[(x0,z0),(x1,z0),(x1,z1),(x0,z1)],y0,y1)
def fixn(o):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free(); return o
def act(o): 
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active=o
def mod(o,t,**k):
    m=o.modifiers.new('m',t)
    for a,b in k.items(): setattr(m,a,b)
    act(o); bpy.ops.object.modifier_apply(modifier=m.name); return o
def cut(o,*c,keep=False):
    for x in c:
        mod(o,'BOOLEAN',operation='DIFFERENCE',solver='EXACT',object=x)
        if not keep: bpy.data.objects.remove(x)
    return o
def bev(o,w,seg=2,ang=32): return mod(o,'BEVEL',width=w,segments=seg,limit_method='ANGLE',angle_limit=math.radians(ang),harden_normals=False,use_clamp_overlap=True)
def join(n,*o):
    act(o[0])
    for x in o: x.select_set(True)
    bpy.ops.object.join(); r=bpy.context.object; r.name=n; r.data.name=n; return r
def mat(n,c,r,m=0):
    k=bpy.data.materials.get(n) or bpy.data.materials.new(n); k.use_nodes=True; b=k.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m; k.diffuse_color=(*c,1); return k
def paint(o,m): o.data.materials.clear(); o.data.materials.append(m); return o
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
