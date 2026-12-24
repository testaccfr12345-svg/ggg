import bpy,math,random,sys,os
import numpy as np
from mathutils import Vector,Matrix,Quaternion,noise as NO
H=os.path.dirname(os.path.abspath(__file__))+'/';S='/tmp/claude-0/s/616169558719/scratchpad/cre/';mode=sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
V=[];F=[];UV=[]
def add(v,f,u):
    b=len(V);V.extend(v);UV.extend(u);F.extend([tuple(i+b for i in q) for q in f])
R4=lambda x,y,w,h:lambda a,b:((x+a*w)/1024,1-(y+(1-b)*h)/1024)
OUT,INN,CORD,BONE=R4(2,2,1020,590),R4(3,603,694,218),R4(3,833,694,188),R4(708,604,312,416)
L=1.8;TURN=2.3;R0=.105;R1=.198;nx,ny=46,7
def P(x,y,off):
    a=x*TURN*6.2832;r=R0+(R1-R0)*x+off;q=(y-.5)*2
    r*=1+.05*q*q*(1 if y>.5 else .6)+.022*math.sin(a*2+y*4)+.018*math.sin(a*3-y*7)
    lift=max(0,x-.955)/.045;r+=lift*lift*(.030+.012*math.sin(y*11))
    z=q*(L/2)*(1-.05*(1-x)*math.cos(x*9))+ .03*NO.noise(Vector((x*9,q*.6,2)))*abs(q)+.018*NO.noise(Vector((x*26,q,5)))*abs(q)**3
    return Vector((math.cos(a-1.9)*r+.012*math.sin(y*3.1),math.sin(a-1.9)*r,z))
wrap=lambda x:.3*(x/.565) if x<.565 else .3+.7*(x-.565)/.435
XS=[i/nx for i in range(nx+1)];XS=XS[:-1]+[.985,1.0];nx=len(XS)-1;t=.011
for s in(0,1):
    v=[];u=[]
    for j in range(ny+1):
        for x in XS:v.append(P(x,j/ny,t/2 if s==0 else -t/2));u.append(OUT(wrap(x),j/ny) if s==0 else INN(x,j/ny))
    f=[]
    for j in range(ny):
        for i in range(nx):
            if s==0 and XS[i]<.40 and 0<j<ny-1:continue
            if s==1 and XS[i]>.02 and 0<j<ny-1 and XS[i+1]<.93:continue
            a=j*(nx+1)+i;q=(a,a+1,a+nx+2,a+nx+1);f.append(q if s==0 else q[::-1])
    add(v,f,u)
def rim(pts,flip):
    v=[];u=[];f=[]
    for k,(x,y) in enumerate(pts):
        for q in(1,-1):v.append(P(x,y,q*t/2));u.append(INN(.1+.8*k/len(pts),.03 if q>0 else .07))
    for k in range(len(pts)-1):a=2*k;q=(a,a+1,a+3,a+2);f.append(q[::-1] if flip else q)
    add(v,f,u)
rim([(x,0) for x in XS],False);rim([(x,1) for x in XS],True);rim([(1,j/ny) for j in range(ny+1)],False)
def surf(x):return P(.9+0*x,.5,0)
def band(z,n=20,loops=3,cr=.0165):
    prof=[]
    for l in range(loops):
        for k in range(4):
            a=math.pi*(k+.5)/4;prof.append(((l-(loops-1)/2)*cr*1.85-math.cos(a)*cr,math.sin(a)*cr*1.15))
    prof=[(prof[0][0]-cr*.1,-.012)]+prof+[(prof[-1][0]+cr*.1,-.012)];v=[];u=[];f=[];m=len(prof)
    for s in range(n+1):
        a=s/n*6.2832;x=.565+.435*(((a+1.9)/6.2832)%1);p=P(min(x,.95),z/L+.5,t/2);d=Vector((p.x,p.y,0));e=d.normalized();q=d.length
        sk=.02*math.sin(a+z*3)
        for k,(dz,dr) in enumerate(prof):v.append(e*(q-.002+dr)+Vector((0,0,z+dz+sk)));u.append(CORD(s/n*.98,(k/(m-1))*.98))
    for s in range(n):
        for k in range(m-1):a=s*m+k;f.append((a,a+m,a+m+1,a+1))
    add(v,f,u)
def tube(path,r,n=6,reg=CORD,rep=.5,cap=True):
    path=[Vector(p) for p in path];v=[];u=[];f=[];m=len(path)
    for k,p in enumerate(path):
        d=(path[min(k+1,m-1)]-path[max(k-1,0)]).normalized();a=d.cross(Vector((.3,.2,1)) if abs(d.z)<.9 else Vector((1,0,0))).normalized();b=d.cross(a);rr=r(k/(m-1)) if callable(r) else r
        for s in range(n+1):q=s/n*6.2832;v.append(p+(a*math.cos(q)+b*math.sin(q))*rr);u.append(reg(k/(m-1)*rep if reg is CORD else s/n,s/n*.5 if reg is CORD else k/(m-1)))
    for k in range(m-1):
        for s in range(n):i=k*(n+1)+s;f.append((i,i+n+1,i+n+2,i+1)[::-1])
    if cap:f+=[tuple(range(n)),tuple((m-1)*(n+1)+s for s in range(n))[::-1]]
    add(v,f,u)
Z=.36
for z in(-Z,Z):band(z)
fy=-(R1+.03)
# bone pin through both cords, front
tube([(.055+.006*math.sin(k*.9),fy-.016-.012*math.sin(k/9*math.pi),-.56+k*.127) for k in range(10)],lambda q:.027*(1-.80*q**2.2)*(1+.65*max(0,1-q*7)),7,BONE)
for z,s in((Z,1),(-Z,-1)):
    c=Vector((.05,fy-.018,z))
    tube([c+Vector((-.075,.012,-.028*s)),c+Vector((-.02,-.026,-.012)),c+Vector((.03,-.026,.014)),c+Vector((.085,.014,.03*s))],.021,6)
    tube([c+Vector((-.075,.012,.030)),c+Vector((0,-.036,.004)),c+Vector((.08,.012,-.030))],.019,6)
c=Vector((.05,fy-.018,Z))
tube([c+Vector((.05,-.012,-.01)),c+Vector((.105,.0,-.07)),c+Vector((.125,.012,-.16)),c+Vector((.118,.016,-.25))],lambda q:.0125+.006*(q>.95),5)
tube([c+Vector((-.03,-.02,-.01)),c+Vector((-.085,-.012,-.06)),c+Vector((-.10,.0,-.13)),c+Vector((-.112,.006,-.19))],lambda q:.0125+.006*(q>.95),5)
# tooth on the long end
c2=c+Vector((.117,.012,-.25));tube([c2+Vector((0,0,.012)),c2+Vector((0,-.004,-.03)),c2+Vector((-.004,-.008,-.085)),c2+Vector((-.018,-.012,-.135)),c2+Vector((-.036,-.012,-.165))],lambda q:[.017,.030,.026,.015,.003][round(q*4)],6,BONE)
me=bpy.data.meshes.new('Map');me.from_pydata(V,[],F);l=me.uv_layers.new(name='UVMap')
for p in me.polygons:
    p.use_smooth=True
    for li,vi in zip(p.loop_indices,p.vertices):l.data[li].uv=UV[vi]
o=bpy.data.objects.new('Handle',me);sc.collection.objects.link(o)
import bmesh
bm=bmesh.new();bm.from_mesh(me);bmesh.ops.triangulate(bm,faces=bm.faces);bad=[f for f in bm.faces if f.calc_area()<1e-9];bmesh.ops.delete(bm,geom=bad,context='FACES');bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS');bm.to_mesh(me);print('TRIS',len(me.polygons),'dim',[round(x,3) for x in o.dimensions])
def tex(m,n,cs='sRGB'):
    i=m.node_tree.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(H+n);i.image.colorspace_settings.name=cs;return i
m=bpy.data.materials.new('Map');m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];ci=tex(m,'base.png' if mode=='bake' else 'MapColor.png');nt.links.new(ci.outputs[0],b.inputs['Base Color'])
nm=nt.nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.8;nt.links.new(tex(m,'MapNormal.png','Non-Color').outputs[0],nm.inputs['Color']);nt.links.new(nm.outputs[0],b.inputs['Normal']);nt.links.new(tex(m,'MapRoughness.png','Non-Color').outputs[0],b.inputs['Roughness']);me.materials.append(m)
sc.render.engine='CYCLES';sc.render.threads_mode='FIXED';sc.render.threads=4;w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;bg=w.node_tree.nodes['Background']
if mode=='bake':
    im=bpy.data.images.new('ao',1024,1024);n=nt.nodes.new('ShaderNodeTexImage');n.image=im;nt.nodes.active=n;w.light_settings.distance=.16;sc.cycles.samples=48;bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.bake(type='AO',margin=6);im.filepath_raw=S+'ao.png';im.file_format='PNG';im.save()
    from PIL import Image,ImageFilter
    a=np.asarray(Image.open(S+'ao.png').convert('L').filter(ImageFilter.GaussianBlur(1.2)),np.float32)/255;c=np.asarray(Image.open(H+'base.png'),np.float32);k=(.34+.66*np.clip(a*1.12,0,1))[...,None];Image.fromarray(np.clip(c*k*np.array([1,.985,.96])*1.06,0,255).astype(np.uint8)).save(H+'MapColor.png')
    bpy.ops.export_scene.fbx(filepath=H+'Map.fbx',use_selection=True,object_types={'MESH'},global_scale=1,apply_unit_scale=True,mesh_smooth_type='FACE',path_mode='STRIP');sys.exit()
def light(p,e,s,c,to=(0,0,0)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=s;q.color=c;x=bpy.data.objects.new('l',q);sc.collection.objects.link(x);x.location=p;x.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);sc.collection.objects.link(cam);sc.camera=cam
sc.cycles.samples=56;sc.cycles.use_denoising=True;sc.view_settings.view_transform='Standard'
if mode.startswith('hand'):
    K=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)));Q=lambda v:Matrix.Translation(v[:3])@Quaternion((v[6],*v[3:6])).to_matrix().to_4x4();T=Matrix.Translation
    X=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)));X2=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
    root=T((.05,-.01,.1));hold=root@T((-.379,.277,0));la=(.8461,0,.3186,.3171,.1891,.2215,.9026);ra=(.8375,-.2447,.4574,.4448,.231,.0206,.8651);gp=(.817,-.6849,1.1754,-.2743,.0766,-.0865,.9547)
    LA=hold@T((-1.495,-1.014,-2.405))@X@Q(la)@T((0,1.685,0));RA=hold@T((1.505,-1.014,-2.405))@X@Q(ra)@T((0,1.685,0));GR=RA@T((-1.219,-2.821,-.273))@X2@Q(gp)
    loc=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
    skin=bpy.data.materials.new('s');skin.use_nodes=True;sb=skin.node_tree.nodes['Principled BSDF'];sb.inputs['Base Color'].default_value=(.60,.255,.095,1);sb.inputs['Roughness'].default_value=.75
    for M in(LA,RA):
        bpy.ops.mesh.primitive_cube_add(size=1);a=bpy.context.object;a.scale=(.55,4.4,.55);bpy.ops.object.transform_apply(scale=True);a.matrix_world=K@M;bv=a.modifiers.new('b','BEVEL');bv.width=.045;bv.segments=3;a.data.materials.append(skin)
        for p in a.data.polygons:p.use_smooth=True
    up=float(os.environ.get('UP','.36'));sp=float(os.environ.get('SPIN','200'));o.matrix_world=K@GR@T((-.02,up,0))@Matrix.Rotation(math.radians(sp),4,'Y')@loc
    print('grip',[round(x,2) for x in GR.translation],'RA end',[round(x,2) for x in (RA@Vector((0,-2.2,0)))])
    cam.location=(0,0,0);cam.rotation_euler=(math.radians(90),0,0);cd.sensor_fit='VERTICAL';cd.angle=math.radians(70);cd.clip_start=.01
    sc.render.film_transparent=True;sc.render.resolution_x,sc.render.resolution_y=1558,720;bg.inputs[0].default_value=(.62,.74,.9,1);bg.inputs[1].default_value=.55
    su=bpy.data.lights.new('s','SUN');su.energy=2.6;su.angle=.03;su.color=(1,.9,.74);x=bpy.data.objects.new('s',su);sc.collection.objects.link(x);x.rotation_euler=Vector((.55,.65,-.9)).to_track_quat('-Z','Y').to_euler()
else:
    v={'front':((.25,-4.2,.25),(math.radians(0),math.radians(58),math.radians(6))),'back':((-.2,-4.2,.5),(0,math.radians(-52),math.radians(170)))  ,'end':((1.9,-2.3,1.5),(0,math.radians(62),0))}[mode]
    o.rotation_euler=v[1];cam.location=v[0];cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cd.lens=70;sc.render.resolution_x,sc.render.resolution_y=900,620
    bg.inputs[0].default_value=(.02,.026,.028,1);light((-2.4,-3,3.2),170,1.6,(1,.9,.76));light((3.4,-1.5,.6),45,2,(.6,.76,1));light((.6,3.2,2.6),150,1.6,(1,.82,.62))
sc.render.filepath=S+'mm_'+mode+'.png';bpy.ops.render.render(write_still=True)
