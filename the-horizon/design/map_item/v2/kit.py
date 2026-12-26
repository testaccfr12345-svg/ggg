import bpy,bmesh,math,random,sys,os
import numpy as np
from mathutils import Vector,Matrix,Quaternion,noise as NO
from mathutils.geometry import delaunay_2d_cdt
W=sys.argv[-2]+'/';mode=sys.argv[-1];OUT=Vector((0,-1,0));N3=lambda *a:NO.noise(Vector(a))
def reg(x,y,w,h):return lambda a,b:((x+1+a*(w-2))/1024,1-(y+1+b*(h-2))/1024)
class Mesh:
    def __init__(s,cord,wood):s.V=[];s.F=[];s.U=[];s.weld=[];s.CORD=cord;s.WOOD=wood
    def add(s,v,f,u):b=len(s.V);s.V.extend([Vector(p) for p in v]);s.U.extend(u);s.F.extend([tuple(i+b for i in q) for q in f])
    def fix(s,v,f,want):
        a,b,c=[Vector(v[i]) for i in f[:3]];return tuple(f) if (b-a).cross(c-a).dot(want)>0 else tuple(f)[::-1]
    def tube(s,path,r,n,rg,rep=1.15,flat=1,cap=None,capuv=(.5,.03),wob=0,along=None):
        path=[Vector(p) for p in path];m=len(path);v=[];u=[];L=0;pa=None
        for k,p in enumerate(path):
            d=(path[min(k+1,m-1)]-path[max(k-1,0)]).normalized()
            if pa is None:a=d.cross(Vector((.2,1,.1)) if abs(d.y)<.8 else Vector((1,0,.1))).normalized()
            else:a=(pa-d*pa.dot(d)).normalized()
            pa=a;b=d.cross(a);rr=r[k] if isinstance(r,(list,tuple)) else r
            if k:L+=(p-path[k-1]).length
            for i in range(n+1):
                q=i/n*6.2832;j=1+wob*N3(math.cos(q)*1.2,math.sin(q)*1.2,p.z*2.3+p.x*5);v.append(p+(a*math.cos(q)+b*math.sin(q)*flat)*rr*j);u.append((i/n,L*rep if along is None else along[k]))
        w0=len(s.V)
        for k in range(m-1):
            A=v[k*(n+1):(k+2)*(n+1)];Q=u[k*(n+1):(k+2)*(n+1)];lo,hi=Q[0][1],Q[-1][1];st=lo if along else (lo%max(1e-6,1-(hi-lo)) if hi-lo<1 else 0)
            s.add(A,[(i,i+n+1,i+n+2,i+1)[::-1] for i in range(n)],[rg(x,y-lo+st) for x,y in Q])
        s.weld.append((w0,len(s.V)))
        for e in ((0,m-1) if cap=='both' else (m-1,) if cap=='end' else ()):
            c=[v[e*(n+1)+i] for i in range(n)];cc=sum(c,Vector())/n;dd=(path[e]-path[1 if e==0 else m-2]).normalized();cv=[cc+dd*.35*(r[e] if isinstance(r,(list,tuple)) else r)]+c
            s.add(cv,[s.fix(cv,(0,1+i,1+(i+1)%n),dd) for i in range(n)],[rg(*capuv)]+[rg(capuv[0]+.3*math.cos(i/n*6.28),capuv[1]+.02*math.sin(i/n*6.28)) for i in range(n)])
    def build(s,name,tex):
        me=bpy.data.meshes.new(name);me.from_pydata([tuple(p) for p in s.V],[],s.F);l=me.uv_layers.new(name='UVMap')
        if hasattr(s,'part'):
            s.names=sorted(set(s.part));at=me.attributes.new('part','INT','POINT');at.data.foreach_set('value',[s.names.index(x) for x in s.part])
        for p in me.polygons:
            p.use_smooth=True
            for li,vi in zip(p.loop_indices,p.vertices):l.data[li].uv=s.U[vi]
        o=bpy.data.objects.new('Handle',me);bpy.context.scene.collection.objects.link(o);bm=bmesh.new();bm.from_mesh(me);bm.verts.ensure_lookup_table();wv=[bm.verts[i] for a,b in s.weld for i in range(a,b)];bmesh.ops.remove_doubles(bm,verts=wv,dist=1e-5);bmesh.ops.triangulate(bm,faces=bm.faces);bmesh.ops.delete(bm,geom=[q for q in bm.faces if q.calc_area()<1e-9],context='FACES');bmesh.ops.delete(bm,geom=[q for q in bm.verts if not q.link_faces],context='VERTS');bm.to_mesh(me);bm.free()
        print('TRIS',name,len(me.polygons),'size',[round(x,3) for x in o.dimensions]);m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF']
        def t(n,cs):i=nt.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(W+n);i.image.colorspace_settings.name=cs;return i.outputs[0]
        col=os.environ.get('COL') if name=='Open' else None;nt.links.new(t(name+('_base' if mode=='bake' else 'Color')+'.png' if not col else col,'sRGB'),b.inputs['Base Color']);nm=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(t(name+'Normal.png','Non-Color'),nm.inputs['Color']);nt.links.new(nm.outputs[0],b.inputs['Normal']);nt.links.new(t(name+'Roughness.png','Non-Color'),b.inputs['Roughness']);b.inputs['Specular IOR Level'].default_value=.3;m.use_backface_culling=True;me.materials.append(m);s.nt=nt;return o
def start():bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.render.threads_mode='FIXED';sc.render.threads=4;wd=bpy.data.worlds.new('w');sc.world=wd;wd.use_nodes=True;return sc
def bake(sc,o,nt,name,areas,dist=.12):
    from PIL import Image,ImageFilter
    im=bpy.data.images.new('ao',2048,2048);n=nt.nodes.new('ShaderNodeTexImage');n.image=im;nt.nodes.active=n;sc.world.light_settings.distance=dist;sc.cycles.samples=24;bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.bake(type='AO',margin=8);im.filepath_raw=W+name+'_ao.png';im.file_format='PNG';im.save()
    a=np.asarray(Image.open(W+name+'_ao.png').convert('L').filter(ImageFilter.GaussianBlur(2.2)),np.float32)/255;c=np.asarray(Image.open(W+name+'_base.png'),np.float32);k=np.ones((2048,2048),np.float32)
    for x,y,x2,y2,lo in [[2*q for q in A[:4]]+[A[4]] for A in areas]:k[y:y2,x:x2]=lo+(1-lo)*np.clip(a[y:y2,x:x2]*1.22,0,1)
    np.save(W+name+'_k.npy',k);Image.fromarray(np.clip(c*k[...,None],0,255).astype(np.uint8)).save(W+name+'Color.png');bpy.ops.export_scene.fbx(filepath=W+'Map'+name+'.fbx',use_selection=True,object_types={'MESH'},global_scale=1,apply_unit_scale=True,mesh_smooth_type='FACE',path_mode='STRIP')
def light(p,e,s,c,to=(0,0,0)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=s;q.color=c;x=bpy.data.objects.new('l',q);bpy.context.scene.collection.objects.link(x);x.location=p;x.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
def camera(sc):
    cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);sc.collection.objects.link(cam);sc.camera=cam;sc.cycles.samples=int(os.environ.get('SPP','20'));sc.cycles.use_denoising=True;sc.view_settings.view_transform='Standard';return cam,cd
def studio(sc,o,name,rot,w=900,h=960,dist=6.4,z=.19):
    cam,cd=camera(sc);o.rotation_euler=rot;o.location=(0,0,z);cam.location=(0,-dist,.35);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cd.lens=66;sc.render.resolution_x,sc.render.resolution_y=w,h
    bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.03,.034,.036,1);light((-2.6,-4,3.6),300,1.6,(1,.9,.76));light((3.6,-2.5,.4),70,2,(.7,.8,1));light((1.2,3.2,3),190,1.6,(1,.82,.62));sc.render.filepath=W+name+'.png';bpy.ops.render.render(write_still=True)
def first(sc,name):
    cam,cd=camera(sc);cam.rotation_euler=(math.radians(90),0,0);cd.sensor_fit='VERTICAL';cd.angle=math.radians(70);cd.clip_start=.01;sc.render.film_transparent=True;sc.render.resolution_x,sc.render.resolution_y=1558,720;bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.62,.74,.9,1);bg.inputs[1].default_value=.75
    su=bpy.data.lights.new('s','SUN');su.energy=2.4;su.angle=.03;su.color=(1,.9,.74);x=bpy.data.objects.new('s',su);sc.collection.objects.link(x);x.rotation_euler=Vector((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();sc.render.filepath=W+name+'.png';bpy.ops.render.render(write_still=True)
def skin():
    m=bpy.data.materials.new('s');m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(.60,.33,.21,1);b.inputs['Roughness'].default_value=.75;return m
def arm(M,m):
    bpy.ops.mesh.primitive_cube_add(size=1);a=bpy.context.object;a.scale=(.55,4.4,.55);bpy.ops.object.transform_apply(scale=True);a.matrix_world=M;b=a.modifiers.new('b','BEVEL');b.width=.045;b.segments=3;a.data.materials.append(m)
    for p in a.data.polygons:p.use_smooth=True
TOPZ,LOWZ=1.25,-1.62
def stickpath(sg,x,y):
    zs=[LOWZ,LOWZ+.05]+[LOWZ+.05+(TOPZ-LOWZ-.12)*k/8 for k in range(1,9)]+[TOPZ]
    p=[Vector((x(z)+.030*math.sin(z*2.3+sg*1.3)+.012*math.sin(z*5.1+sg),y(z)+.022*math.sin(z*2.7+sg),z)) for z in zs]
    r=[(.076-.016*(z-LOWZ)/(TOPZ-LOWZ)+.006*math.sin(z*4+sg*2)) for z in zs];r[0]*=.70;r[-1]*=.62;kn=6 if sg<0 else 4;r[kn]*=1.15;return p,r,kn
def stick(M,sg,p,r,kn,sides=8):
    M.tube(p,r,sides,M.WOOD,cap='both',wob=.13,along=[1-(q.z-LOWZ)/(TOPZ-LOWZ)*.98-.01 for q in p])
    if kn is None:return
    c=p[kn];t=1-(c.z-LOWZ)/(TOPZ-LOWZ)
    q=lambda *a:c+Vector(a);M.tube([q(sg*.03,-.02,-.02),q(sg*.082,-.05,.035),q(sg*.108,-.064,.072)],[.038,.031,.024],6,M.WOOD,cap='end',along=[t,t+.02,t+.045])
def onpath(p,z):
    for a,b in zip(p,p[1:]):
        if a.z<=z<=b.z:return a.lerp(b,(z-a.z)/max(1e-6,b.z-a.z))
    return p[0].copy() if z<p[0].z else p[-1].copy()
def sleeve(M,p,z,hh,r=.086,nn=9):
    c0,c1=onpath(p,z+hh/2),onpath(p,z-hh/2);v=[];u=[];f=[]
    for j,(c,q) in enumerate(((c0+Vector((0,0,.006)),r*.7),(c0,r*.98),(c1,r),(c1-Vector((0,0,.006)),r*.72))):
        for s in range(nn+1):a=s/nn*6.2832;v.append(c+Vector((math.cos(a)*q,math.sin(a)*q,0)));u.append(M.CORD(.02+.96*[.0,.08,.92,1][j],s/nn*.9))
    for j in range(3):
        for s in range(nn):a=j*(nn+1)+s;q=(s+.5)/nn*6.2832;f.append(M.fix(v,(a,a+1,a+nn+2,a+nn+1),Vector((math.cos(q),math.sin(q),[1,0,-1][j]))))
    M.add(v,f,u)
def charm(M,c,BONE,L=.30):
    q=lambda *a:c+Vector(a);M.tube([q(0,0,0),q(-.012,-.01,-L*.35),q(.004,-.012,-L*.7),q(0,-.012,-L)],.0115,4,M.CORD)
    for z,r in((-L*.62,.030),(-L*.80,.025)):M.tube([q(0,-.011,z+.028),q(0,-.011,z+.012),q(0,-.011,z-.012),q(0,-.011,z-.028)],[.013,r,r,.013],6,M.WOOD if r>.027 else BONE,along=[.2,.21,.22,.23])
    M.tube([q(0,-.012,-L+.012),q(0,-.014,-L-.03),q(-.004,-.018,-L-.085),q(-.020,-.022,-L-.14),q(-.040,-.022,-L-.175)],[.017,.031,.027,.016,.003],6,BONE,along=[.02,.2,.5,.8,.98])
