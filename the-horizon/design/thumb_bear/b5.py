exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/lib.py').read())
def along(path,a,b,big=True,only=None,roll=0):
    """put a long game model with its butt at a and its tip at b (true size kept, b only gives the direction)"""
    before=set(bpy.data.objects); prop(path,put((0,0,0)),only=only); bpy.context.view_layer.update(); L=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
    V=np.array([o.matrix_world@v.co for o in L for v in o.data.vertices]); c=(V.max(0)+V.min(0))/2; u=np.linalg.svd(V-V.mean(0),full_matrices=False)[2][0]; t=(V-c)@u; r=np.linalg.norm((V-c)-np.outer(t,u),axis=1); hi,lo=t.max(),t.min(); l=hi-lo
    if r[t>hi-.18*l].max()<r[t<lo+.18*l].max(): u=-u; t=-t; hi,lo=-lo,-hi
    q=Vector(u).rotation_difference((Vector(b)-Vector(a)).normalized()).to_matrix().to_4x4(); M=Matrix.Translation(a)@Matrix.Rotation(math.radians(roll),4,(Vector(b)-Vector(a)).normalized())@q@Matrix.Translation(-Vector(c+u*lo))
    for o in L: o.matrix_world=M@o.matrix_world
    print('LEN',round(l,2)); return L,Vector(a)+(Vector(b)-Vector(a)).normalized()*l

ST=json.loads(os.environ.get('ST','{}'))
v=dict(bs=1.45,bx=7.4,by=.6,bt=-76,neck=-26,hz=0,hy=0,jaw=-66,mt=52,mx=-1.3,my=0,face='cave2_face',c=(1.5,0,4.9),cd=17,ch=-.8,ln=50,ax=0,head=(4,8,0),arms=(0,1)); v.update(ST)
o=beast('bear',v.get('cl','Idle'),v.get('fr',.2),(v['bx'],v['by'],v.get('bz',0)),v['bt'],{**{k:tuple(q) for k,q in v.get('tw',{}).items()},'Jaw_M':(0,0,v['jaw']),'Neck_M':(0,v['hy']*.5,v['neck']),'Head_M':(0,v['hy'],v['hz'])},pitch=v.get('pit',0),scale=v['bs']); b=json.loads(o['bones']); W=lambda q:o.matrix_world@Vector(b[q]); hd,jw=W('Head_M'),W('Jaw_M'); print('head',[round(x,2) for x in hd],'jaw',[round(x,2) for x in jw])

for m in o.data.materials:
    b_=m.node_tree.nodes.get('Principled BSDF')
    if b_ and v.get('wet',1):
        t=m.node_tree; l=b_.inputs['Base Color'].links; src=l[0].from_socket if l else None
        if src:
            sc_=t.nodes.new('ShaderNodeSeparateColor'); sc_.mode='HSV'; t.links.new(src,sc_.inputs[0]); hs=t.nodes.new('ShaderNodeMath'); hs.operation='GREATER_THAN'; hs.inputs[1].default_value=.9; t.links.new(sc_.outputs[0],hs.inputs[0]); lo_=t.nodes.new('ShaderNodeMath'); lo_.operation='LESS_THAN'; lo_.inputs[1].default_value=.025; t.links.new(sc_.outputs[0],lo_.inputs[0]); sa=t.nodes.new('ShaderNodeMath'); sa.operation='GREATER_THAN'; sa.inputs[1].default_value=.35; t.links.new(sc_.outputs[1],sa.inputs[0]); mx_=t.nodes.new('ShaderNodeMath'); mx_.operation='MAXIMUM'; t.links.new(hs.outputs[0],mx_.inputs[0]); t.links.new(lo_.outputs[0],mx_.inputs[1]); k_=t.nodes.new('ShaderNodeMath'); k_.operation='MULTIPLY'; t.links.new(mx_.outputs[0],k_.inputs[0]); t.links.new(sa.outputs[0],k_.inputs[1])
            no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=9; no.inputs['Detail'].default_value=6; r_=t.nodes.new('ShaderNodeMapRange'); r_.inputs[1].default_value=.3; r_.inputs[2].default_value=.7; r_.inputs[3].default_value=.47; r_.inputs[4].default_value=.55; t.links.new(no.outputs[0],r_.inputs[0]); hv=t.nodes.new('ShaderNodeHueSaturation'); hv.inputs['Saturation'].default_value=.95; t.links.new(r_.outputs[0],hv.inputs['Value']); t.links.new(k_.outputs[0],hv.inputs['Fac']); t.links.new(src,hv.inputs['Color']); t.links.new(hv.outputs[0],b_.inputs['Base Color'])
            ro=t.nodes.new('ShaderNodeMix'); ro.inputs[2].default_value=.8; ro.inputs[3].default_value=.22; t.links.new(k_.outputs[0],ro.inputs[0]); t.links.new(ro.outputs[0],b_.inputs['Roughness']); bu=t.nodes.new('ShaderNodeBump'); bu.inputs["Distance"].default_value=.04; t.links.new(k_.outputs[0],bu.inputs['Strength']); t.links.new(no.outputs[0],bu.inputs['Height']); t.links.new(bu.outputs[0],b_.inputs['Normal'])
exec(open(T+'bear/teeth.py').read())
if v.get('teeth'): bearteeth(o,v['bs'],v['teeth'])
if v.get('throw'):
    q=v['throw']; X0,Y0,Z0=v['mx'],v['my'],v.get('mz',0); hr=Vector((X0,Y0,Z0))+Vector(q['r']); hl=Vector((X0,Y0,Z0))+Vector(q['l'])
    ps={'Torso':tuple(q['t']),'Head':v['head'],'Left Leg':tuple(q['ll']),'Right Leg':tuple(q['rl'])}
    if 'ra' in q:
        ps['Right Arm']=tuple(q['ra']); ps['Left Arm']=tuple(q['la']); man((X0,Y0,Z0),v['mt'],ps,face=v['face'])
        W_m=R2B4@Matrix.Translation(Vector((-X0,Z0,Y0)))@Matrix.Rotation(math.radians(v['mt']),4,'Y')@Matrix.Translation((0,3,0))@MN.rot(*ps['Torso'])
        for p_ in('Right Arm','Left Arm'): ARM[p_]=W_m@Matrix.Translation(Vector(MN.JOINT[p_]))@MN.rot(*ps[p_]).to_4x4()
    else: posed((X0,Y0,Z0),v['mt'],ps,{'Right Arm':hr,'Left Arm':hl},face=v['face'])
    print('reach hand',[round(x,2) for x in ARM['Right Arm']@Vector((.5,-1.28,0))])
    hr=ARM['Right Arm']@Vector((.5,q.get('g',-1.28),0)); d=Vector(q['d']).normalized(); L_,tip=along('ReplicatedStorage/ToolViewModels/SpearStabAnim1/Spear1',hr+d*(7.65-q['b']),hr-d*9,only=lambda n:'rip' not in n,roll=q.get('roll',0)); print('tip',tip)
else:
    a0,a1=v['arms']; man((v['mx'],v['my'],0),v['mt'],{'Head':v['head'],'Left Arm':(a0,0,-a1),'Right Arm':(-a0,0,a1),'Left Leg':(0,0,-5),'Right Leg':(0,0,5)},face=v['face'])
c=Vector(v['c']); cp=c+Vector((v['ax'],-v['cd'],v['ch'])); camera(cp,c,v['ln'],dof=(cp-Vector((v['mx'],v['my'],5))).length,f=2.2)
land(300,160,gtex('grass','LeafyGrass',(.30,.36,.20)),lambda X,Y: bumps(.15,14)(X,Y)-.05)
for x,y,k,s_ in((-13,20,'Pine1',1),(-7,30,'Pine3',1.1),(1,40,'Spruce1',1.1),(8,34,'Pine2',1.1),(-22,34,'Spruce3',1),(19,30,'Spruce1',1),(13,52,'Pine3',1.2),(-14,54,'Pine1',1.2),(-1,66,'Pine2',1.2),(26,46,'Pine1',1.2),*[tuple(q) for q in v.get('tr',[])]): prop(NAT+k,put((x,y,0),rnd.uniform(0,360),s_))
blades(v.get('gn',70000),v.get('ga',(-26,34,-12,30)),v.get('gh',1.0),[(.30,.36,.18),(.38,.42,.22),(.24,.30,.16),(.44,.42,.24)],free=[(v['mx'],0,1.2)],w=.05,clump=7,lean=.45)
mm=bpy.data.materials.new('back'); mm.use_nodes=True; t=mm.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); g=N('ShaderNodeTexCoord'); sp=N('ShaderNodeSeparateXYZ'); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=3.2; no.inputs['Detail'].default_value=5; t.links.new(g.outputs['Window'],no.inputs[0]); t.links.new(g.outputs['Window'],sp.inputs[0])
ad=N('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.30; t.links.new(no.outputs[0],ad.inputs[0]); t.links.new(sp.outputs[1],ad.inputs[2]); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.40; e[0].color=v.get('b0',(.30,.31,.27,1)); e[1].position=1.15 if False else 1.; e[1].color=v.get('b1',(.035,.062,.075,1)); q=e.new(.66); q.color=v.get('b2',(.14,.19,.20,1)); t.links.new(ad.outputs[0],cr.inputs[0]); t.links.new(cr.outputs[0],em.inputs[0]); t.links.new(em.outputs[0],O_.inputs[0])
w=obj('back',[(-900,330,-500),(4000,330,-500),(4000,330,500),(-900,330,500)],[(0,1,2,3)],None,mm,False); w.visible_shadow=False; w.visible_diffuse=False; w.visible_glossy=False
FOG0=v.get('f0',14)
fog(v.get('fa',(.085,.13,.15)),v.get('fb',(.20,.22,.20)),12,0,v.get('fd',.020),skip=('back','dust'))
grad([(0,(.10,.12,.12)),(.45,(.36,.44,.46)),(1,(.16,.24,.32))],v.get('sk',.45))
def dust(x,y,z,w,h,a,seed,col=(.86,.68,.44)):
    m=bpy.data.materials.new('dust'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); em.inputs[0].default_value=(*lin(col),1); em.inputs[1].default_value=1.0; tr=N('ShaderNodeBsdfTransparent'); mx=N('ShaderNodeMixShader'); u=N('ShaderNodeTexCoord'); ds=N('ShaderNodeVectorMath'); ds.operation='DISTANCE'; ds.inputs[1].default_value=(.5,.5,0); t.links.new(u.outputs['UV'],ds.inputs[0]); fa=N('ShaderNodeMapRange'); fa.inputs[1].default_value=.5; fa.inputs[2].default_value=.0; fa.interpolation_type='SMOOTHSTEP'; t.links.new(ds.outputs['Value'],fa.inputs[0]); mp=N('ShaderNodeMapping'); mp.inputs['Location'].default_value=(seed,seed*1.7,0); mp.inputs['Scale'].default_value=(w/5,h/5,1); t.links.new(u.outputs['UV'],mp.inputs[0]); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.6; no.inputs['Detail'].default_value=6; no.inputs['Distortion'].default_value=.8; t.links.new(mp.outputs[0],no.inputs[0]); nr=N('ShaderNodeMapRange'); nr.inputs[1].default_value=.38; nr.inputs[2].default_value=.72; t.links.new(no.outputs[0],nr.inputs[0]); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(fa.outputs[0],mu.inputs[0]); t.links.new(nr.outputs[0],mu.inputs[1]); m2=N('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=a; t.links.new(mu.outputs[0],m2.inputs[0]); t.links.new(m2.outputs[0],mx.inputs[0]); t.links.new(tr.outputs[0],mx.inputs[1]); t.links.new(em.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],O_.inputs[0])
    q=obj('dust',[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)],[(0,1,2,3)],np.array([(0,1),(1,1),(1,0),(0,0.)]),m,False); q.visible_shadow=False; q.visible_diffuse=False; q.visible_glossy=False

tp=jw+Vector((-1.6,-.1,-.6))
for i,(dx,dz,w_,h_,a_) in enumerate(v.get('br',[(-1.2,.2,3.2,2.0,.55),(-2.6,.5,3.0,2.4,.38),(-.2,0,2.0,1.4,.5)])): dust(tp.x+dx,-1.15-.1*i,tp.z+dz,w_,h_,a_,2.3+i*3.1,(.92,.93,.92))
def clods(at,dr,n,sp,seed):
    r=random.Random(seed); ms=[mat('soil%d'%i,q,.95)[0] for i,q in enumerate([(.16,.11,.07),(.22,.16,.10),(.12,.15,.06)])]
    for i in range(n):
        k=r.random()**1.5; p=Vector(at)+Vector((dr[0]*sp*k+r.uniform(-.5,.5)*(.4+k*1.6),r.uniform(-1.2,1.0)*(.4+k),abs(dr[1]*sp*k*(1.25-.6*k))+r.uniform(0,.9)*k)); z=r.uniform(.05,.17)*(1.25-.5*k)
        q=[(r.uniform(-1,1),r.uniform(-1,1),r.uniform(-1,1)) for _ in range(9)]; import bmesh
        bm=bmesh.new(); [bm.verts.new([c_*z for c_ in e_]) for e_ in q]; bmesh.ops.convex_hull(bm,input=bm.verts); me_=bpy.data.meshes.new('clod'); bm.to_mesh(me_); bm.free(); me_.materials.append(r.choice(ms)); ob_=bpy.data.objects.new('clod',me_); ob_.location=p; bpy.context.collection.objects.link(ob_)
for q_ in v.get('clods',[]): clods(*q_)
for q_ in v.get('dust',[]): dust(*q_[:7],tuple(q_[7]))
light('SUN',v.get('sun',(-9,-10,10)),(0,0,0),v.get('sp',3.4),(1,.84,.64),.015)
light('AREA',(c.x+9,c.y+20,c.z+17),(c.x+1,c.y,c.z+1),v.get('rim',4200),(.70,.86,1),2.5)
light('AREA',(v['mx']-5,5,c.z+4),(v['mx'],0,c.z),v.get('rim2',1500),(1,.80,.54),1.5)
light('AREA',(tp.x-2.2,-4.5,tp.z-1.2),(tp.x+1.2,.2,tp.z+.2),v.get('mf',260),(1,.86,.70),.9)
light('AREA',(hd.x-5.5,-8,hd.z+2.5),(hd.x-.3,hd.y-1,hd.z+.2),v.get('bf',900),(1,.82,.60),1.6)
render(OUT,WW,HH,SPP,exp=.0,th=TH,vt=N_,look='None')
