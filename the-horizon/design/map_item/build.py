import bpy,math,random,sys,os
import numpy as np
from mathutils import Vector,Matrix,Euler,noise as N
H=os.path.dirname(os.path.abspath(__file__))+'/';which,shot,out=sys.argv[-3:]
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
def img(n,rough=.85,bump=.0,scale=(1,1)):
    m=bpy.data.materials.new(n);m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=rough
    i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(H+n);t.links.new(i.outputs[0],b.inputs['Base Color'])
    if bump:
        u=t.nodes.new('ShaderNodeBump');u.inputs['Strength'].default_value=bump;u.inputs['Distance'].default_value=.01;t.links.new(i.outputs[0],u.inputs['Height']);t.links.new(u.outputs[0],b.inputs['Normal'])
    return m
def flat(n,c,r=.8):
    m=bpy.data.materials.new(n);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*[(x/255)**2.2 for x in c],1);b.inputs['Roughness'].default_value=r;return m
F,B,WD=img('map_front.png',.82,.12),img('map_back.png',.9,.12),img('wood.png',.75,.25);RIM=flat('rim',(150,112,72));CORD=flat('cord',(176,146,100),.95);SKIN=flat('skin',(196,142,104),.7)
def obj(n,v,f,mats,uv=None,mi=None):
    me=bpy.data.meshes.new(n);me.from_pydata(v,[],f);me.update()
    for m in mats:me.materials.append(m)
    if mi:
        for p,i in zip(me.polygons,mi):p.material_index=i
    if uv:
        l=me.uv_layers.new()
        for p in me.polygons:
            for li,vi in zip(p.loop_indices,p.vertices):l.data[li].uv=uv[vi]
    for p in me.polygons:p.use_smooth=True
    o=bpy.data.objects.new(n,me);sc.collection.objects.link(o);return o
def sheet(shape,edge,nx=30,ny=20,t=.014):
    v=[];uv=[]
    for s in(0,1):
        for j in range(ny+1):
            for i in range(nx+1):
                a,b=i/nx,j/ny;x,y=edge(a,b);p=Vector(shape(x,y));e=1e-3
                n=(Vector(shape(x+e,y))-p).cross(Vector(shape(x,y+e))-p).normalized();p=p+n*(t/2 if s==0 else -t/2);v.append(p);uv.append((x,y))
    f=[];mi=[];q=(nx+1)*(ny+1);g=lambda i,j,s=0:s*q+j*(nx+1)+i
    for j in range(ny):
        for i in range(nx):f.append((g(i,j),g(i+1,j),g(i+1,j+1),g(i,j+1)));mi.append(0);f.append((g(i,j,1),g(i,j+1,1),g(i+1,j+1,1),g(i+1,j,1)));mi.append(1)
    for i in range(nx):f+=[(g(i,0),g(i,0,1),g(i+1,0,1),g(i+1,0)),(g(i,ny),g(i+1,ny),g(i+1,ny,1),g(i,ny,1))];mi+=[2,2]
    for j in range(ny):f+=[(g(0,j),g(0,j+1),g(0,j+1,1),g(0,j,1)),(g(nx,j),g(nx,j,1),g(nx,j+1,1),g(nx,j+1))];mi+=[2,2]
    return obj('Sheet',v,f,[F,B,RIM],uv,mi)
def tube(path,r,sides=8,mat=WD,cap=True):
    v=[];f=[];uv=[];path=[Vector(p) for p in path];n=len(path)
    for k,p in enumerate(path):
        d=(path[min(k+1,n-1)]-path[max(k-1,0)]).normalized();a=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized();b=d.cross(a);rr=r(k/(n-1)) if callable(r) else r
        for s in range(sides+1):t=s/sides*6.2832;q=1+(.0 if mat!=WD else .12*N.noise(Vector((math.cos(t)*1.3,math.sin(t)*1.3,k*.7))));v.append(p+(a*math.cos(t)+b*math.sin(t))*rr*q);uv.append((k/(n-1)*1.4,s/sides))
    for k in range(n-1):
        for s in range(sides):i=k*(sides+1)+s;f.append((i,i+1,i+sides+2,i+sides+1))
    if cap:f+=[tuple(range(sides,-1,-1))[:sides+0],tuple((n-1)*(sides+1)+s for s in range(sides))]
    return obj('Tube',v,f,[mat],uv)
def loop(c,ax,r,cr=.013,n=16):
    ax=Vector(ax).normalized();a=ax.cross(Vector((0,1,.2))).normalized();b=ax.cross(a);return tube([Vector(c)+(a*math.cos(t/n*6.2832)+b*math.sin(t/n*6.2832))*r for t in range(n+1)],cr,6,CORD,False)
random.seed(4)
def rag(a,b,am=.02,sx=1,sy=1):
    n=lambda k,s:N.noise(Vector((k*9,s,0)))*am+N.noise(Vector((k*27,s,3)))*am*.45
    l=.012+max(0,am+n(b,1))*sx;r=1-.012-max(0,am+n(b,5))*sx;d=.012+max(0,am+n(a,9));u=1-.012-max(0,am+n(a,13));return l+(r-l)*a,d+(u-d)*b
W,HH=2.3,1.58
if which=='A':
    sh=lambda x,y:((x-.5)*W,-.05*math.sin(x*math.pi)*1.6+.03*math.sin(x*7+y*3)+.02*math.cos(y*6+x*4),(y-.5)*HH-.055*math.sin(x*math.pi)*(1-y*.3))
    def eg(a,b):
        x,y=rag(a,b,.018);return x,y
    sheet(sh,eg)
    for s in(-1,1):
        x=s*(W/2+.07);tube([(x+.012*math.sin(k*1.1+s),0,-.93+k*.2325) for k in range(9)],lambda q:.058+.008*math.sin(q*9+s),10)
        for k in range(7):
            z=-.64+k*.215;hx=s*(W/2-.1);p=sh(.5+hx/W,z/HH+.5);loop((x,0,z),(0,.15,1),.071,.014)
            for e in(-1,1):tube([(x-s*.02,e*.062,z),((x+hx)/2,e*.04+p[1]*.5,z+.012),(hx,e*.02+p[1],z)],.013,6,CORD)
            tube([(hx,-.022+p[1],z),(hx-s*.012,p[1],z),(hx,.022+p[1],z)],.018,6,CORD)
elif which=='B':
    legs=lambda a,b:(rag(a,b,.03,1.2))
    def eg(a,b):
        x,y=rag(a,b,.03,1.1);u,v=(x-.5)*2,(y-.5)*2
        x=.5+u/2*(1-.10*(1-abs(v)**2))*(1-.10*(abs(u*v))**3);y=.5+v/2*(1-.13*(1-abs(u)**2))*(1-.10*(abs(u*v))**3);return x,y
    def sh(x,y):
        u,v=(x-.5)*2,(y-.5)*2;c=max(0,u*.6+v*.55-.72);c2=max(0,-u*.6-v*.55-.76)
        return((x-.5)*W-c*.35,-.05*math.sin(x*math.pi)+.035*math.sin(x*8+y*2)+.03*math.cos(y*7-x*3)-c*c*2.6-c2*c2*2.4,(y-.5)*HH-c*.25+c2*.2-.03*math.sin(x*math.pi))
    sheet(sh,eg)
elif which=='D':
    L=1.5
    def sh(x,y):
        a=x*3.35*6.2832+1.0;rr=.075+.0052*a+.004*math.sin(a*2.3+y*5)*x;ez=(y-.5)*(L+.05*(1-x)*2)
        return(math.cos(a)*rr,math.sin(a)*rr,ez+.012*math.sin(a*1.7))
    sheet(sh,lambda a,b:(a,rag(a,b,.012)[1]),84,10,.011)
    me=bpy.data.objects['Sheet'].data;me.materials[0]=B;me.materials[1]=F
    for z in((.40,) if shot=='hand' else(-.40,.40)):
        for q in(-.03,0,.03):loop((0,0,z+q),(.05,0,1),.203,.014,20)
        tube([(.02,-.205,z),(.07,-.25,z-.05),(.08,-.245,z-.16),(.06,-.225,z-.24)],.012,6,CORD);tube([(-.02,-.205,z),(-.05,-.25,z-.06),(-.075,-.24,z-.13)],.012,6,CORD);tube([(-.05,-.215,z),(0,-.24,z+.012),(.05,-.215,z)],.03,6,CORD)
else:
    def sh(x,y):
        z=(y-.5)*HH*1.0
        def roll(q,s):
            r=.085+.0;a=q/r;rr=max(.03,r-.006*a);return s*(math.sin(a)*rr),-(1-math.cos(a))*rr
        d=.16
        if x<d:X,Y=roll((d-x)*W*1.35,-1);return((d-.5)*W+X,Y-.0,z)
        if x>1-d:X,Y=roll((x-1+d)*W*1.35,1);return((.5-d)*W+X,Y,z)
        q=(x-d)/(1-2*d);return((x-.5)*W,.035*math.sin(q*math.pi)+.012*math.sin(q*9+y*4)*math.sin(q*math.pi),z-.03*math.sin(q*math.pi))
    sheet(sh,lambda a,b:rag(a,b,.014),64,16,.012)
    for s in(-1,1):
        x=s*(.34*W+.012);tube([(x,-.083,-.98+k*.245) for k in range(9)],lambda q:.047,10)
        for z in(-.86,.86):
            for q in(-.02,.0,.02):loop((x,-.083,z+q),(0,0,1),.056,.012)
if shot=='hand' and which=='D':
    R=Euler((math.radians(-14),math.radians(38),math.radians(10))).to_matrix().to_4x4();T=Matrix.Translation((.80,-1.05,-.28))
    for o in list(sc.objects):o.matrix_world=T@R@Matrix.Scale(.95,4)@o.matrix_world
    bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.scale=(.5,1.9,.5);d=Vector((.16,-1.5,-.78)).normalized();o.rotation_euler=d.to_track_quat('-Y','Z').to_euler();o.location=Vector((.70,-1.12,-.50))+d*.78
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);m=o.modifiers.new('b','BEVEL');m.width=.05;m.segments=4;o.data.materials.append(SKIN)
    for p in o.data.polygons:p.use_smooth=True
    SKIN.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.50,.17,.055,1)
elif shot=='hand':
    for s in(-1,1):
        x=s*{'A':1.22,'B':1.05,'C':.795}[which];z=-.42 if which!='B' else -.5
        bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.scale=(.5,1.9,.5)
        d=Vector((s*.42,-1.5,-.95)).normalized();o.rotation_euler=d.to_track_quat('-Y','Z').to_euler();o.location=Vector((x+(s*.05 if which=='B' else 0),-.03,z-.16))+d*.80
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);b=o.modifiers.new('b','BEVEL');b.width=.05;b.segments=4;o.data.materials.append(SKIN)
        for p in o.data.polygons:p.use_smooth=True
tri=sum(len(p.vertices)-2 for o in sc.objects if o.type=='MESH' and not o.name.startswith('Cube') for p in o.data.polygons);print('TRIS',which,tri)
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True
def light(p,e,s,c,to=(0,0,0)):
    l=bpy.data.lights.new('l','AREA');l.energy=e;l.size=s;l.color=c;o=bpy.data.objects.new('l',l);sc.collection.objects.link(o);o.location=p;o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('c');cam=bpy.data.objects.new('c',cd);sc.collection.objects.link(cam);sc.camera=cam
if shot=='hand':
    w.node_tree.nodes['Background'].inputs[0].default_value=(.20,.30,.36,1);w.node_tree.nodes['Background'].inputs[1].default_value=.9;light((-3,-4,5),420,2.5,(1,.86,.68));cam.location=(0,-3.35,.55);t=Vector((0,0,-.08));cd.lens=30
    bpy.ops.mesh.primitive_plane_add(size=60,location=(0,20,-4));g=bpy.context.object;g.data.materials.append(flat('g',(86,104,58)))
else:
    w.node_tree.nodes['Background'].inputs[0].default_value=(.012,.016,.015,1);light((-3,-3.5,3.5),330,2,(1,.88,.72));light((4,-2,1),90,3,(.6,.75,1));light((1,4,3),260,2,(1,.8,.6));cam.location=(1.55,-4.3,.85);t=Vector((0,0,-.03));cd.lens=50
cam.rotation_euler=(t-cam.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES';sc.cycles.samples=40;sc.cycles.use_denoising=True;sc.render.threads_mode='FIXED';sc.render.threads=3
sc.render.resolution_x,sc.render.resolution_y=760,560;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=.25
if which=='D':
    if shot=='hand':
        sc.render.film_transparent=True;sc.render.resolution_x,sc.render.resolution_y=1240,573;bpy.data.objects['Plane'].hide_render=True
        cam.location=(0,-3.35,.45);cam.rotation_euler=(math.radians(88),0,0);cd.lens=22
    else:
        for o in list(sc.objects):
            if o.type=='MESH':o.matrix_world=Euler((0,math.radians(62),math.radians(12))).to_matrix().to_4x4()@o.matrix_world
        cam.location=(.5,-3.3,1.1);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
sc.render.filepath=out;bpy.ops.render.render(write_still=True)
