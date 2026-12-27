import bpy,bmesh,math,sys,random
sys.path.insert(0,'/tmp/claude-0/s/349205597810/scratchpad/cf')
import numpy as np
from layout import rocks,sticks
from mathutils import Vector as V,Matrix as MX,noise
random.seed(3);r=random.uniform;rad=math.radians
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
def mat(n,dark,light,scale,bump,rough,edge=None,ao=0,p0=.33,p1=.68,dist=.02,rnd=.35):
    m=bpy.data.materials.new(n);m.use_nodes=True;t=m.node_tree;N=t.nodes;L=t.links.new;b=N['Principled BSDF'];b.inputs['Roughness'].default_value=rough;b.inputs['Specular IOR Level'].default_value=.25
    c=N.new('ShaderNodeTexCoord');I=N.new('ShaderNodeObjectInfo');mu=N.new('ShaderNodeMath');mu.operation='MULTIPLY';mu.inputs[1].default_value=37;L(I.outputs['Random'],mu.inputs[0]);p=N.new('ShaderNodeMapping');p.inputs['Scale'].default_value=scale;L(c.outputs['Object'],p.inputs[0]);L(mu.outputs[0],p.inputs['Location'])
    x=N.new('ShaderNodeTexNoise');x.inputs['Scale'].default_value=1;x.inputs['Detail'].default_value=10;x.inputs['Roughness'].default_value=.68;L(p.outputs[0],x.inputs['Vector'])
    R=N.new('ShaderNodeValToRGB');e=R.color_ramp.elements;e[0].position=p0;e[1].position=p1;e[0].color=(*dark,1);e[1].color=(*light,1);L(x.outputs[0],R.inputs[0]);o=R.outputs[0]
    def mix(f,o,col,ty='MIX'):
        k=N.new('ShaderNodeMixRGB');k.blend_type=ty;L(f,k.inputs[0]);L(o,k.inputs[1]);k.inputs[2].default_value=(*col,1);return k.outputs[0]
    def ramp(s,a,b,inv=False):
        k=N.new('ShaderNodeValToRGB');k.color_ramp.elements[0].position=a;k.color_ramp.elements[1].position=b
        if inv:k.color_ramp.elements[0].color=(1,1,1,1);k.color_ramp.elements[1].color=(0,0,0,1)
        L(s,k.inputs[0]);return k.outputs[0]
    q=N.new('ShaderNodeMath');q.operation='MULTIPLY';q.inputs[1].default_value=rnd;L(I.outputs['Random'],q.inputs[0]);o=mix(q.outputs[0],o,tuple(v*.6 for v in dark))
    if edge:
        g=N.new('ShaderNodeNewGeometry');o=mix(ramp(g.outputs['Pointiness'],.505,.58),o,edge);o=mix(ramp(g.outputs['Pointiness'],.42,.49,True),o,tuple(v*.4 for v in dark))
    if ao:
        a=N.new('ShaderNodeAmbientOcclusion');a.inputs['Distance'].default_value=ao;a.samples=2;o=mix(ramp(a.outputs['AO'],.15,.8,True),o,tuple(v*.25 for v in dark))
    L(o,b.inputs['Base Color']);u=N.new('ShaderNodeBump');u.inputs['Strength'].default_value=bump;u.inputs['Distance'].default_value=dist;L(x.outputs[0],u.inputs['Height']);L(u.outputs[0],b.inputs['Normal']);return m
MR=mat('rock',(.05,.046,.044),(.2,.19,.18),(8,8,12),1,.85,(.38,.36,.34),.14)
MS=mat('stick',(.09,.05,.018),(.55,.42,.2),(46,46,2.2),1,.8,(.72,.6,.36),.08)
MD=mat('deck',(.075,.03,.011),(.36,.185,.08),(24,24,1.3),.8,.62,None,.05,.3,.72,.01,.5)
MC=mat('coal',(.012,.01,.009),(.07,.045,.03),(12,12,12),1,.95,None,.1)
C1=bpy.data.textures.new('c','CLOUDS');C1.noise_scale=.1;C1.noise_depth=6
C2=bpy.data.textures.new('v','VORONOI');C2.noise_scale=.15;C2.distance_metric='DISTANCE_SQUARED'
def link(n,d,m):
    d.materials.clear();d.materials.append(m);d.shade_smooth();o=bpy.data.objects.new(n,d);S.collection.objects.link(o);return o
def rock(n,k,m,sub,f=1.3,amp=1):
    bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1);d=bpy.data.meshes.new(n);bm.to_mesh(d);bm.free()
    v=np.empty(len(d.vertices)*3,'f');d.vertices.foreach_get('co',v);v=v.reshape(-1,3);R=np.full(len(v),1.)
    for a,b,c,o in k['pl']:
        dt=v@np.array((a,b,c))/math.sqrt(a*a+b*b+c*c);R=np.where(dt>.05,np.minimum(R,o/np.maximum(dt,.05)),R)
    v=v*R[:,None]*np.array(k['s'])*f;d.vertices.foreach_set('co',v.astype('f').ravel());o=link(n,d,m)
    o.matrix_world=MX.Translation(k['p'])@MX.Rotation(rad(k['yaw']),4,'Z')@MX.Rotation(rad(k['pitch']),4,'Y')@MX.Rotation(rad(k['roll']),4,'X')
    s=o.modifiers.new('s','SMOOTH');s.factor=.5;s.iterations=1
    for t,q in((C2,.045),(C1,.05)):
        e=o.modifiers.new('d','DISPLACE');e.texture=t;e.strength=q*amp;e.mid_level=.5;e.texture_coords='GLOBAL'
    return o
G=[rock('rock%d'%i,k,MR,5) for i,k in enumerate(rocks)]
def stick(i,k):
    w,L,t=k['w'],k['L'],k['t'];nu,ns=30,70;sd=i*7.3
    tip=[L*(1-.02-.16*abs(noise.noise((u*.55,sd,0)))*2-(.07*r(0,1) if u%2 else 0)-.12*max(0,abs(u/nu-.5)*2-.75)) for u in range(nu+1)];bot=[.05*noise.noise((u*.5,sd,9)) for u in range(nu+1)]
    vs=[];fs=[];q=(nu+1)*2
    for j in range(ns+1):
        s=j/ns
        for sg in(1,-1):
            for u in range(nu+1):
                uu=u if sg>0 else nu-u;z=bot[uu]+(tip[uu]-bot[uu])*s;x=(uu/nu-.5)*w*(1-.12*s)+.006*noise.noise((z*4,sd,1));ed=1-.45*abs(uu/nu-.5)**4*16
                y=sg*t/2*ed*(1-.75*max(0,s-.82)/.18)+.02*math.sin(z*2.5+sd)*.5-sg*.009*max(0,noise.noise((uu*.8,z*3,sd+sg)))+.004*noise.noise((uu*1.7,z*5,sd));vs.append((x,y,z))
    for j in range(ns):
        for u in range(q): fs.append((j*q+u,j*q+(u+1)%q,(j+1)*q+(u+1)%q,(j+1)*q+u))
    for j,f in((0,1),(ns,0)):
        for u in range(nu):
            a=(j*q+u,j*q+u+1,j*q+q-2-u,j*q+q-1-u);fs.append(a[::-1] if f else a)
    for _ in range(5):
        x=r(-.42,.42)*w;z=L*r(.72,.86);h=L*r(.14,.26);y=r(-.4,.4)*t;b=len(vs);e=r(.004,.009);vs+=[(x-e,y-e,z),(x+e,y-e,z),(x,y+e,z),(x+r(-.02,.02),y+r(-.02,.02),z+h)];fs+=[(b,b+1,b+3),(b+1,b+2,b+3),(b+2,b,b+3)]
    d=bpy.data.meshes.new('stick%d'%i);d.from_pydata(vs,[],fs);o=link('stick%d'%i,d,MS);d.set_sharp_from_angle(angle=rad(45))
    o.matrix_world=MX.Translation(k['a'])@MX.Rotation(rad(k['az']),4,'Z')@MX.Rotation(rad(k['ti']),4,'Y')@MX.Rotation(rad(k['roll']),4,'Z');return o
G+=[stick(i,k) for i,k in enumerate(sticks)]
for i in range(34):
    a,q=r(0,6.28),.55*math.sqrt(r(0,1));k=dict(rocks[i%len(rocks)]);k.update(p=(q*math.cos(a),q*math.sin(a),.05),s=(r(.04,.09),r(.03,.06),r(.02,.045)),yaw=r(0,360));G.append(rock('coal%d'%i,k,MC,3,1.3,.25))
bpy.ops.mesh.primitive_circle_add(vertices=48,radius=.74,fill_type='NGON',location=(0,0,.03));bpy.context.object.data.materials.append(MC)
def board(w,l,t,M):
    bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.data.transform(MX.Diagonal((w,t,l,1)));o.data.materials.append(MD);b=o.modifiers.new('b','BEVEL');b.width=.012;b.segments=2;o.matrix_world=M
Q=MX.Rotation(.22,4,'Z')
for i in range(-10,11): board(.336,8,.1,Q@MX.Translation((i*.345,0,-.05+r(-.004,.004)))@MX.Rotation(math.pi/2,4,'X')@MX.Translation((0,0,r(-.3,.3))))
for i in range(-9,10): board(.4,3.4,.08,MX.Translation((i*.41,1.75+r(-.006,.006),1.5)))
for lo,sz in(((0,0,-.12),(20,20,.02)),((0,1.83,0),(20,.02,9))):
    bpy.ops.mesh.primitive_cube_add(size=1,location=lo);bpy.context.object.scale=sz;bpy.context.object.data.materials.append(MC)
su=bpy.data.lights.new('s','SUN');su.energy=6.5;su.angle=.012;su.color=(1,.86,.68);o=bpy.data.objects.new('s',su);S.collection.objects.link(o);o.rotation_euler=V((-2.3,1.7,-2.9)).to_track_quat('-Z','Y').to_euler()
W=bpy.data.worlds.new('w');S.world=W;W.use_nodes=True;b=W.node_tree.nodes['Background'];b.inputs[0].default_value=(.55,.7,1,1);b.inputs[1].default_value=.45
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.location=(.1,-4.1,2.35);c.rotation_euler=(V((0,0,.34))-c.location).to_track_quat('-Z','Y').to_euler();c.data.sensor_fit='VERTICAL';c.data.angle=rad(27)
try:S.view_settings.look='AgX - Medium High Contrast'
except Exception as e:print('look',e)
S.render.engine='CYCLES';S.cycles.samples=int(sys.argv[1]);S.cycles.use_denoising=True;S.cycles.max_bounces=3;S.render.resolution_x=1275;S.render.resolution_y=935;S.render.filepath=sys.argv[2]
bpy.ops.render.render(write_still=True)
dg=bpy.context.evaluated_depsgraph_get();print('TRIS',sum(len(p.vertices)-2 for o in G for p in o.evaluated_get(dg).data.polygons))
bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/349205597810/scratchpad/cf/camp.blend',compress=True)
