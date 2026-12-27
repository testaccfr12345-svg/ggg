import bpy,bmesh,random,math,sys
from mathutils import Vector as V,noise
from mathutils.geometry import intersect_point_line as ipl
random.seed(4);r=random.uniform;K=.001564
X=lambda p:(p-828)*K
Z=lambda p:(955-p)*K
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
def mat(n,dark,light,scale,bump,rough,edge=None,ao=0,det=8):
    m=bpy.data.materials.new(n);m.use_nodes=True;t=m.node_tree;N=t.nodes;L=t.links.new;b=N['Principled BSDF'];b.inputs['Roughness'].default_value=rough
    c=N.new('ShaderNodeTexCoord');p=N.new('ShaderNodeMapping');p.inputs['Scale'].default_value=scale;x=N.new('ShaderNodeTexNoise');x.inputs['Scale'].default_value=1;x.inputs['Detail'].default_value=det;x.inputs['Roughness'].default_value=.65
    L(c.outputs['Object'],p.inputs[0]);L(p.outputs[0],x.inputs['Vector']);R=N.new('ShaderNodeValToRGB');R.color_ramp.elements[0].position=.33;R.color_ramp.elements[1].position=.68;R.color_ramp.elements[0].color=(*dark,1);R.color_ramp.elements[1].color=(*light,1);L(x.outputs[0],R.inputs[0]);o=R.outputs[0]
    def mix(f,o,col):
        k=N.new('ShaderNodeMixRGB');L(f,k.inputs[0]);L(o,k.inputs[1]);k.inputs[2].default_value=(*col,1);return k.outputs[0]
    if edge:
        g=N.new('ShaderNodeNewGeometry');e=N.new('ShaderNodeValToRGB');e.color_ramp.elements[0].position=.51;e.color_ramp.elements[1].position=.6;L(g.outputs['Pointiness'],e.inputs[0]);o=mix(e.outputs[0],o,edge)
    if ao:
        a=N.new('ShaderNodeAmbientOcclusion');a.inputs['Distance'].default_value=ao;a.samples=6;e=N.new('ShaderNodeValToRGB');e.color_ramp.elements[0].position=.25;e.color_ramp.elements[1].position=.8;e.color_ramp.elements[0].color=(1,1,1,1);e.color_ramp.elements[1].color=(0,0,0,1);L(a.outputs['AO'],e.inputs[0]);o=mix(e.outputs[0],o,tuple(v*.25 for v in dark))
    L(o,b.inputs['Base Color']);u=N.new('ShaderNodeBump');u.inputs['Strength'].default_value=bump;u.inputs['Distance'].default_value=.01;L(x.outputs[0],u.inputs['Height']);L(u.outputs[0],b.inputs['Normal']);return m
MS=mat('stone',(.075,.09,.115),(.2,.225,.265),(9,9,14),.55,.55,(.36,.39,.43),.05)
MW=mat('wood',(.05,.018,.005),(.42,.19,.055),(34,34,2.6),1,.7,None,.03)
MH=mat('hide',(.17,.12,.075),(.4,.32,.215),(16,16,30),.45,.72,None,.03)
G=[]
def add(n,vs,fs,m):
    d=bpy.data.meshes.new(n);d.from_pydata(vs,[],fs);d.materials.append(m);d.shade_smooth();o=bpy.data.objects.new(n,d);S.collection.objects.link(o);G.append(o);return o
def tube(n,R,m,closed):
    k=len(R[0]);q=len(R);vs=[v for a in R for v in a];fs=[(i*k+j,i*k+(j+1)%k,((i+1)%q)*k+(j+1)%k,((i+1)%q)*k+j) for i in range(q if closed else q-1) for j in range(k)]
    if not closed: fs+=[tuple(range(k))[::-1],tuple(range((q-1)*k,q*k))]
    return add(n,vs,fs,m)
H=[(957,842,14),(950,846,36),(938,846,50),(910,850,58),(885,850,55),(860,843,48),(800,838,41),(650,833,42),(500,828,41),(400,828,43),(130,828,37),(80,832,34),(64,832,28),(59,832,12)]
R=[]
for y in range(957,58,-4):
    i=next(i for i in range(len(H)-1) if H[i][0]>=y>=H[i+1][0]);a,b=H[i],H[i+1];t=(a[0]-y)/(a[0]-b[0]);t=t*t*(3-2*t);x=a[1]+(b[1]-a[1])*t;q=(a[2]+(b[2]-a[2])*t)*K;end=max(0,1-min(abs(y-920)/60,abs(y-70)/25));l=[]
    for j in range(72):
        c,s=math.cos(j*math.pi/36),math.sin(j*math.pi/36);z=Z(y);rr=q*(1+.10*noise.noise((c*1.3,s*1.3,z*5))+.16*end*noise.noise((c*2.5,s*2.5,z*16)))-.0075*max(0,noise.noise((c*7,s*7,z*4)))**.6*1.2;l.append((X(x)+rr*c,rr*s,z+.012*end*noise.noise((c*4,s*4,3))))
    R.append(l)
tube('handle',R,MW,False)
B=[(885,112),(780,97),(735,85),(704,60),(690,42),(680,25),(640,35),(605,70),(588,98),(575,120),(562,180),(566,240),(584,270),(595,290),(630,325),(663,348),(685,315),(725,295),(770,280),(885,250)]
P=[]
for i in range(len(B)):
    a,b=B[i],B[(i+1)%len(B)];n=max(1,int(math.dist(a,b)/13)) if 3<i<15 else 1
    P+=[V((X(a[0]+(b[0]-a[0])*k/n+(r(-5,5) if k else 0)),Z(a[1]+(b[1]-a[1])*k/n+(r(-5,5) if k else 0)),0)) for k in range(n)]
def chips(n,a,g): return [(V((r(-.45,.12),r(.9,1.5),s*.05)),r(-a,a),r(-g,g),r(-g,g)) for _ in range(n) for s in(1,-1)]
C1,C2=chips(26,.006,.10),chips(150,.0022,.09)
def chip(x,z,s):
    o=0
    for C in(C1,C2):
        w=V((x+.02*noise.noise((x*14,z*14,s)),z+.02*noise.noise((x*14,z*14,s+7)),s*.05));b=min(C,key=lambda c:(c[0]-w).length_squared);o+=b[1]+b[2]*(x-b[0].x)+b[3]*(z-b[0].y)
    return o
n=len(P);h=add('head',[(p.x,-.06,p.y) for p in P]+[(p.x,.06,p.y) for p in P],[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],MS)
bm=bmesh.new();bm.from_mesh(h.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);bm.to_mesh(h.data);bm.free()
M=h.modifiers.new('r','REMESH');M.mode='VOXEL';M.voxel_size=.0065
d=bpy.data.meshes.new_from_object(h.evaluated_get(bpy.context.evaluated_depsgraph_get()));h.modifiers.clear();h.data=d;d.materials.clear();d.materials.append(MS);d.shade_smooth()
E=[(P[i],P[(i+1)%n]) for i in range(n-1)]
for v in d.vertices:
    x,y,z=v.co;p=V((x,z,0));D=9
    for a,b in E:
        q,t=ipl(p,a,b);D=min(D,(p-(q if 0<=t<=1 else a if t<0 else b)).length)
    s=1 if y>0 else -1;T=min(.056,.007+.34*D-.35*D*D);v.co.y=y/.06*(T+min(1,D*22)*chip(x,z,s))
bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=5,radius=1)
for v in bm.verts:
    c=v.co.copy();l=(abs(c.x)**2.6+abs(c.y)**2.6+abs(c.z)**2.6)**(-1/2.6);c=c*l;x,z=X(906)+c.x*.084,Z(180)+c.z*.115;k=1+9*chip(x-.3,z,1 if c.y>0 else -1);v.co=(X(906)+c.x*.084*k,c.y*.07*k,Z(180)+c.z*.115*k)
d=bpy.data.meshes.new('poll');bm.to_mesh(d);d.materials.append(MS);d.shade_smooth();o=bpy.data.objects.new('poll',d);S.collection.objects.link(o);G.append(o)
def strap(i,pt,w,th):
    q=88;c=[V(pt(k*2*math.pi/q)) for k in range(q)];R=[]
    for k in range(q):
        T=(c[(k+1)%q]-c[k-1]).normalized();O=V((c[k].x-ox,c[k].y,0)).normalized();O=(O-T*O.dot(T)).normalized();W=T.cross(O);a=k*2*math.pi/q;ww=w*(1+.22*noise.noise((math.cos(a)*1.5,math.sin(a)*1.5,i*3.1)));l=[]
        for j in range(14):
            u=j*2*math.pi/14;cu,su=math.cos(u),math.sin(u);l.append(c[k]+W*ww*math.copysign(abs(cu)**.7,cu)+O*th*(math.copysign(abs(su)**.6,su)+.25*math.sin(cu*4+i)))
        R.append(l)
    tube('strap%d'%i,R,MH,True)
i=0
def ring(y,x,rad,w,tl):
    global i,ox;i+=1;ox=X(x);a,b,s=r(-tl,tl),r(-tl,tl),i*2.7;q=rad*K+r(.003,.0095);zz=Z(y);cx=ox
    strap(i,lambda t:(cx+(q+.003*noise.noise((math.cos(t),math.sin(t),s)))*math.cos(t),(q+.003*noise.noise((math.cos(t),math.sin(t),s)))*math.sin(t),zz+a*math.cos(t)+b*math.sin(t)+.012*noise.noise((math.cos(t)*1.2,math.sin(t)*1.2,s+5))),w,.0055)
for y in range(286,400,13): ring(y,828,43,r(.012,.018),.014)
for y in range(536,772,14): ring(y,833,42,r(.013,.02),.016)
ring(106,829,38,.0165,.006)
for s,o in((1,0),(-1,.007)): i+=1;ox=X(829);strap(i,lambda t:(ox+(.076+o*.5)*math.cos(t),(.074+o)*math.sin(t),Z(187)+s*.118*math.cos(t)),.0165,.006)
def grp(x,z,rz,ry,copy):
    e=bpy.data.objects.new('e',None);S.collection.objects.link(e);e.rotation_mode='ZYX' if 0 else 'XYZ';e.location=(x,0,z);e.rotation_euler=(0,ry,0);f=bpy.data.objects.new('f',None);S.collection.objects.link(f);f.parent=e;f.rotation_euler=(0,0,rz)
    for o in list(G):
        if copy: o=o.copy();S.collection.objects.link(o)
        o.parent=f;o.location=(0,0,-.7)
bpy.ops.object.select_all(action='DESELECT')
for o in G:o.select_set(True)
bpy.ops.export_scene.gltf(filepath='b1/axe_blender.glb',use_selection=True)
grp(.36,-.06,math.pi-.12,.24,True);grp(-.28,.05,.1,-.03,False)
def area(l,e,c,z):
    a=bpy.data.lights.new('l','AREA');a.energy=e;a.color=c;a.size=z;o=bpy.data.objects.new('l',a);S.collection.objects.link(o);o.location=l;o.rotation_euler=(V((0,0,0))-V(l)).to_track_quat('-Z','Y').to_euler()
area((-2.2,-2.2,2.4),150,(1,.93,.84),.8);area((2.6,1.6,1.4),120,(.6,.76,1),1);area((-2.8,1.5,.3),50,(.7,.82,1),1);area((1.5,-3.5,-.6),28,(.8,.88,1),2.5)
W=bpy.data.worlds.new('w');S.world=W;W.use_nodes=True;W.node_tree.nodes['Background'].inputs[0].default_value=(.012,.017,.022,1)
c=bpy.data.objects.new('c',bpy.data.cameras.new('c'));S.collection.objects.link(c);S.camera=c;c.location=(0,-4.9,0);c.rotation_euler=(math.pi/2,0,0);c.data.lens=58
S.render.engine='CYCLES';S.cycles.samples=int(sys.argv[1]);S.cycles.use_denoising=True;S.cycles.max_bounces=3;S.render.resolution_x=1600;S.render.resolution_y=900;S.render.filepath='//x';S.render.filepath=sys.argv[2]
S.view_settings.exposure=.35
bpy.ops.wm.save_as_mainfile(filepath='/tmp/claude-0/s/349205597810/scratchpad/b1/axe.blend')
bpy.ops.render.render(write_still=True)
print('TRIS',sum(len(p.vertices)-2 for o in G for p in o.data.polygons))
