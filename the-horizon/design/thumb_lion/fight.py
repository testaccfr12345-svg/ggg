exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/pin.py').read())
ST=json.loads(os.environ.get('ST','{}'))
B4=set(bpy.data.objects)
v=dict(jaw=-74,sc=.86,pt=-42,sit=(-.35,-.15,.35),mt=76,up=(-.3,.3,.15),lo=(-.2,-.35,.1),pm=.36,ang=54,tw={'Neck_M':(0,0,-8),'Head_M':(0,26,-4),'Shoulder_L':(0,0,-32),'Shoulder_R':(0,0,-18)},pose={'Torso':(-32,0,-12),'Head':(6,-16,8),'Left Leg':(50,0,-34),'Right Leg':(56,0,34)}); v.update(ST)
o=beast('lionM','Run',.3,(0,0,0),90,{'Jaw_M':(0,0,v['jaw']),**v['tw']},scale=v['sc'],pitch=v['pt']); b=json.loads(o['bones']); W=lambda q:o.matrix_world@Vector(b[q])
J=skinpts(o,*LN,'Jaw_M',.8); H=skinpts(o,*LN,'Head_M',.8); hd,jw,nk=W('Head_M'),W('Jaw_M'),W('Neck_M'); le=max(J,key=lambda p:(p-jw).length); d=(jw-hd).normalized(); ue=max(H,key=lambda p:(p-hd).dot(d))
s_=nk+Vector(v['sit']); part_mane(o,[(jw.lerp(le,.2),le+(le-jw)*.35,v['pm'])])
posed((s_.x,s_.y,s_.z-2),v['mt'],v['pose'],{'Left Arm':ue+Vector(v['up']),'Right Arm':le+Vector(v['lo'])})
bpy.context.view_layer.update(); RZ=Matrix.Rotation(math.radians(v['ang']-90),4,'Z')
N_o=[q for q in bpy.data.objects if q not in B4]; Mw={q:q.matrix_world.copy() for q in N_o if q.parent is None}
for q,M in Mw.items(): q.matrix_world=RZ@M
bpy.context.view_layer.update(); r3=RZ.to_3x3(); ue,le,jw,hd,nk=[r3@p for p in(ue,le,jw,hd,nk)]; gz=min((q.matrix_world@Vector(c_)).z for q in [o] for c_ in q.bound_box)
print('ground',round(gz,2),'nose',[round(x,2) for x in ue])
c=nk+Vector(ST.get('c',(.75,0,.0))); cp=c+Vector((0,-20,ST.get('ch',-2.6))); camera(cp,c,ST.get('ln',54),dof=(cp-ue).length,f=2.0)
hz=lambda X,Y: bumps(.16,12)(X,Y)+gz
land(420,200,gtex('dry','Ground',(.80,.66,.42)),hz)
FREE=[(0,0,2.2)]
blades(60000,(-24,24,-11,30),1.5,[(.72,.56,.28),(.80,.66,.36),(.60,.45,.22),(.66,.58,.30)],z=lambda x,y:gz,free=FREE,w=.035,clump=7,lean=.5)
blades(9000,(-60,60,26,120),1.9,[(.72,.56,.28),(.66,.50,.26)],z=lambda x,y:gz,w=.09,clump=16)
AC=[once(SAV+k) for k in('Acacia1','Acacia2','Acacia3')]
for n_,(x,y,a_,z_) in enumerate([(30,74,20,1.0),(-9,84,70,1.0),(6,150,200,1.1)]): AC[n_%3](Matrix.Translation((x,y,gz))@Matrix.Rotation(math.radians(a_),4,'Z')@Matrix.Scale(z_,4))
# storm sky painted on a far wall: dark slate on top, a pale strip low on the horizon
mm=bpy.data.materials.new('back'); mm.use_nodes=True; t=mm.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); g=N('ShaderNodeTexCoord'); sp=N('ShaderNodeSeparateXYZ'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(2.2,5.0,1); mp.inputs['Rotation'].default_value=(0,0,.12); t.links.new(g.outputs['Window'],mp.inputs[0]); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=7; no.inputs['Roughness'].default_value=.55; no.inputs['Distortion'].default_value=.5; t.links.new(mp.outputs[0],no.inputs[0]); t.links.new(g.outputs['Window'],sp.inputs[0])
ad=N('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.75; hy=N('ShaderNodeMath'); hy.operation='MULTIPLY_ADD'; hy.inputs[1].default_value=1.05; hy.inputs[2].default_value=ST.get('sky',-.30); t.links.new(sp.outputs[1],hy.inputs[0]); t.links.new(no.outputs[0],ad.inputs[0]); t.links.new(hy.outputs[0],ad.inputs[2])
cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.22; e[0].color=(.60,.42,.23,1); e[1].position=1; e[1].color=(.020,.032,.042,1); q=e.new(.36); q.color=(.27,.24,.20,1); q=e.new(.50); q.color=(.10,.125,.14,1); q=e.new(.64); q.color=(.055,.078,.095,1); q=e.new(.78); q.color=(.085,.105,.12,1); t.links.new(ad.outputs[0],cr.inputs[0]); t.links.new(cr.outputs[0],em.inputs[0]); em.inputs[1].default_value=1.; t.links.new(em.outputs[0],O_.inputs[0])
FOG0=20
fog((.085,.105,.12),(.34,.26,.16),9,0,.010,skip=('back','dust'))
w=obj('back',[(-900,330,-500),(900,330,-500),(900,330,500),(-900,330,500)],[(0,1,2,3)],None,mm,False); w.visible_shadow=False; w.visible_diffuse=False; w.visible_glossy=False
grad([(0,(.14,.11,.08)),(1,(.22,.31,.42))],.30)
def dust(x,y,z,w,h,a,seed,col=(.86,.68,.44)):
    m=bpy.data.materials.new('dust'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); em.inputs[0].default_value=(*lin(col),1); em.inputs[1].default_value=1.0; tr=N('ShaderNodeBsdfTransparent'); mx=N('ShaderNodeMixShader'); u=N('ShaderNodeTexCoord'); ds=N('ShaderNodeVectorMath'); ds.operation='DISTANCE'; ds.inputs[1].default_value=(.5,.5,0); t.links.new(u.outputs['UV'],ds.inputs[0]); fa=N('ShaderNodeMapRange'); fa.inputs[1].default_value=.5; fa.inputs[2].default_value=.0; fa.interpolation_type='SMOOTHSTEP'; t.links.new(ds.outputs['Value'],fa.inputs[0]); mp=N('ShaderNodeMapping'); mp.inputs['Location'].default_value=(seed,seed*1.7,0); mp.inputs['Scale'].default_value=(w/5,h/5,1); t.links.new(u.outputs['UV'],mp.inputs[0]); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.6; no.inputs['Detail'].default_value=6; no.inputs['Distortion'].default_value=.8; t.links.new(mp.outputs[0],no.inputs[0]); nr=N('ShaderNodeMapRange'); nr.inputs[1].default_value=.38; nr.inputs[2].default_value=.72; t.links.new(no.outputs[0],nr.inputs[0]); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(fa.outputs[0],mu.inputs[0]); t.links.new(nr.outputs[0],mu.inputs[1]); m2=N('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=a; t.links.new(mu.outputs[0],m2.inputs[0]); t.links.new(m2.outputs[0],mx.inputs[0]); t.links.new(tr.outputs[0],mx.inputs[1]); t.links.new(em.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],O_.inputs[0])
    q=obj('dust',[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)],[(0,1,2,3)],np.array([(0,1),(1,1),(1,0),(0,0.)]),m,False); q.visible_shadow=False; q.visible_diffuse=False; q.visible_glossy=False
dust(5,5,2.0,18,8,1.,1.3); dust(-5,6,1.8,18,7,.9,4.1); dust(1,-3.5,.8,13,4,.8,7.7); dust(-2,3,3.5,10,6,.5,2.9)
light('SUN',ST.get('sun',(-11,-6,9)),(0,0,0),4.6,(1,.84,.62),.012)
light('AREA',(c.x+7.5,c.y+7,c.z+4),(c.x+1,c.y+.5,c.z+1),7500,(1,.74,.44),2)
light('AREA',(c.x-7,c.y+8,c.z+5),(c.x-1,c.y+.5,c.z+1),5200,(.58,.78,1),2.5)
light('AREA',(ue.x+3.5,ue.y-6.5,ue.z-1.0),(ue.x-.3,ue.y,ue.z-.7),420,(1,.88,.70),1.3)
light('AREA',(c.x+3,c.y-9,c.z-3),(c.x,c.y,c.z-1.5),160,(1,.84,.62),3)
render(OUT,WW,HH,SPP,exp=.0,th=TH,vt=N_,look='None')
