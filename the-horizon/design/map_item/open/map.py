import bpy,bmesh,math,random,sys,os
import numpy as np
from mathutils import Vector,Matrix,Quaternion,noise as NO
from mathutils.geometry import delaunay_2d_cdt
W=sys.argv[-2]+'/';mode=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
V=[];F=[];UV=[];WELD=[];random.seed(11)
def add(v,f,u):
    b=len(V);V.extend(v);UV.extend(u);F.extend([tuple(i+b for i in q) for q in f])
def reg(x,y,w,h):return lambda a,b:((x+a*w)/1024,1-(y+b*h)/1024)
FACE,BACK,WOOD,CORD=reg(0,0,760,846),reg(764,0,260,578),reg(765,583,126,440),reg(897,583,126,440)
EDGE=[reg(1,850+i*43+1,758,41) for i in range(4)]
MW,MH=1.64,1.826;BW,BH=.955,1.045
def bend(x,z):
    q=min(1.2,abs(x)/BW);t=z/BH
    y=-.085*q**2.2+.022*math.sin(x*4.1+z*1.6+.6)+.016*math.cos(z*4.7+x*1.9)+.010*math.sin(z*14.3)*q**3
    return y-.045*max(0,-t)**3*(1-q*q*.6)+.05*max(0,t)**4*(1-q*q*.5)
def P(x,z,off):
    e=.004;n=Vector((bend(x+e,z)-bend(x-e,z),-2*e,bend(x,z+e)-bend(x,z-e))).normalized()
    return Vector((x,bend(x,z),z))+n*off
# --- map sheet, outline taken from the picture
E=np.load(W+'edge.npz');w,h=int(E['w']),int(E['h']);ins=5
sm=lambda a,i,r=4:float(np.median(a[max(0,i-r):i+r+1]))
def side(n):return [(k+random.uniform(-.28,.28)*(0<k<n))/n for k in range(n)]
o=[]
for a in side(15):i=int(30+a*(w-60));o.append((i,sm(E['T'],i)+ins))
for a in side(17):i=int(30+a*(h-60));o.append((sm(E['R'],i)-ins,i))
for a in side(15):i=int(w-30-a*(w-60));o.append((i,sm(E['B'],i)-ins))
for a in side(17):i=int(h-30-a*(h-60));o.append((sm(E['L'],i)+ins,i))
co=[Vector((x/w,y/h)) for x,y in o];m=len(co)
gx,gy=8,9;pts=co+[Vector((.075+.85*i/gx,.07+.86*j/gy)) for j in range(gy+1) for i in range(gx+1)]
vv,_,ff,*_=delaunay_2d_cdt(pts,[(i,(i+1)%m) for i in range(m)],[],1,1e-5)
lift=lambda u,v:.030*max(0,(u+(1-v))-1.80)/.2+.022*max(0,((1-u)+v)-1.84)/.16
fp=[P((p.x-.5)*MW,(.5-p.y)*MH,.020+lift(p.x,p.y)+.004*NO.noise(Vector((p.x*9,p.y*9,1)))) for p in vv]
def ccw(f):
    a,b,c=[vv[i] for i in f[:3]];return f if (b-a).cross(c-a)<0 else f[::-1]
def fix(v,f,want):
    a,b,c=[v[i] for i in f[:3]];return f if (b-a).cross(c-a).dot(want)>0 else f[::-1]
OUT=Vector((0,-1,0))
add(fp,[fix(fp,tuple(f),OUT) for f in ff],[FACE(p.x,p.y) for p in vv])
v=[];u=[];f=[]
for k in range(m+1):
    p=co[k%m];x,z=(p.x-.5)*MW,(.5-p.y)*MH;c=Vector((x,0,z));v+=[fp[k%m].copy(),P(x*.985,z*.985,.003)];q=min(max(p.x,.004),.996),min(max(p.y,.004),.996);u+=[FACE(*q),FACE(q[0]+(.5-q[0])*.012,q[1]+(.5-q[1])*.012)]
for k in range(m):
    a=2*k;d=v[a]-Vector((0,v[a].y,0));f.append(fix(v,(a,a+1,a+3,a+2),d))
add(v,f,u)
# --- hide behind it: front ring, back, edge
def bo(s,t):
    a={0:(-1+2*t,1),1:(1,1-2*t),2:(1-2*t,-1),3:(-1,-1+2*t)}[s];c=max(abs(a[0]),abs(a[1]))
    r=1+.020*NO.noise(Vector((a[0]*3.1,a[1]*3.1,7)))+.012*NO.noise(Vector((a[0]*9,a[1]*9,2)));k=abs(a[0]*a[1])**7;r*=1-.045*k
    return a[0]*BW*r,a[1]*BH*r
ns=[14,16,14,16];ring=[]
for s in range(4):
    v=[];u=[];f=[]
    for k in range(ns[s]+1):
        t=k/ns[s];x,z=bo(s,t);ix,iz={0:((-1+2*t)*.76,.86),1:(.76,(1-2*t)*.86),2:((1-2*t)*.76,-.86),3:(-.76,(-1+2*t)*.86)}[s]
        jx,jz=x+(ix-x)*.18,z+(iz-z)*.18
        v+=[P(x,z,.002),P(jx,jz,.011),P(ix,iz,.004)];u+=[EDGE[s](t,0),EDGE[s](t,.22),EDGE[s](t,1)]
        if k<ns[s]:ring.append((x,z))
    for k in range(ns[s]):
        a=3*k;f+=[fix(v,(a,a+3,a+4,a+1),OUT),fix(v,(a+1,a+4,a+5,a+2),OUT)]
    add(v,f,u)
m2=len(ring)
for sg in(-1,1):
    pp=[Vector((x*sg,z)) for x,z in ring if x*sg>.03];zs=[z for x,z in ring if x*sg>.03]
    top=max(ring,key=lambda q:q[1]-abs(q[0])*3)[1];bot=min(ring,key=lambda q:q[1]+abs(q[0])*3)[1]
    pp.sort(key=lambda p:math.atan2(p.y,p.x));loop=[Vector((0,bot))]+pp+[Vector((0,top))]
    n0=len(loop);loop+=[Vector((0,bot+(top-bot)*k/7)) for k in range(6,0,-1)];n1=len(loop)
    al=loop+[Vector((.22+.26*i,-.8+.32*j)) for i in range(3) for j in range(6)]
    a2,_,f2,*_=delaunay_2d_cdt(al,[(i,(i+1)%n1) for i in range(n1)],[],1,1e-5)
    v=[P(p.x*sg,p.y,-.016) for p in a2];uu=[BACK(1-min(1,p.x/BW)*.995,(.5-sg*p.y/BH*.5)*.99+.005) for p in a2]
    add(v,[fix(v,tuple(q),-OUT) for q in f2],uu)
v=[];u=[];f=[]
for k in range(m2+1):
    x,z=ring[k%m2];v+=[P(x,z,.002),P(x,z,-.016)];u+=[EDGE[0](k/m2,.01),EDGE[0](k/m2,.10)]
for k in range(m2):
    a=2*k;x,z=ring[k];f.append(fix(v,(a,a+1,a+3,a+2),Vector((x/BW,0,z/BH))))
add(v,f,u)
def tube(path,r,n,rg,rep,flat=1,cap=False,capreg=None,tw=0):
    path=[Vector(p) for p in path];m=len(path);v=[];u=[];f=[];L=0;pa=None
    for k,p in enumerate(path):
        d=(path[min(k+1,m-1)]-path[max(k-1,0)]).normalized()
        if pa is None:a=d.cross(Vector((.2,1,.1)) if abs(d.y)<.8 else Vector((1,0,.1))).normalized()
        else:a=(pa-d*pa.dot(d)).normalized()
        pa=a;b=d.cross(a);rr=r(k/(m-1)) if callable(r) else r
        if k:L+=(p-path[k-1]).length
        for s in range(n+1):
            q=s/n*6.2832+tw;j=1+(.13*NO.noise(Vector((math.cos(q)*1.2,math.sin(q)*1.2,p.z*2.3+p.x*5))) if rg is WOOD else 0);v.append(p+(a*math.cos(q)+b*math.sin(q)*flat)*rr*j);u.append((s/n,L*rep))
    if rg is WOOD:
        u=[rg(a,b/(L*rep)) for a,b in u]
        for k in range(m-1):
            for s in range(n):i=k*(n+1)+s;f.append((i,i+n+1,i+n+2,i+1)[::-1])
        add(v,f,u)
    else:
        w0=len(V)
        for k in range(m-1):
            A=v[k*(n+1):(k+2)*(n+1)];U=u[k*(n+1):(k+2)*(n+1)];lo=U[0][1];hi=U[-1][1];st=(lo*1.0)%max(1e-6,1-(hi-lo)) if hi-lo<1 else 0
            add([p.copy() for p in A],[(s,s+n+1,s+n+2,s+1)[::-1] for s in range(n)],[rg(a,b-lo+st) for a,b in U])
        WELD.append((w0,len(V)))
    if cap:
        for e in((m-1,) if cap=='end' else (0,m-1)):
            c=[V[len(V)-len(v)+e*(n+1)+s].copy() for s in range(n)] if False else [v[e*(n+1)+s].copy() for s in range(n)]
            cc=sum(c,Vector())/n;dd=(path[e]-path[1 if e==0 else m-2]).normalized();cv=[cc+dd*.012]+c;cf=[fix(cv,(0,1+s,1+(s+1)%n),dd) for s in range(n)]
            add(cv,cf,[WOOD(.62,.86)]+[WOOD(.62+.10*math.cos(s/n*6.28),.86+.03*math.sin(s/n*6.28)) for s in range(n)])
SX=1.055;TOPZ,LOWZ=1.23,-1.62
sy=lambda z:bend(BW,max(-1.05,min(1.05,z)))-.004
def stick(sg):
    path=[(sg*SX+.034*math.sin(z*2.3+sg*1.3)+.012*math.sin(z*5.1+sg),sy(z)*.6-.05+.022*math.sin(z*2.7+sg),z+(0 if 0<k<8 else 0)) for k,z in [(k,LOWZ+(TOPZ-LOWZ)*k/8) for k in range(9)]]
    tube(path,lambda q:(.074-.020*q+.007*math.sin(q*11+sg*2))*(1.16 if abs(q-(.75 if sg<0 else .5))<.01 else 1),8,WOOD,.3,cap=True)
    k=6 if sg<0 else 4;c=Vector(path[k]);tube([c+Vector((sg*.03,-.02,-.02)),c+Vector((sg*.082,-.05,.035)),c+Vector((sg*.108,-.064,.070))],lambda q:.036-.012*q,6,WOOD,2,cap='end');return path
SP={s:stick(s) for s in(-1,1)}
def at(sg,z):
    p=SP[sg];k=(z-LOWZ)/(TOPZ-LOWZ)*8;i=max(0,min(7,int(k)));q=k-i;return Vector(p[i]).lerp(Vector(p[i+1]),q)
# --- lacing: one cord running round the stick and through the hide
for sg in(-1,1):
    T=7;path=[]
    for k in range(T):
        z0=.90-k*.288;hx=sg*(BW-.075)
        for a,(kind) in enumerate(('h','f','o','b')):
            z=z0-.288*a/4;c=at(sg,z)
            if kind=='h':path+=[P(hx-sg*.004,z,.0),P(hx+sg*.012,z-.012,.030)]
            elif kind=='f':path.append(c+Vector((-sg*.012,-.088,0)))
            elif kind=='o':path.append(c+Vector((sg*.088,.0,0)))
            elif k<T-1:path+=[c+Vector((-sg*.012,.088,0)),P(hx+sg*.012,z-.05,-.034)]
            else:path.append(c+Vector((0,.06,-.02)))
    tube(path,.0145,4,CORD,1.15)
    for z,hh in((TOPZ-.13,.075),(-1.13,.10)):
        c0,c1=at(sg,z+hh/2),at(sg,z-hh/2);nn=9;v=[];u=[];f=[]
        for j,(c,r) in enumerate(((c0+Vector((0,0,.006)),.060),(c0,.083),(c1,.085),(c1-Vector((0,0,.006)),.062))):
            for s in range(nn+1):q=s/nn*6.2832;v.append(c+Vector((math.cos(q)*r,math.sin(q)*r,0)));u.append(CORD(.02+.96*[.0,.08,.92,1][j],s/nn*.9))
        for j in range(3):
            for s in range(nn):a=j*(nn+1)+s;q=(s+.5)/nn*6.2832;f.append(fix(v,(a,a+1,a+nn+2,a+nn+1),Vector((math.cos(q),math.sin(q),[1,0,-1][j-0] if j!=1 else 0))))
        add(v,f,u)
# --- stitches holding the map on the hide
def stitch(x0,z0,x1,z1):
    d=Vector((x1-x0,z1-z0));s=Vector((-d.y,d.x)).normalized()*.0085;v=[];u=[]
    for t,o1 in((0,-.002),(.28,.036),(.72,.038),(1,.012)):
        c=Vector((x0,z0))+d*t
        for sd,of in((-1,-.004),(0,.006),(1,-.004)):v.append(P(c.x+s.x*sd,c.y+s.y*sd,o1+of));u.append(CORD(.1+.28*(sd+1)/2,.1+t*.12))
    add(v,[fix(v,(3*j+i,3*j+i+1,3*j+i+4,3*j+i+3),OUT) for j in range(3) for i in range(2)],u)
for n,ax in((9,0),(9,1)):
    for k in range(n):
        t=(k+.5)/n*2-1+random.uniform(-.02,.02);j=random.uniform(-.018,.018)
        for sg in(-1,1):
            if ax==0:stitch(t*.76,sg*(MH/2+.040),t*.76+j,sg*(MH/2-.030))
            else:stitch(sg*(MW/2+.030),t*.86,sg*(MW/2-.026),t*.86+j)
me=bpy.data.meshes.new('Map');me.from_pydata([tuple(p) for p in V],[],F);l=me.uv_layers.new(name='UVMap')
for p in me.polygons:
    p.use_smooth=True
    for li,vi in zip(p.loop_indices,p.vertices):l.data[li].uv=UV[vi]
o=bpy.data.objects.new('Handle',me);sc.collection.objects.link(o)
bm=bmesh.new();bm.from_mesh(me);bm.verts.ensure_lookup_table();wv=[bm.verts[i] for a,b in WELD for i in range(a,b)];bmesh.ops.remove_doubles(bm,verts=wv,dist=1e-5);bmesh.ops.triangulate(bm,faces=bm.faces);bmesh.ops.delete(bm,geom=[q for q in bm.faces if q.calc_area()<1e-9],context='FACES');bmesh.ops.delete(bm,geom=[q for q in bm.verts if not q.link_faces],context='VERTS');bm.to_mesh(me);bm.free()
print('TRIS',len(me.polygons),'size',[round(x,3) for x in o.dimensions])
def tex(m,n,cs='sRGB'):
    i=m.node_tree.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(W+n);i.image.colorspace_settings.name=cs;return i
m=bpy.data.materials.new('Map');m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];nt.links.new(tex(m,'base.png' if mode=='bake' else 'MapColor.png').outputs[0],b.inputs['Base Color'])
nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(tex(m,'MapNormal.png','Non-Color').outputs[0],nm.inputs['Color']);nt.links.new(nm.outputs[0],b.inputs['Normal']);nt.links.new(tex(m,'MapRoughness.png','Non-Color').outputs[0],b.inputs['Roughness']);b.inputs['Specular IOR Level'].default_value=.3;me.materials.append(m);m.use_backface_culling=True
sc.render.engine='CYCLES';sc.render.threads_mode='FIXED';sc.render.threads=4;wd=bpy.data.worlds.new('w');sc.world=wd;wd.use_nodes=True;bg=wd.node_tree.nodes['Background']
if mode=='bake':
    from PIL import Image,ImageFilter
    im=bpy.data.images.new('ao',1024,1024);n=nt.nodes.new('ShaderNodeTexImage');n.image=im;nt.nodes.active=n;wd.light_settings.distance=.12;sc.cycles.samples=48;bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.bake(type='AO',margin=4);im.filepath_raw=W+'ao.png';im.file_format='PNG';im.save()
    a=np.asarray(Image.open(W+'ao.png').convert('L').filter(ImageFilter.GaussianBlur(1.4)),np.float32)/255;c=np.asarray(Image.open(W+'base.png'),np.float32);k=np.ones((1024,1024),np.float32);k[:846,:760]=.42+.58*np.clip(a[:846,:760]*1.25,0,1);k[850:1022,:760]=.4+.6*np.clip(a[850:1022,:760]*1.2,0,1)
    Image.fromarray(np.clip(c*k[...,None],0,255).astype(np.uint8)).save(W+'MapColor.png')
    m.use_backface_culling=False;bpy.ops.export_scene.fbx(filepath=W+'Map.fbx',use_selection=True,object_types={'MESH'},global_scale=1,apply_unit_scale=True,mesh_smooth_type='FACE',path_mode='STRIP');sys.exit()
def light(p,e,s,c,to=(0,0,0)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=s;q.color=c;x=bpy.data.objects.new('l',q);sc.collection.objects.link(x);x.location=p;x.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);sc.collection.objects.link(cam);sc.camera=cam
sc.cycles.samples=int(os.environ.get('SPP','32'));sc.cycles.use_denoising=True;sc.view_settings.view_transform='Standard'
if mode=='hand':
    skin=bpy.data.materials.new('s');skin.use_nodes=True;sb=skin.node_tree.nodes['Principled BSDF'];sb.inputs['Base Color'].default_value=(.60,.33,.21,1);sb.inputs['Roughness'].default_value=.75
    M=Matrix.Translation((0,2.75,-.10))@Matrix.Rotation(math.radians(-13),4,'X');o.matrix_world=M
    for sg in(-1,1):
        g=M@(at(sg,-1.36)+Vector((sg*.02,.02,0)));d=Vector((sg*.10,-1,-.62)).normalized()
        bpy.ops.mesh.primitive_cube_add(size=1);a=bpy.context.object;a.scale=(.55,.55,4.4);bpy.ops.object.transform_apply(scale=True)
        a.rotation_euler=(-d).to_track_quat('Z','X').to_euler();a.location=g+d*(2.2-.26);bv=a.modifiers.new('b','BEVEL');bv.width=.045;bv.segments=3;a.data.materials.append(skin)
        for p in a.data.polygons:p.use_smooth=True
    cam.rotation_euler=(math.radians(90),0,0);cd.sensor_fit='VERTICAL';cd.angle=math.radians(70);cd.clip_start=.01
    sc.render.film_transparent=True;sc.render.resolution_x,sc.render.resolution_y=1558,720;bg.inputs[0].default_value=(.62,.74,.9,1);bg.inputs[1].default_value=.75
    su=bpy.data.lights.new('s','SUN');su.energy=2.4;su.angle=.03;su.color=(1,.9,.74);x=bpy.data.objects.new('s',su);sc.collection.objects.link(x);x.rotation_euler=Vector((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler()
else:
    A={'front':(-22,0),'back':(152,0),'flat':(0,0),'side':(-68,0)}[mode][0];o.rotation_euler=(0,0,math.radians(A));o.location=(0,0,.19)
    cam.location=(0,-6.4,.35);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cd.lens=66;sc.render.resolution_x,sc.render.resolution_y=900,960
    bg.inputs[0].default_value=(.03,.034,.036,1);light((-2.6,-4,3.6),300,1.6,(1,.9,.76));light((3.6,-2.5,.4),70,2,(.7,.8,1));light((1.2,3.2,3),190,1.6,(1,.82,.62))
sc.render.filepath=W+mode+'.png';bpy.ops.render.render(write_still=True)
