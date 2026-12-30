exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read())
v=dict(face='1928771830',w=960,h=540,spp=16,out='s.png',only='',cx=-2.1,cy=.3,yaw=48,hy=-26,hp=4,tl=8,fx=3.35,fy=-.35,ship=(30,168,0),srz=62,ss=1.,cam=(.35,-10.6,1.75),to=(.55,0,2.75),lens=30,moon=(.40,1,.335),mr=.058,exp=.0,ra=(62,0,-14),la=(38,0,10),fire=5.2,fl=1500,palms=1)
v.update(json.loads(sys.argv[1]) if len(sys.argv)>1 else {})
RX=lambda a:MX.Rotation(math.radians(a),4,'X');RY=lambda a:MX.Rotation(math.radians(a),4,'Y');RZ=lambda a:MX.Rotation(math.radians(a),4,'Z');TR=MX.Translation
# ---------- people (R6, same joints as the game)
def skin(c,n='skin'):
    m,t,b=nmat(n);l=lambda x:((x+.055)/1.055)**2.4;g=nd(t,'TexCoord');q=nd(t,'TexNoise',i2=3.2,i3=6.);t.links.new(g.outputs['Object'],q.inputs[0]);r=nd(t,'MixRGB');mr=nd(t,'MapRange',i1=.35,i2=.7);t.links.new(q.outputs[0],mr.inputs[0]);t.links.new(mr.outputs[0],r.inputs[0]);C=[l(x) for x in c];r.inputs[1].default_value=(C[0]*.86,C[1]*.80,C[2]*.76,1);r.inputs[2].default_value=(*C,1);t.links.new(r.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.52;b.inputs['Subsurface Weight'].default_value=.12;b.inputs['Subsurface Radius'].default_value=(.3,.12,.06);n2=nd(t,'TexNoise',i2=60.,i3=4.);t.links.new(g.outputs['Object'],n2.inputs[0]);u=nd(t,'Bump',i0=.12);u.inputs['Distance'].default_value=.02;t.links.new(n2.outputs[0],u.inputs['Height']);t.links.new(u.outputs[0],b.inputs['Normal']);return m
def block(n,s,m,bev=.10):
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1);bmesh.ops.scale(bm,vec=s,verts=bm.verts);bmesh.ops.bevel(bm,geom=bm.edges[:]+bm.verts[:],offset=bev,segments=5,profile=.5,affect='EDGES');d=bpy.data.meshes.new(n);bm.to_mesh(d);bm.free();d.materials.append(m);d.shade_smooth();return link(bpy.data.objects.new(n,d))
def headmesh(m,face):
    n=48;R=.615;H=.60;e=.17;prof=[(0,-H)]+[(R-e+e*math.sin(a),-H+e-e*math.cos(a)) for a in np.linspace(0,math.pi/2,8)]+[(R-e+e*math.cos(a),H-e+e*math.sin(a)) for a in np.linspace(0,math.pi/2,8)]+[(0,H)]
    co=[];f=[]
    for r,y in prof:
        for k in range(n):a=2*math.pi*k/n;co.append((r*math.sin(a),y,r*math.cos(a)))
    for i in range(len(prof)-1):
        for k in range(n):f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    m=m.copy();t=m.node_tree;b=t.nodes['Principled BSDF'];src=b.inputs['Base Color'].links[0].from_socket;g=nd(t,'TexCoord');mp=nd(t,'Mapping');mp.inputs['Scale'].default_value=(-1/1.25,1/1.25,1);mp.inputs['Location'].default_value=(.5,.5,0);t.links.new(g.outputs['Object'],mp.inputs[0]);i=nd(t,'TexImage',extension='CLIP');i.image=image(face);t.links.new(mp.outputs[0],i.inputs[0]);sp=nd(t,'SeparateXYZ');t.links.new(g.outputs['Object'],sp.inputs[0]);fr=nd(t,'Math',operation='LESS_THAN',i1=-.15);t.links.new(sp.outputs[2],fr.inputs[0]);mu=nd(t,'Math',operation='MULTIPLY');t.links.new(fr.outputs[0],mu.inputs[0]);t.links.new(i.outputs[1],mu.inputs[1]);x=nd(t,'MixRGB');t.links.new(mu.outputs[0],x.inputs[0]);t.links.new(src,x.inputs[1]);t.links.new(i.outputs[0],x.inputs[2]);t.links.new(x.outputs[0],b.inputs['Base Color']);return mesh('Head',co,f,m)
J={'Head':((0,1,0),(0,-.5,0)),'Left Arm':((-1,.5,0),(.5,.5,0)),'Right Arm':((1,.5,0),(-.5,.5,0)),'Left Leg':((-1,-1,0),(-.5,1,0)),'Right Leg':((1,-1,0),(.5,1,0))}
SZ={'Torso':(2,2,1),'Left Arm':(1,2,1),'Right Arm':(1,2,1),'Left Leg':(1,2,1),'Right Leg':(1,2,1)}
def person(path,root,pose,face,skincol=None,bev=.10):
    """root: torso matrix in Roblox space; pose: part -> (x,y,z) degrees around its joint"""
    r=find(path);L={nm(c):c for c in CH[r]};col=skincol if skincol is not None else P_[L['Head']]['Color3uint8'];m=skin(col);W={'Torso':root}
    for p,(a,b) in J.items():e=pose.get(p,(0,0,0));W[p]=root@TR(a)@(e if isinstance(e,MX) else RZ(e[2])@RY(e[1])@RX(e[0]))@TR(-V(b))
    rest={p:MX(P_[L[p]]['CFrame'].tolist()) for p in list(SZ)+['Head']}
    for p,s in SZ.items():o=block(p,s,m,bev);o.matrix_world=R2B@W[p]
    h=headmesh(m,face);h.matrix_world=R2B@W['Head']
    host={'Hat':'Head','Body':'Torso','L_Arm':'Left Arm','R_Arm':'Right Arm','L_Leg':'Left Leg','R_Leg':'Right Leg'}
    for n,ho in host.items():
        if n in L and L[n] is not None:o=part(L[n]);o.matrix_world=R2B@W[ho]@rest[ho].inverted()@MX(P_[L[n]]['CFrame'].tolist())
    if 'PirateWeapon' in L:
        for x in desc(L['PirateWeapon']):
            if K[x]=='MeshPart':
                o=part(x)
                if o:o.matrix_world=R2B@W['Right Arm']@rest['Right Arm'].inverted()@MX(P_[x]['CFrame'].tolist())
    return W
fwd=lambda d:RY(180+d)            # d = degrees to camera right, 0 = looks at the camera
hip=1.02;lean=v['tl'];root=TR((v['cx'],0,-v['cy']))@fwd(v['yaw'])@TR((0,hip,0))@RX(lean)@TR((0,1,0))
gz=ground_h(v['cx'],v['cy']);root=TR((0,gz,0))@root
def aim(side,target):
    """turn the stiff arm so its hand end points at target (Blender space)"""
    t=(R2B@root).inverted()@V(target);sx=1 if side=='Right Arm' else -1;j=V((sx,.5,0));q=(t-j)
    for _ in range(8):
        R=V((0,-1,0)).rotation_difference(q.normalized()).to_matrix();h=R@V((sx*.5,-1.25,0));q=q+(t-j-h)*.6
    return R.to_4x4()
sh=(R2B@root)@V((1.5,.5,0));HAND=sh+V(v.get('hd',(.62,-.60,-.55))).normalized()*1.36;TIP=V(v.get('tip',(2.6,-.5,3.75)))+V((0,0,gz));u=(TIP-HAND).normalized();BUTT=TIP-u*7.65
ARMS={'Right Arm':aim('Right Arm',HAND),'Left Arm':aim('Left Arm',V((v['cx'],v['cy'],0))+V(v.get('rest',(1.55,-.95,1.75)))+V((0,0,gz)))}
W=person('StarterPlayer/StarterCharacter',root,{'Head':(v['hp'],v['hy'],0),'Right Arm':ARMS['Right Arm'],'Left Arm':ARMS['Left Arm'],'Left Leg':(74-lean,0,-7),'Right Leg':(70-lean,0,8)},v['face'])
hc=(R2B@W['Head'])@V((0,0,0));light('AREA',hc+V((3.2,-3.4,-.3)),hc,v.get('fk',85),(1,.56,.27),.8)
# ---------- log seat: one log of the game's log raft
raft=find('ReplicatedStorage/Deployables/Templates/LogRaft')
lg=[(np.asarray(P_[x]['size']),x) for x in desc(raft) if K[x]=='MeshPart'];lg=max(lg,key=lambda q:q[0].max()*(1 if sorted(q[0])[1]>.7 else 0));print('LOG',nm(lg[1]),lg[0].round(2));ls=lg[0];ax=int(np.argmax(ls));sl=part(lg[1],cf=np.eye(4));bpy.context.view_layer.update()
lx=V((0,0,0));lx[ax]=1;lw=(R2B.to_3x3()@lx).normalized();dirn=V((math.cos(math.radians(v['yaw'])),math.sin(math.radians(v['yaw'])),0));rq=lw.rotation_difference(dirn).to_matrix().to_4x4();th=v.get('lt',1.0)/np.sort(ls)[1];lc=V((v['cx'],v['cy'],0))-V((math.sin(math.radians(v['yaw'])),-math.cos(math.radians(v['yaw'])),0))*v.get('lb',.18);sl.matrix_world=TR((lc.x,lc.y,gz+v.get('lz',.10)))@TR(dirn*v.get('lo',.3))@rq@MX.Scale(th,4)@R2B
# ---------- the new stone spear + crab
dr=u;hand=BUTT
b4=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=D+'../ns/spear.fbx');sp=[o for o in bpy.data.objects if o not in b4 and o.type=='MESH'];k=7.65/1.54;q=dr.to_track_quat('Z','Y').to_matrix().to_4x4();Ms=TR(hand)@q@RZ(v.get('sr',70))@MX.Scale(k,4)@TR((0,0,.7143))
for o in sp:o.matrix_world=Ms@o.matrix_world
tip=Ms@V((.003,0,v.get('cz',.66)));r=find('ReplicatedStorage/HeldItems/raw_crab');cr=[x for x in desc(r) if K[x]=='MeshPart'][0];c=part(cr);s=v.get('crab',2.0);n_=V(v.get('cn',(-.10,-.90,.42))).normalized();f_=V((.25,0,1));f_=(f_-n_*f_.dot(n_)).normalized();x_=n_.cross(f_)
B_=MX((x_,n_,f_)).transposed().to_4x4();c.matrix_world=TR(tip+n_*.10*s)@B_@RY(v.get('cry',0))@MX.Scale(s,4)
light('AREA',tip+V((-1.2,-2.6,1.0)),tip,v.get('cl',70),(1,.62,.36),.7)
m=c.data.materials[0]=c.data.materials[0].copy();b=m.node_tree.nodes['Principled BSDF'];l=b.inputs['Base Color'].links[0].from_socket;h=nd(m.node_tree,'MixRGB',blend_type='MULTIPLY',i0=1.);m.node_tree.links.new(l,h.inputs[1]);h.inputs[2].default_value=(1.0,.27,.075,1);bc=nd(m.node_tree,'BrightContrast',i1=.10,i2=.12);m.node_tree.links.new(h.outputs[0],bc.inputs[0]);m.node_tree.links.new(bc.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.35
print('hand',[round(x,2) for x in hand],'tip',[round(x,2) for x in tip])
# ---------- campfire + our own simulated fire
F0=V((v['fx'],v['fy'],ground_h(v['fx'],v['fy'])-.05));O=model('ReplicatedStorage/Deployables/Templates/Campfire',TR(F0)@RZ(25)@MX.Scale(1.0,4),origin=(0,0,0))
cam=V(v['cam'])
def flame(i,off,st):
    H=v.get('fH',6.6);Wd=H*136/(180*1.35)*v.get('fW',1.25);n=(cam-F0);n.z=0;n.normalize();x=V((0,0,1)).cross(n);c=F0+n*off+V((0,0,.12));co=[c-x*Wd/2,c+x*Wd/2,c+x*Wd/2+V((0,0,H)),c-x*Wd/2+V((0,0,H))]
    m=bpy.data.materials.new('fl');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');a=nd(t,'AddShader');tr=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);im=nd(t,'TexImage',extension='CLIP');im.image=bpy.data.images.load(f'{D}fire/lay{i}.png');t.links.new(im.outputs[0],e.inputs[0]);se=nd(t,'SeparateColor');t.links.new(im.outputs[0],se.inputs[0]);iv=nd(t,'MapRange',i1=0.,i2=.22,i3=1.,i4=v.get('fop',.12));t.links.new(se.outputs[0],iv.inputs[0]);t.links.new(iv.outputs[0],tr.inputs[0]);t.links.new(tr.outputs[0],a.inputs[0]);t.links.new(e.outputs[0],a.inputs[1]);t.links.new(a.outputs[0],o.inputs[0]);p=mesh('fl',co,[(0,1,2,3)],m,np.array([(0,0),(1,0),(1,1),(0,1)]),False);p.visible_shadow=False;p.visible_diffuse=False;return p
flame(1,-.35,v['fire']*.8);flame(0,.55,v['fire']*v.get('ff',.8))
rr=random.Random(4)
em,t,b=nmat('ember');b.inputs['Emission Color'].default_value=(1,.27,.03,1);b.inputs['Emission Strength'].default_value=v.get('em',2.6);b.inputs['Base Color'].default_value=(0,0,0,1)
for i in range(34):
    z=rr.uniform(1.8,6.8);p=F0+V((rr.gauss(0,.35+.13*z)+.05*z,rr.gauss(0,.5),z));bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=rr.uniform(.010,.022),location=p);o=bpy.context.object;o.scale=(1,1,rr.uniform(1,3.2));o.rotation_euler=(rr.uniform(-.6,.6),rr.uniform(-.6,.6),0);o.data.materials.append(em);o.visible_shadow=False;o.visible_diffuse=False
for z,e,s in((1.0,.45,.45),(2.1,.38,.5),(3.4,.17,.6)):light('POINT',F0+V((0,-.1,z)),(0,0,0),v['fl']*e,tuple(v.get('fc',(1,.46,.15))),s)
# ---------- ship
if v['only']!='man' and v.get('shipon',1):
    sx,sy,sz=v['ship'];SH=TR((sx,sy,SEA+sz))@RZ(v['srz'])@MX.Scale(v['ss'],4);O=model('ServerStorage/PirateShip',SH,origin=(80,63.5,-1040))
    seen=set()
    for o in O:
        m=o.data.materials[0];n=o.name.split('.')[0]
        if ('sail' in n or n=='flag') and m.name not in seen:
            seen.add(m.name);t=m.node_tree;b=t.nodes['Principled BSDF'];ou=[x for x in t.nodes if x.type=='OUTPUT_MATERIAL'][0];tl=nd(t,'BsdfTranslucent');src=b.inputs['Base Color'].links[0].from_socket;t.links.new(src,tl.inputs[0]);b.inputs['Emission Strength'].default_value=v.get('se',.30);ec=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(src,ec.inputs[1]);ec.inputs[2].default_value=(.50,.68,1,1);t.links.new(ec.outputs[0],b.inputs['Emission Color']);mx=nd(t,'MixShader',i0=.45);t.links.new(b.outputs[0],mx.inputs[1]);t.links.new(tl.outputs[0],mx.inputs[2]);t.links.new(mx.outputs[0],ou.inputs[0])
        if n=='Glass':
            m=o.data.materials[0]=m.copy();b=m.node_tree.nodes['Principled BSDF'];b.inputs['Emission Color'].default_value=(1,.50,.16,1);b.inputs['Emission Strength'].default_value=14
    dk=lambda x,y,z:SH@(R2B@V((x-80,y-63.5,z+1040)))
    for x,y,z,e in((80,79,-1050,1.),(80,80,-1030,1.),(80,84,-1075,.7),(80,78,-1008,.6),(84,92,-1090,.5),(76,92,-1090,.5)):light('POINT',dk(x,y,z),(0,0,0),v.get('sl',5200)*e,(1,.50,.18),.8).data.specular_factor=.15
    for who,x,y,z,ry,ra,la,hd in v.get('crew',[('Captain',81.8,75.2,-1008.6,232,(172,0,-10),(-12,0,-16),(4,14,0)),('Swordsman',84.6,74.8,-1012.4,240,(120,0,-14),(-20,0,-14),(4,12,0)),('Swordsman',87.2,74.3,-1017,245,(165,0,-16),(25,0,-22),(4,12,0)),('Marksman',89.2,73.8,-1023.5,245,(88,0,-6),(70,0,16),(4,10,0))]):
        q='ServerStorage/PirateCrew/'+who;hr=[c for c in CH[find(q)] if nm(c)=='Head'][0];fd=[c for c in CH[hr] if K[c]=='Decal'][0];person(q,R2B.inverted()@SH@TR(-(R2B@V((80,63.5,-1040))))@R2B@TR((x,y+3,z))@RY(ry),{'Right Arm':ra,'Left Arm':la,'Head':hd},idn(P_[fd].get('TextureContent')),bev=.06)
    for x,y,z,e in((91,82,-1003,.75),(98,80,-1019,.8),(103,80,-1040,.8),(100,74,-1062,.6)):light('POINT',dk(x,y,z),(0,0,0),v.get('hl',7000)*e,(1,.50,.17),1.).data.specular_factor=.12
    fc=SH@V((0,0,42));light('AREA',fc+V((-70,-95,20)),fc,v.get('sf',90000),(.62,.78,1),40).data.specular_factor=.1
for who,x,y,d,ra,la,hd in v.get('shore',[]):
    q='ServerStorage/PirateCrew/'+who;hr=[c for c in CH[find(q)] if nm(c)=='Head'][0];fd=[c for c in CH[hr] if K[c]=='Decal'][0];zz=max(ground_h(x,y),SEA-.8);person(q,TR((x,zz+3,-y))@fwd(d),{'Right Arm':ra,'Left Arm':la,'Head':hd},idn(P_[fd].get('TextureContent')),bev=.08)
    light('AREA',(x+3.2,y-5,zz+5),(x,y,zz+4),v.get('shl',420),(1,.55,.25),1.5);light('AREA',(x-2.5,y+4,zz+8),(x,y,zz+4.5),v.get('shr',500),(.5,.7,1),1.5)
# ---------- beach, sea, sky
foot=[]
for i in range(9):foot.append((v['cx']-2.2-i*1.05,2.2+i*1.5+(.42 if i%2 else -.42),.42,.10))
sand(-46,46,-9.4,44,460,430,foot);ocean(res=14,rep=(9,7),y=13,scale=.5)
MO=V(v['moon']);k_=v.get('sky',.42);sky(MO,v['mr'],*[tuple(x*k_ for x in c) for c in((.005,.009,.045),(.018,.045,.15),(.05,.12,.27),(.10,.19,.40))]);light('SUN',MO*50,(0,0,0),v.get('ms',2.1),(.55,.72,1),.012).data.specular_factor=.25
light('AREA',(1.5,-9,1.2),(1,0,1.2),v.get('fill',90),(1,.62,.38),4)
light('AREA',(5,7,7.5),(v['cx'],0,3.4),v.get('rim2',900),(.50,.70,1),2)
light('AREA',(-9,5.5,8),(v['cx'],0,3),v.get('rim',520),(.42,.62,1),3)
if v['only']!='man' and v.get('rafton',1):
    rf=find('ReplicatedStorage/Deployables/Templates/LogRaft');rx,ry,rz_=v.get('raft',(8.6,9.5,28));model(rf,TR((rx,ry,v.get('raftz',ground_h(rx,ry)+.35)))@RZ(rz_)@RY(v.get('rt',[4,-5])[0])@RX(v.get('rt',[4,-5])[1]),origin=(89,64.6,-938))
    if v.get('rl'):light('AREA',(rx+2,ry-9,5),(rx,ry,.5),v['rl'],(1,.52,.22),3)
if v['palms'] and v['only']!='man':
    T_='ServerStorage/Nature/JungleTemplates/'
    base={'UnderPalm1':(-576,-1,-2),'UnderPalm2':(-598,-1,-2),'JunglePalm1':(-491,-1,-3),'JunglePalm2':(-521,-1,-7),'JunglePalm3':(-550,-1,2)}
    for n,x,y,z,rz,s in v.get('pl',[('UnderPalm2',-10.5,9,-1.2,30,1.),('UnderPalm1',-15,14,-1,200,1.05),('JunglePalm2',-25,30,-2,80,.8),('UnderPalm2',12.2,6.5,-1.5,160,1.05)]):
        c=[P_[k_]['CFrame'][:3,3] for k_ in CH[find(T_+n)] if K[k_]=='MeshPart' and 'Bark' in nm(k_)][0];model(T_+n,TR((x,y,z))@RZ(rz)@MX.Scale(s,4),origin=(c[0],0,c[2]))
camera(cam,v['to'],v['lens'],focus=(cam-V((v['cx'],v['cy'],3))).length,f=v.get('fst',7.))
render(D+v['out'],v['w'],v['h'],v['spp'],v['exp'])
