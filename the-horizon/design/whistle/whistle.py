# caveman bone whistle: python whistle.py <work dir> build | studio | hand
import bpy,bmesh,math,sys,os
from mathutils import Vector,Matrix,noise as NO
W=sys.argv[1].rstrip('/')+'/';mode=sys.argv[2];S=1.18;pi=math.pi;TEX=1024
def ss(x,a,b):x=min(1,max(0,(x-a)/(b-a)));return x*x*(3-2*x)
def lin(r,g,b):return tuple(((c/255+.055)/1.055)**2.4 if c>10 else c/3294.6 for c in(r,g,b))+(1,)
def axis(z):return Vector((0,.035*math.cos(z*pi)-.0,z))
def radius(z):return .083+.010*math.cos(z*7)+.012*ss(z,.1,.5)
def body(z,a):
    k=ss(-z,.18,.5);r=radius(z);c,s=math.cos(a),math.sin(a);r*=(1-.05*k)*(1+(.05+.12*k)*abs(c)**2-.05*k)+.0;r*=1+.045*NO.noise(Vector((c*1.3,s*1.3,z*5)))
    return axis(z)+Vector((c*r,s*r,.020*NO.noise(Vector((c*2.2,s*2.2,9)))*ss(-z,.46,.5)))
def mesh(name,v,f,uv=None):
    me=bpy.data.meshes.new(name);me.from_pydata([tuple(p) for p in v],[],f);o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o)
    if uv:
        l=me.uv_layers.new(name='aux')
        for p in me.polygons:
            for li,q in zip(p.loop_indices,uv[p.index]):l.data[li].uv=q
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(me);bm.free();return o
def lathe(name,zs,fn,n,caps=True):
    v=[fn(z,i/n*2*pi) for z in zs for i in range(n)];f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(zs)-1) for i in range(n)]
    if caps:f+=[tuple(range(n))[::-1],tuple((len(zs)-1)*n+i for i in range(n))]
    return mesh(name,v,f)
def prism(name,pts,x0,x1):
    n=len(pts);v=[Vector((x0,)+p) for p in pts]+[Vector((x1,)+p) for p in pts];return mesh(name,v,[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)])
def tube(name,path,r,n,closed=False):
    m=len(path);v=[];pa=None;L=[0]
    for k,p in enumerate(path):
        d=(path[(k+1)%m if closed else min(k+1,m-1)]-path[k-1 if closed else max(k-1,0)]).normalized()
        a=(pa-d*pa.dot(d)).normalized() if pa else d.cross(Vector((.3,.2,1)) if abs(d.z)<.8 else Vector((1,.2,0))).normalized();pa=a;b=d.cross(a)
        if k:L.append(L[-1]+(p-path[k-1]).length)
        rr=r[k] if isinstance(r,list) else r;v+=[p+(a*math.cos(i/n*2*pi)+b*math.sin(i/n*2*pi))*rr for i in range(n)]
    f=[];u=[]
    for k in range(m if closed else m-1):
        for i in range(n):
            q=(k+1)%m;f.append((k*n+i,k*n+(i+1)%n,q*n+(i+1)%n,q*n+i));l1=L[k+1] if k+1<m else L[k]+.04;u.append([(i/n,L[k]),((i+1)/n,L[k]),((i+1)/n,l1),(i/n,l1)])
    if not closed:
        for e in(0,m-1):f.append(tuple(e*n+i for i in range(n)));u.append([(0,L[e])]*n)
    return mesh(name,v,f,u)
def cut(o,c,op='DIFFERENCE'):
    m=o.modifiers.new('b','BOOLEAN');m.operation=op;m.solver='EXACT';m.object=c;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='b');bpy.data.objects.remove(c)
class N:
    def __init__(s,name):
        m=s.m=bpy.data.materials.new(name);m.use_nodes=True;s.t=m.node_tree;s.b=s.t.nodes['Principled BSDF'];s.g=s.t.nodes.new('ShaderNodeNewGeometry');s.p=s.t.nodes.new('ShaderNodeTexCoord').outputs['Object']
    def nd(s,k,**p):
        n=s.t.nodes.new('ShaderNode'+k)
        for a,b in p.items():setattr(n,a,b)
        return n
    def put(s,i,v):
        if hasattr(v,'links') or isinstance(v,bpy.types.NodeSocket):s.t.links.new(v,i)
        else:i.default_value=v
    def ma(s,op,*a):
        n=s.nd('Math',operation=op)
        for i,v in enumerate(a):s.put(n.inputs[i],v)
        return n.outputs[0]
    def step(s,x,a,b):n=s.nd('MapRange',interpolation_type='SMOOTHSTEP');[s.put(n.inputs[i],v) for i,v in enumerate((x,a,b,0.,1.))];return n.outputs[0]
    def no(s,sc,mp=(1,1,1),d=4,ds=0):
        q=s.nd('Mapping');s.put(q.inputs['Vector'],s.p);q.inputs['Scale'].default_value=mp;n=s.nd('TexNoise');s.put(n.inputs['Vector'],q.outputs[0]);n.inputs['Scale'].default_value=sc;n.inputs['Detail'].default_value=d;n.inputs['Distortion'].default_value=ds;return n.outputs[0]
    def mix(s,f,a,b,bl='MIX'):
        n=s.nd('Mix',data_type='RGBA',blend_type=bl);s.put(n.inputs[0],f);s.put(n.inputs[6],a);s.put(n.inputs[7],b);return n.outputs[2]
    def done(s,col,h,rough,strength=.6,dist=.01,bev=.006):
        s.put(s.b.inputs['Base Color'],col);s.put(s.b.inputs['Roughness'],rough);b=s.nd('Bump');b.inputs['Strength'].default_value=strength;b.inputs['Distance'].default_value=dist;s.put(b.inputs['Height'],h);v=s.nd('Bevel',samples=4);v.inputs[0].default_value=bev;s.put(b.inputs['Normal'],v.outputs[0]);s.put(s.b.inputs['Normal'],b.outputs[0]);s.col=col;return s.m
BANDS=(-.015,.005,.135,.155);ZIG=.070
def bone():
    s=N('Bone');q=s.nd('SeparateXYZ');s.put(q.inputs[0],s.p);x,y,z=q.outputs;big=s.no(4,(1,1,.5));st=s.no(9,(3,3,.32),5,.4);por=s.no(26,(2.4,2.4,.30),3);fine=s.no(60)
    c=s.mix(s.step(big,.32,.70),lin(196,168,122),lin(229,210,172));c=s.mix(s.ma('MULTIPLY',s.step(st,.50,.72),.55),c,lin(166,130,84));pm=s.step(por,.60,.70);c=s.mix(s.ma('MULTIPLY',pm,.60),c,lin(92,66,40))
    end=s.ma('MAXIMUM',s.step(z,-.33,-.47),s.ma('MULTIPLY',s.step(z,.40,.51),.75));c=s.mix(s.ma('MULTIPLY',end,s.ma('ADD',.34,s.ma('MULTIPLY',s.step(fine,.42,.62),.32))),c,lin(118,82,46))
    an=s.ma('ARCTAN2',s.ma('SUBTRACT',y,.035),x);wob=s.ma('MULTIPLY',s.ma('SUBTRACT',s.no(7),.5),.012);zz=s.ma('ADD',z,wob);g=None
    lines=[s.ma('ABSOLUTE',s.ma('SUBTRACT',zz,b)) for b in BANDS];tri=s.ma('SUBTRACT',s.ma('PINGPONG',s.ma('ADD',an,10.),pi/9),pi/18);lines.append(s.ma('MULTIPLY',s.ma('ABSOLUTE',s.ma('SUBTRACT',s.ma('SUBTRACT',zz,ZIG),s.ma('MULTIPLY',tri,.215))),.62))
    for l in lines:k=s.ma('SUBTRACT',1.,s.step(l,.0022,.0062));g=k if g is None else s.ma('MAXIMUM',g,k)
    front=s.ma('SUBTRACT',1.,0.);c=s.mix(s.ma('MULTIPLY',g,.93),c,lin(58,31,18))
    h=s.ma('ADD',s.ma('MULTIPLY',st,.25),s.ma('SUBTRACT',s.ma('MULTIPLY',fine,.10),s.ma('ADD',s.ma('MULTIPLY',pm,.22),s.ma('MULTIPLY',g,1.1))));return s,s.done(c,h,s.ma('ADD',.50,s.ma('MULTIPLY',st,.25)),.8,.010)
def inner():
    s=N('Inner');f=s.no(22,(1,1,.4));return s,s.done(s.mix(s.step(f,.35,.7),lin(46,29,18),lin(98,68,42)),f,.85)
def plug():
    s=N('Plug');f=s.no(10,(4,4,.5),4,.5);return s,s.done(s.mix(s.step(f,.35,.68),lin(74,46,26),lin(132,88,52)),f,.75)
def cordm(name,a,b):
    s=N(name);u=s.nd('UVMap',uv_map='aux');q=s.nd('SeparateXYZ');s.put(q.inputs[0],u.outputs[0]);t=s.ma('PINGPONG',s.ma('ADD',s.ma('MULTIPLY',q.outputs[1],13.),s.ma('MULTIPLY',q.outputs[0],1.)),.5);t=s.ma('MULTIPLY',t,2.);f=s.no(45);k=s.step(t,.02,.45)
    c=s.mix(f,a,b);c=s.mix(s.ma('MULTIPLY',s.ma('SUBTRACT',1.,k),.72),c,lin(34,20,12));return s,s.done(c,s.ma('ADD',k,s.ma('MULTIPLY',f,.25)),.85,.9,.012,.002)
def build():
    zs=[-.5,-.46,-.41,-.35,-.29,-.23,-.18,-.14,-.07,0,.07,.14,.21,.28,.35,.42,.47,.5];b=lathe('Whistle',zs,body,24);BM=bone();IM=inner();b.data.materials.append(BM[1]);b.data.materials.append(IM[1])
    def dark(c):
        c.data.materials.append(BM[1]);c.data.materials.append(IM[1])
        for p in c.data.polygons:p.material_index=1
        return c
    br=.058;cut(b,dark(lathe('bore',[-.56,-.4,-.22,-.1,.02,.14,.26,.38,.55],lambda z,a:axis(z)+Vector((math.cos(a)*br,math.sin(a)*br,0)),16)))
    top=.315;f=axis(top).y-radius(top);c=prism('window',[(f-.30,top),(f+.045,top),(f+.045,top-.045),(f-.005,top-.165),(f-.30,top-.80)],-.058,.058);c.data.materials.append(BM[1]);c.data.materials.append(IM[1]);cut(b,c)
    a=axis(.5).y;c=prism('beak',[(a+.030,.56),(a+.030,.505),(a+.125,.31),(a+.4,.31),(a+.4,.56)],-.3,.3);c.data.materials.append(BM[1]);c.data.materials.append(IM[1]);cut(b,c)
    for z in(-.075,):c=lathe('hole',[-1,1],lambda t,q:Vector((math.cos(q)*.024,axis(z).y-.08+t*.06,z+math.sin(q)*.024)),12);cut(b,dark(c))
    P=plug();pr=br*.985;v=[];n=16
    for z in(top+.003,.492):
        for i in range(n):q=i/n*2*pi;v.append(axis(z)+Vector((math.cos(q)*pr,max(math.sin(q)*pr,-br+.026),0)))
    p=mesh('plug',v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n)),tuple(range(n,2*n))]);p.data.materials.append(P[1]);a2=axis(.5).y;c=prism('beak2',[(a2+.028,.56),(a2+.028,.503),(a2+.123,.308),(a2+.4,.308),(a2+.4,.56)],-.3,.3);c.data.materials.append(P[1]);cut(p,c)
    CM=cordm('Cord',lin(110,72,42),lin(150,104,64));cr=.0165;T=5;pts=[];z0=-.300;K=14
    for i in range(T*K+1):
        q=i/K*2*pi+pi*.5;z=z0+i/K*cr*1.93;r=radius(z)*(1+.02)+cr*.72;w=body(z,q)-axis(z);pts.append(axis(z)+w.normalized()*(w.length+cr*.70))
    e=(pts[0]-axis(pts[0].z)).normalized();e2=(pts[-1]-axis(pts[-1].z)).normalized();pts=[pts[0]-e*.05+Vector((.035,0,0))]+pts+[pts[-1]-e2*.012+Vector((-.03,0,-.012)),pts[-1]-e2*.05+Vector((-.055,0,-.02))];w=tube('wrap',pts,cr,7);w.data.materials.append(CM[1])
    y0=axis(z0).y;J=Vector((radius(z0)*1.08+.034,y0,z0+.085));X=lambda px,out,dz:J+Vector((out,px,dz));lp=[]
    for i in range(28):q=i/28*2*pi;d=(1-math.cos(q))/2;lp.append(X(.100*math.sin(q)*(.6+.4*d)+.012*math.sin(2*q),-.004+.115*(1-(1-d)**3)+.008*math.sin(q*2),-.27*d))
    l=tube('loop',lp,.0135,7,True);kn=[X(.034*math.sin(t*2*pi),.004+.021*math.cos(t*2*pi),(t-1)*.030) for t in(i/9 for i in range(19))];k=tube('knot',kn,.0155,7)
    R=N('Bead');f=R.no(16,(1,1,1.5));R.done(R.mix(R.step(f,.35,.7),lin(112,40,24),lin(168,74,44)),f,.6);lo=lp[14]+Vector((0,0,-.022));bd=lathe('bead',[-1,-.8,-.35,.35,.8,1],lambda t,q:lo+Vector((math.cos(q)*(.018+.022*math.sqrt(max(0,1-t*t*.86))),math.sin(q)*(.018+.022*math.sqrt(max(0,1-t*t*.86))),t*.034)),10);bd.data.materials.append(R.m)
    FL=.30;v=[];f=[];u=[];n=12
    def fe(t,w):
        b=.052*math.sin(pi*min(1,t*1.02)**.62)**.8*(1 if w>0 else .72) if t<1 else .004;h=b*w+.045*t*t;g=.020*math.sin(t*2.6)+.012*abs(w);return lo+Vector((g*.55-h*.83,h*.55+g*.83,-.030-FL*t-.030*abs(w)*(1-t*.2)))
    for i in range(n+1):
        t=.10+.90*i/n;v+=[fe(t,-1),fe(t,0)+Vector((-.0022,-.0033,0)),fe(t,1)]
        if 0<i<n and i in(4,7,9):v[-1 if i!=7 else -3]=fe(t-.03,(1 if i!=7 else -1)*.62)
    for i in range(n):
        for j in(0,1):f.append((i*3+j,i*3+j+1,i*3+j+4,i*3+j+3));u.append([(j*.5,i/n),(j*.5+.5,i/n),(j*.5+.5,(i+1)/n),(j*.5,(i+1)/n)])
    m=len(v);v+=[p+Vector((.0025,.0037,0)) for p in v];g=[tuple(q+m for q in p)[::-1] for p in f];f2=f+g;u2=u+[p[::-1] for p in u];ft=mesh('feather',v,f2,u2)
    me=ft.data;bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.faces.ensure_lookup_table();mid=sum((x.calc_center_median() for x in bm.faces),Vector())/len(bm.faces)
    for q in bm.faces:
        if (q.normal.x*.55+q.normal.y*.83>0)!=(q.verts[0].index>=m):q.normal_flip()
    bm.to_mesh(me);bm.free();FM=N('Feather');uu=FM.nd('UVMap',uv_map='aux');q=FM.nd('SeparateXYZ');FM.put(q.inputs[0],uu.outputs[0]);sd=FM.ma('ABSOLUTE',FM.ma('SUBTRACT',q.outputs[0],.5));bar=FM.ma('PINGPONG',FM.ma('ADD',FM.ma('MULTIPLY',FM.ma('ADD',q.outputs[1],FM.ma('MULTIPLY',sd,.22)),5.2),FM.ma('MULTIPLY',FM.no(20),.35)),.5)
    c=FM.mix(FM.step(bar,.20,.27),lin(74,46,28),lin(206,184,146));c=FM.mix(FM.step(q.outputs[1],.80,.90),c,lin(46,28,18));brb=FM.ma('PINGPONG',FM.ma('MULTIPLY',FM.ma('SUBTRACT',q.outputs[1],FM.ma('MULTIPLY',sd,.30)),34.),.5);c=FM.mix(FM.ma('MULTIPLY',FM.step(brb,.30,.0),.35),c,lin(40,26,18));c=FM.mix(FM.step(sd,.045,.02),c,lin(222,206,172));ft.data.materials.append(FM.done(c,brb,.8,.5,.004,.0005))
    qs=[fe(t,0)+Vector((.0011,.0017,0)) for t in(0,.12,.3,.55,.8)];qs[0]=lo+Vector((0,0,.01));ql=tube('quill',qs,[.0085,.0075,.006,.0045,.002],5);QM=N('Quill');ql.data.materials.append(QM.done(lin(214,196,160),QM.no(20),.5))
    for o_ in(l,k):o_.data.materials.append(CM[1])
    for o_ in(l,k,bd,ft,ql):at=o_.data.attributes.new('hang','INT','POINT');at.data.foreach_set('value',[1]*len(o_.data.vertices))
    global HANG;HANG=J*S
    obs=[b,p,w,l,k,bd,ft,ql]
    for o in bpy.context.scene.objects:o.select_set(o in obs)
    bpy.context.view_layer.objects.active=b;bpy.ops.object.join();me=b.data;l=me.uv_layers.new(name='UVMap');me.uv_layers.active=l;l.active_render=True
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4);bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-4);bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]);[setattr(f,'smooth',True) for f in bm.faces]
    for ed in bm.edges:ed.smooth=not(len(ed.link_faces)==2 and ed.calc_face_angle(0)>math.radians(48))
    bm.to_mesh(me);bm.free();bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004,area_weight=.3);bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.average_islands_scale();bpy.ops.uv.pack_islands(margin=.004,rotate=True);bpy.ops.object.mode_set(mode='OBJECT')
    print('TRIS',sum(len(p.vertices)-2 for p in me.polygons),'size',[round(d*S,3) for d in b.dimensions]);sc=bpy.context.scene;sc.cycles.samples=8;im={}
    def bake(n,t,data=True,**k):
        i=bpy.data.images.new(n,TEX,TEX,alpha=False);i.colorspace_settings.name='Non-Color' if data else 'sRGB';im[n]=i
        for m in me.materials:x=m.node_tree.nodes.new('ShaderNodeTexImage');x.image=i;m.node_tree.nodes.active=x
        bpy.ops.object.bake(type=t,margin=6,**k);i.filepath_raw=W+n+'.png';i.file_format='PNG';i.save()
    bake('WhistleNormal','NORMAL');bake('WhistleRoughness','ROUGHNESS');bake('base','DIFFUSE',False,pass_filter={'COLOR'});sc.world.light_settings.distance=.10;sc.cycles.samples=20;bake('ao','AO')
    import numpy as np;from PIL import Image,ImageFilter;c=np.asarray(Image.open(W+'base.png').convert('RGB'),np.float32);a=np.asarray(Image.open(W+'ao.png').convert('L').filter(ImageFilter.GaussianBlur(1)),np.float32)/255
    Image.fromarray(np.clip(c*(.42+.58*np.clip(a*1.15,0,1))[...,None],0,255).astype(np.uint8)).save(W+'WhistleColor.png');me.materials.clear();me.uv_layers.remove(me.uv_layers['aux']);me.transform(Matrix.Scale(S,4));b['J']=tuple(HANG);b.name='Handle';me.name='Handle'
    bpy.ops.export_scene.fbx(filepath=W+'Whistle.fbx',use_selection=True,object_types={'MESH'},apply_unit_scale=True,apply_scale_options='FBX_SCALE_UNITS',mesh_smooth_type='FACE',path_mode='STRIP');bpy.ops.wm.save_as_mainfile(filepath=W+'whistle.blend')
def look(o):
    m=bpy.data.materials.new('T');m.use_nodes=True;t=m.node_tree;b=t.nodes['Principled BSDF'];o.data.materials.clear();o.data.materials.append(m)
    def tx(n,cs):i=t.nodes.new('ShaderNodeTexImage');i.image=bpy.data.images.load(W+n);i.image.colorspace_settings.name=cs;return i.outputs[0]
    t.links.new(tx('WhistleColor.png','sRGB'),b.inputs['Base Color']);t.links.new(tx('WhistleRoughness.png','Non-Color'),b.inputs['Roughness']);n=t.nodes.new('ShaderNodeNormalMap');t.links.new(tx('WhistleNormal.png','Non-Color'),n.inputs['Color']);t.links.new(n.outputs[0],b.inputs['Normal'])
def light(p,e,s,c,to=(0,0,0)):
    q=bpy.data.lights.new('l','AREA');q.energy=e;q.size=s;q.color=c;x=bpy.data.objects.new('l',q);bpy.context.scene.collection.objects.link(x);x.location=p;x.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler()
def shot(w,h,name,clear=False):
    sc=bpy.context.scene;sc.cycles.samples=int(os.environ.get('SPP','32'));sc.cycles.use_denoising=True;sc.view_settings.view_transform='Standard';sc.render.film_transparent=clear;sc.render.resolution_x,sc.render.resolution_y=w,h;sc.render.filepath=W+name+'.png';bpy.ops.render.render(write_still=True)
def cam(p,t,**k):
    c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);bpy.context.scene.collection.objects.link(o);bpy.context.scene.camera=o;o.location=p;o.rotation_euler=(Vector(t)-Vector(p)).to_track_quat('-Z','Y').to_euler();c.clip_start=.01
    for a,b in k.items():setattr(c,a,b)
if mode=='build':bpy.ops.wm.read_factory_settings(use_empty=True)
else:bpy.ops.wm.open_mainfile(filepath=W+'whistle.blend')
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.render.threads_mode='FIXED';sc.render.threads=4
if not sc.world:sc.world=bpy.data.worlds.new('w')
sc.world.use_nodes=True;bg=sc.world.node_tree.nodes.get('Background') or sc.world.node_tree.nodes.new('ShaderNodeBackground')
if mode=='build':build()
else:
    o=bpy.data.objects['Handle'];look(o)
if mode=='studio':
    bg.inputs[0].default_value=(.018,.022,.021,1);p=o.copy();sc.collection.objects.link(p);o.location=(-.62,0,.08);o.rotation_euler=(0,math.radians(-13),math.radians(-24));p.location=(.62,0,.08);p.rotation_euler=(0,math.radians(13),math.radians(148))
    light((-2.4,-3.4,3.2),190,1.1,(1,.88,.70));light((3.2,-2.2,.2),34,2,(.70,.82,1));light((.6,3,2.6),150,1.4,(1,.82,.62));cam((0,-5.4,.30),(.06,0,-.13),lens=79);shot(1400,1000,'studio')
if mode=='hand':
    bg.inputs[0].default_value=(.34,.31,.29,1);tip=Vector((.60,1.95,-.60));back=Vector((1.42,.05,-1.62));d=(tip-back).normalized();side=d.cross(Vector((0,0,1))).normalized();up=side.cross(d);R=Matrix((side,d,up)).transposed().to_4x4()
    bpy.ops.mesh.primitive_cube_add(size=1);h=bpy.context.object;h.scale=(.7,4.4,.7);bpy.ops.object.transform_apply(scale=True);h.matrix_world=Matrix.Translation(tip-d*2.2)@R;b=h.modifiers.new('b','BEVEL');b.width=.06;b.segments=4;m=bpy.data.materials.new('s');m.use_nodes=True;q=m.node_tree.nodes['Principled BSDF'];q.inputs['Base Color'].default_value=lin(255,204,153);q.inputs['Roughness'].default_value=.8;h.data.materials.append(m)
    for f in h.data.polygons:f.use_smooth=True
    wz=(Vector((0,0,1))-side*.30-d*.22).normalized();yy=(Vector((-.30,-1,0)));yy=(yy-wz*yy.dot(wz)).normalized();RW=Matrix((yy.cross(wz),yy,wz)).transposed();pos=tip-d*.25-side*.13+up*.35+wz*.33*S;me=o.data;hg=me.attributes['hang'];J=Vector(o['J']);jw=pos+RW@J;out=(-side*1.0-d*.15);out.z=0;out.normalize();RH=Matrix((out,Vector((0,0,1)).cross(out),Vector((0,0,1)))).transposed()
    for i,q in enumerate(me.vertices):q.co=(jw+RH@(q.co-J)) if hg.data[i].value else (pos+RW@q.co)
    me.update()
    u=bpy.data.lights.new('s','SUN');u.energy=2.5;u.angle=.04;u.color=(1,.90,.76);x=bpy.data.objects.new('s',u);sc.collection.objects.link(x);x.rotation_euler=Vector((.45,.75,-.7)).to_track_quat('-Z','Y').to_euler();cam((0,0,0),(0,1,0),sensor_fit='VERTICAL');sc.camera.data.angle=math.radians(70);shot(1792,828,'hand',True)
