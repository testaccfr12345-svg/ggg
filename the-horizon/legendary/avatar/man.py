import bpy,json,math,os,numpy as np
from mathutils import Matrix,Vector
A='/tmp/claude-0/s/616169558719/scratchpad/leg/avatar/'; RIG=json.load(open(A+'rigs.json'))
# Roblox (x right, y up, -z forward) to Blender (-x, z, y): the face looks at -Y
R2B=Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))
SETS={'male':('StarterPlayer.StarterCharacter',{'Hat':'male_hat','Body':'male_body','L_Arm':'male_larm','R_Arm':'male_rarm'},'male_face'),
'cave2':('Workspace.Caveman 2',{'Hat':'cave2_hat','Body':'cave2_body','R_Arm':'cave2_rarm'},'cave2_face'),
'mc2':('Workspace.Mc2',{'Hat':'mc2_hat','Body':'mc2_body','L_Leg':'mc2_lleg','R_Leg':'mc2_rleg'},'mc2_face'),
'mc':('Workspace.Mc',{'t':'mc_t','Body':'mc_body','L_Leg':'mc_lleg','R_Leg':'mc_rleg'},'mc_face')}
OWNER={'Hat':'Head','t':'Head','Body':'Torso','L_Arm':'Left Arm','R_Arm':'Right Arm','L_Leg':'Left Leg','R_Leg':'Right Leg'}
JOINT={'Head':(0,1,0),'Left Arm':(-1,.5,0),'Right Arm':(1,.5,0),'Left Leg':(-.5,-1,0),'Right Leg':(.5,-1,0)}
lin=lambda c:tuple((v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4) for v in c)
_img={}
def img(k,nc=False):
    if k not in _img:
        i=bpy.data.images.load(A+'tex/%s.png'%k); i.colorspace_settings.name='Non-Color' if nc else 'sRGB'; _img[k]=i
    return _img[k]
def plain(name,rgb,rough=.55,sss=0.):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*lin(rgb),1); b.inputs['Roughness'].default_value=rough
    if sss: b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(.25,.1,.05); b.inputs['Subsurface Scale'].default_value=.2
    return m
def textured(name,key,under=(.64,.64,.65),tint=None,rough=.8):
    m=plain(name,under,rough); t=m.node_tree; b=t.nodes['Principled BSDF']; n=t.nodes.new('ShaderNodeTexImage'); n.image=img(key+'_c'); x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'
    x.inputs[6].default_value=(*lin(under),1); t.links.new(n.outputs[0],x.inputs[7]); t.links.new(n.outputs[1],x.inputs[0]); t.links.new(x.outputs[2],b.inputs['Base Color'])
    if os.path.exists(A+'tex/%s_n.png'%key):
        q=t.nodes.new('ShaderNodeTexImage'); q.image=img(key+'_n',True); w=t.nodes.new('ShaderNodeNormalMap'); w.inputs[0].default_value=.8; t.links.new(q.outputs[0],w.inputs[1]); t.links.new(w.outputs[0],b.inputs['Normal'])
    return m
def hair(name,rgb,dark=.55):
    m=plain(name,rgb,.62); t=m.node_tree; b=t.nodes['Principled BSDF']; g=t.nodes.new('ShaderNodeNewGeometry'); n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=7; n.inputs['Detail'].default_value=5; r=t.nodes.new('ShaderNodeValToRGB'); c=lin(rgb); r.color_ramp.elements[0].position=.32; r.color_ramp.elements[1].position=.68; r.color_ramp.elements[0].color=(*[v*dark for v in c],1); r.color_ramp.elements[1].color=(*[min(1,v*1.25) for v in c],1)
    co=t.nodes.new('ShaderNodeTexCoord'); t.links.new(co.outputs['Object'],n.inputs[0]); t.links.new(n.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Base Color']); return m
_mesh={}
def mesh(key):
    if key in _mesh: return _mesh[key]
    d=json.load(open(A+'mesh/%s.json'%key)); v=np.array([list(map(int,p.split(','))) for p in d['v'].split(';')],float)/d['k']; f=[list(map(int,p.split(','))) for p in d['f'].split(';')]; uv=np.array([list(map(int,p.split(','))) for p in d['uv'].split(';')],float)/20000; fu=[list(map(int,p.split(','))) for p in d['fu'].split(';')]
    lo,hi=v.min(0),v.max(0); v=(v-(lo+hi)/2)/np.maximum(hi-lo,1e-9); _mesh[key]=(v,f,uv,fu); return _mesh[key]
def meshobj(key,size,mat,weld=True):
    v,f,uv,fu=mesh(key); me=bpy.data.meshes.new(key); me.from_pydata((v*np.array(size)).tolist(),[],f); u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',np.array([[uv[i][0],1-uv[i][1]] for t in fu for i in t],dtype=np.float32).ravel()); me.materials.append(mat); me.validate()
    o=bpy.data.objects.new(key,me); bpy.context.collection.objects.link(o); me.shade_smooth()
    try: me.set_sharp_from_angle(angle=math.radians(38))
    except Exception: pass
    return o
def box(size,mat,bev=.045):
    me=bpy.data.meshes.new('b'); x,y,z=[s/2 for s in size]; me.from_pydata([(a*x,b*y,c*z) for a in(-1,1) for b in(-1,1) for c in(-1,1)],[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.materials.append(mat); o=bpy.data.objects.new('b',me); bpy.context.collection.objects.link(o); m=o.modifiers.new('b','BEVEL'); m.width=bev; m.segments=3; me.shade_smooth()
    try: me.set_sharp_from_angle(angle=math.radians(50))
    except Exception: pass
    return o
def head(mat,facekey):
    # classic Roblox head: round, 1.2 wide and high, soft edges
    N=64; prof=[(0,.6)]; r=.19
    for i in range(9): a=math.pi/2*i/8; prof.append((.6-r+r*math.sin(a),.6-r+r*math.cos(a)))
    for i in range(9): a=math.pi/2*i/8; prof.append((.6-r+r*math.cos(a),-.6+r-r*math.sin(a)))
    prof.append((0,-.6)); V=[];F=[]
    for q,(rr,y) in enumerate(prof):
        for k in range(N): a=2*math.pi*k/N; V.append((rr*math.cos(a),y,rr*math.sin(a)))
    for q in range(len(prof)-1):
        for k in range(N): F.append((q*N+k,q*N+(k+1)%N,(q+1)*N+(k+1)%N,(q+1)*N+k))
    me=bpy.data.meshes.new('head'); me.from_pydata(V,[],F); me.validate(); u=me.uv_layers.new(name='u')
    for l in me.loops:
        x,y,z=me.vertices[l.vertex_index].co; u.data[l.index].uv=((-x/1.2+.5) if False else (x/1.2+.5),y/1.2+.5)
    m=mat.copy(); t=m.node_tree; b=t.nodes['Principled BSDF']; n=t.nodes.new('ShaderNodeTexImage'); n.image=img(facekey); n.extension='CLIP'; g=t.nodes.new('ShaderNodeTexCoord'); s=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Object'],s.inputs[0]); lt=t.nodes.new('ShaderNodeMath'); lt.operation='LESS_THAN'; lt.inputs[1].default_value=-.15; t.links.new(s.outputs[2],lt.inputs[0]); mu=t.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(n.outputs[1],mu.inputs[0]); t.links.new(lt.outputs[0],mu.inputs[1])
    x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.inputs[6].default_value=b.inputs['Base Color'].default_value; t.links.new(n.outputs[0],x.inputs[7]); t.links.new(mu.outputs[0],x.inputs[0]); t.links.new(x.outputs[2],b.inputs['Base Color']); me.materials.append(m); o=bpy.data.objects.new('head',me); bpy.context.collection.objects.link(o); me.shade_smooth(); return o
def cfm(c): return Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)))
rot=lambda x,y,z: Matrix.Rotation(math.radians(y),4,'Y')@Matrix.Rotation(math.radians(x),4,'X')@Matrix.Rotation(math.radians(z),4,'Z')
def stick(kind,mat=None):
    key={'spear':'spear','club':'club'}[kind]; size={'spear':(.3,3.75,4.02),'club':(.95,3.77,.99)}[kind]; o=meshobj(key,size,textured(key,key,rough=.7)); v=np.array([p.co for p in o.data.vertices]); c=v.mean(0); w,e=np.linalg.eigh(np.cov((v-c).T)); a=e[:,-1]; p=(v-c)@a
    top=(np.abs((v-c)[p>p.max()*.8]).sum()/max(1,(p>p.max()*.8).sum())); a=Vector(a); q=a.rotation_difference(Vector((0,1,0))).to_matrix().to_4x4(); o.data.transform(q@Matrix.Translation(-Vector(c))); return o
def man(kind='male',hair_rgb=None,skin=None,pose=None,at=(0,0,0),turn=0,scale=1.,hat=None,body=None,face=None,hold=None,holdcf=None):
    """pose = {part: (rx, ry, rz)} in degrees at the joint, 'Torso' moves everything; at = place of the feet in studs (Roblox axes)"""
    pose=pose or {}; root=Matrix.Translation(Vector(at))@Matrix.Rotation(math.radians(turn),4,'Y')@Matrix.Scale(scale,4)@Matrix.Translation((0,3,0)); src,ms,fc=SETS[kind]; L={}
    for r in RIG[src]:
        if 'cf' in r and r['class'] in('Part','MeshPart'): L[r['name']]=r
    T=cfm(L['Torso']['cf']).inverted(); sk=skin or L['Torso']['color']; ms_=plain('skin',sk,.5,.06); M={'Torso':Matrix.Translation(Vector(pose.get('sink',(0,0,0))))@rot(*pose.get('Torso',(0,0,0)))}
    for p,j in JOINT.items(): J=Matrix.Translation(Vector(j)); M[p]=M['Torso']@J@rot(*pose.get(p,(0,0,0)))@J.inverted()
    objs=[]
    def put(o,local,owner): o.matrix_world=R2B@root@M[owner]@local; objs.append(o); return o
    for p in('Torso','Left Arm','Right Arm','Left Leg','Right Leg'): put(box(L[p]['size'],ms_),T@cfm(L[p]['cf']),p)
    put(head(ms_,face or fc),T@cfm(L['Head']['cf']),'Head')
    parts=[(src,ms)]
    for n,key in ms.items():
        r=L[n]; k=key
        if n in('Hat','t') and hat:
            s2,m2,_=SETS[hat]; n2=[x for x in m2 if x in('Hat','t')][0]; r=[q for q in RIG[s2] if q['name']==n2 and 'cf' in q][0]; T2=cfm([q for q in RIG[s2] if q['name']=='Torso' and 'cf' in q][0]['cf']).inverted(); k=m2[n2]; loc=T2@cfm(r['cf'])
        else: loc=T@cfm(r['cf'])
        mat=hair('hair',hair_rgb) if n in('Hat','t') and hair_rgb else textured(k,k,under=sk if n!='Body' else (.64,.64,.65)); put(meshobj(k,r['size'],mat),loc,OWNER[n])
    if hold: o=stick(hold); put(o,holdcf or Matrix.Translation((1.5,-.2,-.9)),'Right Arm')
    return objs
