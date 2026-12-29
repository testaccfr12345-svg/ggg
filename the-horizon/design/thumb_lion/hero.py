exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/pin.py').read())
ST=json.loads(os.environ.get('ST','{}'))
B4=set(bpy.data.objects)
v=dict(jaw=-70,pm=.46,ps=.2,sc=ST.get('sc',1.2),tw={'Neck_M':(0,0,18),'Head_M':(0,ST.get('hy',14),ST.get('hz',9))},sit=(ST.get('sx',.35),ST.get('sy',-.25),ST.get('sz',1.35)),up=(-.5,.95,-.1),lo=(-.35,-.72,.35),pose={'Torso':(ST.get('ln_',-46),ST.get('ty',0),ST.get('tz',-15)),'Head':(ST.get('hx',26),-3,12),'Left Leg':(60,0,-36),'Right Leg':(60,0,36)})
o,b,W,J,H,le,at,nk,hd,jw=ride('LieDown',.95,v['tw'],v['sc'],v['sit'],90,{},(0,0,0),(0,0,0),jaw=v['jaw'])

part_mane(o,[(jw.lerp(le,v['ps']),le+(le-jw)*.35,ST.get('pm',.46))])
fur=mat('furfill',(.27,.215,.17),.9)[0]
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1); fb=bpy.context.object; fb.data.materials.append(fur); jm=hd.lerp(jw,.55); fb.matrix_world=Matrix.Translation(Vector((jm.x-.35,0,jw.z-1.0)))@Matrix.Diagonal((.85,1.02,.95,1))
d=(jw-hd).normalized(); ue=max(H,key=lambda p:(p-hd).dot(d))
posed(at,ST.get('mt',80),v['pose'],{'Left Arm':ue+Vector(ST.get('up',(-.75,1.0,.1))),'Right Arm':le+Vector(ST.get('lo',(-.1,-.55,-.1)))})
bpy.context.view_layer.update(); RZ=Matrix.Rotation(math.radians(-90),4,'Z')
N_o=[q for q in bpy.data.objects if q not in B4]; Mw={q:q.matrix_world.copy() for q in N_o if q.parent is None}
for q,M in Mw.items(): q.matrix_world=RZ@M
bpy.context.view_layer.update(); r3=RZ.to_3x3(); ue,le,jw,hd=[r3@p for p in(ue,le,jw,hd)]; gz=min((q.matrix_world@Vector(c_)).z for q in [o] for c_ in q.bound_box)
print('ground',round(gz,2),'nose',[round(x,2) for x in ue])
c=Vector((float(ST.get('cx',-.35)),ue.y+.8,ue.z+ST.get('cz',.1))); a_=math.radians(ST.get('ang',33)); cp=c+Vector((-14*math.sin(a_),-14*math.cos(a_),ST.get('ch',-1.5))); camera(cp,c,ST.get('ln',49),dof=(cp-ue).length+.6,f=2.2)
hz=lambda X,Y: bumps(.16,12)(X,Y)+gz
land(420,200,gtex('dry','Ground',(.80,.66,.42)),hz)
FREE=[(0,-3,2.8),(0,1.5,3.2)]
blades(60000,(-24,24,-11,30),1.5,[(.72,.56,.28),(.80,.66,.36),(.60,.45,.22),(.66,.58,.30)],z=lambda x,y:gz,free=FREE,w=.035,clump=7,lean=.5)
blades(9000,(-60,60,26,120),1.9,[(.72,.56,.28),(.66,.50,.26)],z=lambda x,y:gz,w=.09,clump=16)
AC=[once(SAV+k) for k in('Acacia1','Acacia2','Acacia3')]
for n_,(x,y,a_,z_) in enumerate([(30,74,20,1.0),(-9,84,70,1.0),(6,150,200,1.1)]): AC[n_%3](Matrix.Translation((x,y,gz))@Matrix.Rotation(math.radians(a_),4,'Z')@Matrix.Scale(z_,4))
# storm sky painted on a far wall: dark slate on top, a pale strip low on the horizon
mm=bpy.data.materials.new('back'); mm.use_nodes=True; t=mm.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); g=N('ShaderNodeTexCoord'); sp=N('ShaderNodeSeparateXYZ'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(2.2,5.0,1); mp.inputs['Rotation'].default_value=(0,0,.12); t.links.new(g.outputs['Window'],mp.inputs[0]); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=7; no.inputs['Roughness'].default_value=.55; no.inputs['Distortion'].default_value=.5; t.links.new(mp.outputs[0],no.inputs[0]); t.links.new(g.outputs['Window'],sp.inputs[0])
ad=N('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.75; hy=N('ShaderNodeMath'); hy.operation='MULTIPLY_ADD'; hy.inputs[1].default_value=1.05; hy.inputs[2].default_value=ST.get('sky',-.36); t.links.new(sp.outputs[1],hy.inputs[0]); t.links.new(no.outputs[0],ad.inputs[0]); t.links.new(hy.outputs[0],ad.inputs[2])
cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.22; e[0].color=(.60,.42,.23,1); e[1].position=1; e[1].color=(.020,.032,.042,1); q=e.new(.36); q.color=(.27,.24,.20,1); q=e.new(.50); q.color=(.10,.125,.14,1); q=e.new(.64); q.color=(.055,.078,.095,1); q=e.new(.78); q.color=(.085,.105,.12,1); t.links.new(ad.outputs[0],cr.inputs[0]); t.links.new(cr.outputs[0],em.inputs[0]); em.inputs[1].default_value=1.; t.links.new(em.outputs[0],O_.inputs[0])
FOG0=20
fog((.085,.105,.12),(.34,.26,.16),9,0,.010,skip=('back','dust'))
w=obj('back',[(-900,330,-500),(900,330,-500),(900,330,500),(-900,330,500)],[(0,1,2,3)],None,mm,False); w.visible_shadow=False; w.visible_diffuse=False; w.visible_glossy=False
grad([(0,(.14,.11,.08)),(1,(.22,.31,.42))],.30)
def dust(x,y,z,w,h,a,seed,col=(.86,.68,.44)):
    m=bpy.data.materials.new('dust'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; O_=N('ShaderNodeOutputMaterial'); em=N('ShaderNodeEmission'); em.inputs[0].default_value=(*lin(col),1); em.inputs[1].default_value=1.0; tr=N('ShaderNodeBsdfTransparent'); mx=N('ShaderNodeMixShader'); u=N('ShaderNodeTexCoord'); ds=N('ShaderNodeVectorMath'); ds.operation='DISTANCE'; ds.inputs[1].default_value=(.5,.5,0); t.links.new(u.outputs['UV'],ds.inputs[0]); fa=N('ShaderNodeMapRange'); fa.inputs[1].default_value=.5; fa.inputs[2].default_value=.0; fa.interpolation_type='SMOOTHSTEP'; t.links.new(ds.outputs['Value'],fa.inputs[0]); mp=N('ShaderNodeMapping'); mp.inputs['Location'].default_value=(seed,seed*1.7,0); mp.inputs['Scale'].default_value=(w/5,h/5,1); t.links.new(u.outputs['UV'],mp.inputs[0]); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.6; no.inputs['Detail'].default_value=6; no.inputs['Distortion'].default_value=.8; t.links.new(mp.outputs[0],no.inputs[0]); nr=N('ShaderNodeMapRange'); nr.inputs[1].default_value=.38; nr.inputs[2].default_value=.72; t.links.new(no.outputs[0],nr.inputs[0]); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(fa.outputs[0],mu.inputs[0]); t.links.new(nr.outputs[0],mu.inputs[1]); m2=N('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=a; t.links.new(mu.outputs[0],m2.inputs[0]); t.links.new(m2.outputs[0],mx.inputs[0]); t.links.new(tr.outputs[0],mx.inputs[1]); t.links.new(em.outputs[0],mx.inputs[2]); t.links.new(mx.outputs[0],O_.inputs[0])
    q=obj('dust',[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)],[(0,1,2,3)],np.array([(0,1),(1,1),(1,0),(0,0.)]),m,False); q.visible_shadow=False; q.visible_diffuse=False; q.visible_glossy=False
dust(3.5,5,2.6,16,8,.9,1.3); dust(-5,6,2.2,16,7,.8,4.1); dust(0,-5,gz+.6,14,2.4,.6,7.7)
bits=mat('bits',(.62,.46,.24),.9)[0]
for i in range(60):
    x=rnd.uniform(-6,6); y=rnd.uniform(-5,5); z=rnd.uniform(.6,8.5)
    if abs(x)<2.9 : continue
    q=MN.box((rnd.uniform(.03,.10),rnd.uniform(.03,.09),rnd.uniform(.03,.10)),bits,.005); q.matrix_world=Matrix.Translation((x,y,z))@Euler((rnd.uniform(0,6),rnd.uniform(0,6),0)).to_matrix().to_4x4()
light('SUN',ST.get('sun',(-12,-4.5,8)),(0,0,0),4.3,(1,.84,.62),.012)
light('AREA',(6.5,c.y+7,c.z+4),(.6,c.y+1,c.z+.6),7500,(1,.74,.44),1.8)
light('AREA',(-6.5,c.y+8,c.z+5),(-.6,c.y+1,c.z+.8),5200,(.58,.78,1),2.5)
light('AREA',(1.2,ue.y-6.5,ue.z-1.6),(0,ue.y,ue.z-.7),260,(1,.88,.72),1.2)
light('AREA',(3.2,ue.y-8,ue.z+2.5),(0,ue.y+1,ue.z+1.2),70,(.8,.9,1),3)
render(OUT,WW,HH,SPP,exp=.0,th=TH,vt=N_,look='None')
