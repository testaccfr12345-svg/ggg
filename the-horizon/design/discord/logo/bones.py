# server logo: the icon built from sharpened bones tied with rope on dark leather. bones.py <A|B> <px> <samples> <out.png> [threads]   A = icon alone, B = with a tooth necklace
import bpy,sys,json,math,random,numpy as np
from mathutils import Vector,Matrix
V,PX,SPP,OUT=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4]; PH='/tmp/claude-0/s/616169558719/scratchpad/ph/tex/'; rnd=random.Random(4)
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
MW,MY=(.92,.325) if V=='A' else (.90,.205); FAT=1.46
P=json.load(open('/home/user/ggg/the-horizon/design/discord/logo/mountain.json')); at=lambda x,y: Vector(((x-.5)*MW*10,(.5-MY-y*MW)*10,0)); U=MW*10
def nt(name): m=bpy.data.materials.new(name); m.use_nodes=True; return m,m.node_tree,m.node_tree.nodes['Principled BSDF']
def ramp(t,src,stops):
    r=t.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position,e[0].color=stops[0][0],(*stops[0][1],1); e[1].position,e[1].color=stops[-1][0],(*stops[-1][1],1)
    for p,c in stops[1:-1]: q=e.new(p); q.color=(*c,1)
    t.links.new(src,r.inputs[0]); return r.outputs[0]
def mul(t,a,b,mode='MULTIPLY',f=1.):
    x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode; x.inputs[0].default_value=f
    for i,v in((6,a),(7,b)):
        if isinstance(v,tuple): x.inputs[i].default_value=(*v,1)
        else: t.links.new(v,x.inputs[i])
    return x.outputs[2]
def noise(t,scale,det,coord,space='Object'):
    c=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=coord; n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=det; t.links.new(c.outputs[space],mp.inputs[0]); t.links.new(mp.outputs[0],n.inputs[0]); return n.outputs[0]
def bump(t,b,src,st,dist,prev=None):
    u=t.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=st; u.inputs['Distance'].default_value=dist; t.links.new(src,u.inputs['Height'])
    if prev: t.links.new(prev,u.inputs['Normal'])
    t.links.new(u.outputs[0],b.inputs['Normal']); return u.outputs[0]
bone,t,b=nt('bone'); fine=noise(t,3.2,9,(.55,5.5,5.5)); big=noise(t,1.1,4,(1,1.6,1.6)); g=t.nodes.new('ShaderNodeNewGeometry')
c1=ramp(t,fine,((.28,(.40,.27,.15)),(.40,(.90,.82,.66)),(.62,(.97,.94,.86)))); c2=ramp(t,big,((.28,(.88,.79,.64)),(.55,(1,1,1)))); cav=ramp(t,g.outputs['Pointiness'],((.44,(.34,.20,.10)),(.50,(1,1,1)),(.56,(1.,1.,.98)))); t.links.new(mul(t,mul(t,c1,c2),cav),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.46; b.inputs['Subsurface Weight'].default_value=.10; b.inputs['Subsurface Radius'].default_value=(.2,.12,.06); b.inputs['Subsurface Scale'].default_value=.12; bump(t,b,fine,.35,.05)
rope_m,t,b=nt('rope'); f=noise(t,9,6,(1,1,1)); t.links.new(ramp(t,f,((.3,(.16,.085,.035)),(.7,(.50,.31,.145)))),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.85; bump(t,b,f,.5,.02)
lea,t,b=nt('leather')
def tex(n,nc): i=bpy.data.images.load(PH+'brown_leather_%s.jpg'%n); i.colorspace_settings.name='Non-Color' if nc else 'sRGB'; q=t.nodes.new('ShaderNodeTexImage'); q.image=i; c=t.nodes.new('ShaderNodeTexCoord'); m=t.nodes.new('ShaderNodeMapping'); m.inputs['Scale'].default_value=(.17,.17,.17); t.links.new(c.outputs['Object'],m.inputs[0]); t.links.new(m.outputs[0],q.inputs[0]); return q.outputs[0]
wear=ramp(t,noise(t,.45,6,(1,1,1)),((.30,(.45,.40,.36)),(.70,(1.15,1.05,.95)))); t.links.new(mul(t,mul(t,tex('diff',False),(.40,.22,.15)),wear),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.62; b.inputs['Specular IOR Level'].default_value=.28; w=t.nodes.new('ShaderNodeNormalMap'); w.inputs[0].default_value=1.3; t.links.new(tex('nor',True),w.inputs[1]); bump(t,b,noise(t,1.1,5,(1,1,1)),.25,.25,w.outputs[0])
# ---- shapes
def meshobj(name,vs,fs,mat,M=None):
    me=bpy.data.meshes.new(name); me.from_pydata(vs,[],fs); me.materials.append(mat); me.shade_smooth(); o=bpy.data.objects.new(name,me); s.collection.objects.link(o)
    if M: o.matrix_world=M
    return o
def tube(path,rad,n=12,vs=None,fs=None):
    vs=[] if vs is None else vs; fs=[] if fs is None else fs; path=[Vector(p) for p in path]; N=len(path); up=Vector((0,0,1)); k0=len(vs)
    d0=(path[1]-path[0]).normalized(); up=up if abs(d0.dot(up))<.9 else Vector((1,0,0)); x=(up-d0*up.dot(d0)).normalized()
    for i,p in enumerate(path):
        d=(path[min(i+1,N-1)]-path[max(i-1,0)]).normalized(); x=(x-d*x.dot(d)).normalized(); y=d.cross(x); r=rad[i] if hasattr(rad,'__len__') else rad
        vs+=[tuple(p+(x*math.cos(a)+y*math.sin(a))*r) for a in (2*math.pi*k/n for k in range(n))]
    for i in range(N-1): fs+=[(k0+i*n+k,k0+i*n+(k+1)%n,k0+(i+1)*n+(k+1)%n,k0+(i+1)*n+k) for k in range(n)]
    fs+=[tuple(range(k0+n-1,k0-1,-1)),tuple(range(k0+(N-1)*n,k0+N*n))]; return vs,fs
def bonepiece(p0,p1,R,z0,z1,bend=0.,tip=.10,both=False,seed=0):
    """a long bone: knuckles at the thick end, sharpened to a point at the other"""
    a=at(*p0)+Vector((0,0,z0)); c=at(*p1)+Vector((0,0,z1)); L=(c-a).length; X=(c-a).normalized(); Y=Vector((0,0,1)).cross(X).normalized(); Z=X.cross(Y); M=Matrix((X,Y,Z)).transposed().to_4x4(); M.translation=a; N=46; pts=[];rad=[]
    for i in range(N):
        u=i/(N-1); pts.append((u*L,bend*L*math.sin(math.pi*u),0)); r=R*(1.02-.20*math.exp(-((u-.17)/.10)**2)); r*=1 if both else max(tip,(1-u**1.7)**.80); rad.append(r)
    vs,fs=tube(pts,rad,20); parts=[meshobj('b',vs,fs,bone)]
    ends=[(0,-1)]+([(L,1)] if both else [])
    for x_,sg in ends:
        for sy in(-1,1): bpy.ops.mesh.primitive_uv_sphere_add(segments=28,ring_count=18,radius=1,location=(x_+sg*R*.18,sy*R*.66,0)); q=bpy.context.object; q.scale=(R*.98,R*.80,R*1.02); parts.append(q)
    bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in parts]; bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); bpy.ops.object.join(); o=parts[0]; o.data.materials.clear(); o.data.materials.append(bone)
    m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=.022; m.use_smooth_shade=True; m=o.modifiers.new('s','SMOOTH'); m.factor=.6; m.iterations=9
    tx=bpy.data.textures.new('d','CLOUDS'); tx.noise_scale=.42; tx.noise_depth=3; m=o.modifiers.new('d','DISPLACE'); m.texture=tx; m.strength=.085; m.mid_level=.5; e=bpy.data.objects.new('e',None); e.location=(seed*3.1,seed*1.7,0); s.collection.objects.link(e); m.texture_coords='OBJECT'; m.texture_coords_object=e
    o.matrix_world=M; return o
RV=[];RF=[]
def rope(path,r):
    """three twisted strands along a path"""
    p=[Vector(q) for q in path]; q=[p[0]]
    for a,c in zip(p,p[1:]): k=max(1,int((c-a).length/.045)); q+=[a+(c-a)*i/k for i in range(1,k+1)]
    q=[q[0]]+[(q[i-1]+q[i]*2+q[i+1])/4 for i in range(1,len(q)-1)]+[q[-1]]; d=(q[1]-q[0]).normalized(); x=Vector((0,0,1)); x=x if abs(d.dot(x))<.9 else Vector((1,0,0)); x=(x-d*x.dot(d)).normalized(); S_=[[],[],[]]; L=0
    for i,c in enumerate(q):
        d=(q[min(i+1,len(q)-1)]-q[max(i-1,0)]).normalized(); x=(x-d*x.dot(d)).normalized(); y=d.cross(x); L+=(c-q[i-1]).length if i else 0
        for k in range(3): a=L/(r*5.2)*math.pi*2+k*2.094; S_[k].append(c+(x*math.cos(a)+y*math.sin(a))*r*.52)
    for k in range(3): tube(S_[k],r*.60,8,RV,RF)
def lash(c,ang,A,H,z,loops,gap,r,phase=0.):
    a=Vector((math.cos(ang),math.sin(ang),0)); b_=Vector((-a.y,a.x,0)); pa=[]; N=int(loops*40); pw=lambda v: math.copysign(abs(v)**.72,v)
    for i in range(N+1): th=phase+2*math.pi*loops*i/N; pa.append(c+a*A*pw(math.cos(th))+b_*((i/N-.5)*gap*loops+rnd.uniform(-.006,.006))+Vector((0,0,z+H*pw(math.sin(th)))))
    rope(pa,r)

def carved(a0,a1,b0,b1,z0,z1,seed,over=0.):
    """one carved bone between two edges of the icon (a = outer edge, b = inner edge), round on top, sharp where the edges meet"""
    a0,a1,b0,b1=[at(*q) for q in(a0,a1,b0,b1)]; N=90; n=30; vs=[];fs=[]; L=((a1+b1)/2-(a0+b0)/2); X=L.normalized(); Y=Vector((-X.y,X.x,0)); M=Matrix((X,Y,Vector((0,0,1)))).transposed().to_4x4(); M.translation=(a0+b0)/2; Mi=M.inverted(); off=Vector((seed*7.3,seed*3.1,0))
    from mathutils import noise as mn
    for i in range(N+1):
        u=i/N*(1+over); a=a0.lerp(a1,u); b=b0.lerp(b1,u); c=(a+b)/2; h=(a-b)/2*FAT; wd=abs(h.dot(Y)); wd=max(wd,.003); h=h if h.length>.003 else Y*.003; z=z0+(z1-z0)*min(1,u); w=1+.07*mn.noise(Vector((u*9,seed,0)))
        for k in range(n):
            t=2*math.pi*k/n; cs,sn=math.cos(t),math.sin(t); q=c+h*math.copysign(abs(cs)**.80,cs)*w+Vector((0,0,z+wd*1.05*math.copysign(abs(sn)**.80,sn))); q+=Vector((0,0,1))*min(1,wd*8)*(.030*mn.noise(q*2.6+off)+.016*mn.noise(q*8+off)); vs.append(tuple(Mi@q))
    for i in range(N): fs+=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for k in range(n)]
    fs+=[tuple(range(n-1,-1,-1)),tuple(range(N*n,(N+1)*n))]; o=meshobj('bone',vs,fs,bone,M); me=o.data; me.polygons[-1].use_smooth=me.polygons[-2].use_smooth=False; m=o.modifiers.new('e','EDGE_SPLIT'); m.split_angle=math.radians(60)
    m=o.modifiers.new('b','BEVEL'); m.width=.035; m.segments=3; m.limit_method='WEIGHT'; o.modifiers.move(1,0)
    tip=(a1-b1).length<.05; w_=me.attributes.new('bevel_weight_edge','FLOAT','EDGE')      # only the thick ends get a soft edge, the tips stay sharp
    for e in me.edges: i,j=e.vertices; w_.data[e.index].value=1. if (i<n and j<n) or (not tip and i>=N*n and j>=N*n) else 0.
    return o
def band(e0,e1,f0,f1,u,z,loops,r,wide=1.13):
    """rope around a carved bone at u"""
    a=at(*e0).lerp(at(*e1),u); b=at(*f0).lerp(at(*f1),u); X=(((at(*e1)+at(*f1))-(at(*e0)+at(*f0)))/2).normalized(); Y=Vector((-X.y,X.x,0)); A=abs(((a-b)/2).dot(Y))*FAT; c=(a+b)/2; lash(c,math.atan2(Y.y,Y.x),A*wide+r*.5,A*1.05+r*.6,z,loops,r*1.9,r); return c,A,X,Y
r=.0066*U; ZM,ZS=.35,.28
carved(P[3],P[11],P[10],P[11],ZM,.08,1); carved(P[3],P[9],P[10],P[9],ZM,.08,2)
carved(P[1],P[0],P[13],P[0],ZS,.07,3); carved(P[5],P[6],P[7],P[6],ZS,.07,4)
carved(P[1],P[2],P[13],P[12],ZS,ZS-.05,5,.10); carved(P[5],P[4],P[7],P[8],ZS,ZS-.05,6,.10)
for e,f,g_ in((P[11],1,0),(P[9],-1,0)):
    c1,A1,X1,Y1=band(P[3],e,P[10],e,.20,ZM-.03,3.5,r)
for e0,e,f0 in((P[1],P[0],P[13]),(P[5],P[6],P[7])): band(e0,e,f0,e,.15,ZS-.01,3.5,r*.92)
for e in(P[11],P[9]): band(P[3],e,P[10],e,.665,ZM-.13,3.5,r*.92,1.5)      # where the small bones meet the big ones
l0,l1=[at(*P[3]).lerp(at(*e),.20)*.5+at(*P[10]).lerp(at(*e),.20)*.5 for e in(P[11],P[9])]
for k in(-1,0,1): rope([l0+Vector((-.02,k*r*1.9,ZM+.22)),(l0+l1)/2+Vector((0,k*r*1.9-.02,ZM+.16)),l1+Vector((.02,k*r*1.9,ZM+.22))],r)      # the band across the top
def end(a,pts,r_): rope([a]+[a+Vector(q) for q in pts],r_)
c=(l0+l1)/2; end(c+Vector((-.05,-r*2,ZM)),((-.08,-.22,-.10),(-.18,-.50,-.24),(-.13,-.80,-.26),(-.25,-1.02,-.27)),r*.85); end(c+Vector((.07,-r*2,ZM)),((.05,-.20,-.10),(.17,-.42,-.24),(.24,-.66,-.26),(.19,-.86,-.27)),r*.85)
sL=((P[1][0]+P[13][0])/2,(P[1][1]+P[13][1])/2); sR=((P[5][0]+P[7][0])/2,(P[5][1]+P[7][1])/2); R2=.022*U; pi=math.pi
if V=='B':                                                  # tooth necklace under the mountain
    a0,a1=at(*P[0]),at(*P[6]); q0,q1=a0+(at(*sL)-a0)*.16,a1+(at(*sR)-a1)*.16; W=[]
    for i in range(81): u=i/80; W.append(Vector((q0.x+(q1.x-q0.x)*u,q0.y-1.75*(1-abs(2*u-1)**2.15),.10)))
    rope(W,r*.80)
    for q,sg in((q0,1),(q1,-1)): d=(at(*(sL if sg>0 else sR))-(a0 if sg>0 else a1)).normalized(); lash(q,math.atan2(d.y,d.x)+pi/2,R2*.50,R2*.50,R2*.50,3,r*1.8,r*.8)
    for k in range(7):
        u=(k+1.35)/8.7; i=int(u*80); p=W[i]; d=(W[i+1]-W[i-1]).normalized(); dn=Vector((d.y,-d.x,0)); dn=(dn+Vector((0,-1.2,0))).normalized(); K=1-abs(2*u-1); L=1.0+1.0*K; w_=.235+.15*K; sd=1 if u<.5 else -1
        pts=[];rad=[]
        for j in range(26): v=j/25; pts.append(p-dn*.16+dn*L*v+Vector((dn.y,-dn.x,0))*(-sd*.16*L*v*v)+Vector((0,0,.15-.05*v))); rad.append(max(.012,w_*(1-v**1.55)**.85*(.72+.28*math.sin(min(1,v*4)*pi/2))))
        vs,fs=tube(pts,rad,20); o=meshobj('tooth',vs,fs,bone); lash(p+Vector((0,0,0)),math.atan2(dn.y,dn.x)+pi/2,w_*.98,w_*.98,.15,2,r*1.5,r*.62)
meshobj('rope',RV,RF,rope_m)
bpy.ops.mesh.primitive_grid_add(x_subdivisions=160,y_subdivisions=160,size=14,location=(0,0,0)); o=bpy.context.object; o.data.materials.append(lea); o.data.shade_smooth(); tx=bpy.data.textures.new('l','CLOUDS'); tx.noise_scale=2.6; m=o.modifiers.new('d','DISPLACE'); m.texture=tx; m.strength=.38; m.mid_level=.75
def area(p,e,c,size): l=bpy.data.lights.new('a','AREA'); l.energy=e; l.color=c; l.size=size; o=bpy.data.objects.new('a',l); o.location=p; o.rotation_euler=(Vector((0,-.2,0))-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o)
area((-5.2,6.8,8.0),1500,(1,.80,.56),1.6); area((7,-2,5.5),170,(.55,.70,1),4); area((0,0,13),260,(1,.92,.82),2.5)
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.42,.6,1); w.node_tree.nodes['Background'].inputs[1].default_value=.10
c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=36*34/10; o=bpy.data.objects.new('c',c); o.location=(0,0,34); s.collection.objects.link(o); s.camera=o
s.render.engine='CYCLES'; s.cycles.samples=SPP; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.render.threads_mode='FIXED'; s.render.threads=int(sys.argv[5]) if len(sys.argv)>5 else 4; s.render.resolution_x=s.render.resolution_y=PX; s.view_settings.view_transform='Standard'; s.render.image_settings.file_format='PNG'; s.render.filepath=OUT; bpy.ops.render.render(write_still=True); print('OK',flush=True)
