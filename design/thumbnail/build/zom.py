exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read());exec(open(D+'people.py').read())
v=dict(w=960,h=540,spp=12,out='z1.png',cam=(1.1,-9.4,2.7),to=(.35,1,3.45),lens=36,hx=-1.75,hy_=0,hd=122,zx=2.25,zy=2.5,zd=-30,zl=-15,exp=0.,sun=(.045,1,.10),key=200,face=120,rimw=1500,fst=5.6,tip=(1.62,1.35,3.35),grip=(-.75,-.62,2.95),torch=(-1.15,1.75,5.05),tl=2600)
v.update(json.loads(sys.argv[1]) if len(sys.argv)>1 else {})
Z='ServerStorage/ZombieSpawn/Zombies/Zombie %d'
def fid(p):r=find(p);h=[c for c in CH[r] if nm(c)=='Head'][0];return idn(P_[[c for c in CH[h] if K[c]=='Decal'][0]].get('TextureContent'))
def aim(root,side,target,reach=1.25):
    t=(R2B@root).inverted()@V(target);sx=1 if side=='Right Arm' else -1;j=V((sx,.5,0));q=(t-j)
    for _ in range(8):
        R=V((0,-1,0)).rotation_difference(q.normalized()).to_matrix();h=R@V((sx*.5,-reach,0));q=q+(t-j-h)*.6
    return R.to_4x4()
# hero, seen from behind, holds the zombie off with the shaft
hr=TR((v['hx'],0,-v['hy_']))@fwd(v['hd'])@TR((0,2,0))@RZ(v.get('hroll',0))@RX(v.get('hl',-9))@TR((0,1,0))
B,G=V(v['tip']),V(v['grip'])
if v.get('armdir'):
    dl=((R2B@hr).inverted().to_3x3()@V(v['armdir'])).normalized();Rm=V((0,-1,0)).rotation_difference(dl).to_matrix();G=(R2B@hr)@(V((1,.5,0))+Rm@V((.5,-1.22,0)));print('GRIP',[round(q,2) for q in G])
if v.get('armdirL'):
    dl=((R2B@hr).inverted().to_3x3()@V(v['armdirL'])).normalized();Rm=V((0,-1,0)).rotation_difference(dl).to_matrix();G=(R2B@hr)@(V((-1,.5,0))+Rm@V((-.5,-1.22,0)));u=(B-G).normalized();hc=(R2B@hr)@V((0,1.5,0));q=G+u*(hc-G).dot(u);print('GRIP',[round(x,2) for x in G],'HEAD',[round(x,2) for x in hc],'NEAREST',round((q-hc).length,2),[round(x,2) for x in q])
ARM_=None
if v.get('keeparm'):
    ARM_=aim(hr,'Right Arm',V(v['keeparm']));ax3=(ARM_.to_3x3()@V((0,-1,0)));pv=ax3.cross(V((0,1,0))).normalized();ARM_=MX.Rotation(math.radians(v.get('atilt',0)),4,pv)@ARM_
    G=(R2B@hr)@(V((1,.5,0))+ARM_.to_3x3()@V((.5,-1.3+v.get('gb',0),0)));print('FIST',[round(q,2) for q in G],'TAIL',[round(q,2) for q in B-(B-G).normalized()*7.65])
u=(B-G).normalized()
person('StarterPlayer/StarterCharacter',hr,{'Head':(v.get('hhx',3),v.get('hhy',10),0),'Right Arm':ARM_ if ARM_ is not None else aim(hr,'Right Arm',G if not v.get('lefty') else V(v['ra'])),'Left Arm':aim(hr,'Left Arm',V(v.get('ha',(-.2,2.6,3.9))) if not v.get('lefty') else G),'Left Leg':tuple(v.get('hll',(26,0,-4))),'Right Leg':tuple(v.get('hrl',(-26,0,4)))},'1928771830')
b4=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=D+'../ns/spear.fbx');sp=[o for o in bpy.data.objects if o not in b4 and o.type=='MESH'];k=7.65/1.54;Ms=TR(B-u*7.65)@u.to_track_quat('Z','Y').to_matrix().to_4x4()@RZ(v.get('sr',95))@MX.Scale(k,4)@TR((0,0,.7143))
for o in sp:o.matrix_world=Ms@o.matrix_world
# the zombie
zr=TR((v['zx'],0,-v['zy']))@fwd(v['zd'])@TR((0,2,0))@RX(v['zl'])@TR((0,1,0))
person(Z%2,zr,{'Head':(v.get('zhx',9),v.get('zhy',2),v.get('zhr',7)),'Right Arm':aim(zr,'Right Arm',v.get('zr',(-.05,.75,4.25))),'Left Arm':aim(zr,'Left Arm',v.get('zlft',(3.3,.1,4.55))),'Left Leg':(v.get('zll',4),0,0),'Right Leg':(v.get('zrl',14),0,0)},fid(Z%2))
lm_,t_,b_=nmat('hip');b_.inputs['Base Color'].default_value=(.045,.006,.006,1);b_.inputs['Roughness'].default_value=.9
for n_ in('Left Leg','Right Leg'):
    q_=[o for o in bpy.data.objects if o.name.split('.')[0]==n_][-1];q_.data.materials.clear();q_.data.materials.append(lm_)
MAIN=[o for o in bpy.data.objects if o.type=='MESH']
for n,x,y,d,la,ra,ln in v.get('crowd',[(1,5.6,10.5,-14,(120,0,14),(95,0,-10),-10),(3,-4.4,12.5,14,(100,0,16),(130,0,-14),-12),(2,9.2,15.5,-24,(110,0,10),(140,0,-12),-8),(3,.3,17,-4,(130,0,18),(90,0,-10),-10),(1,-8.5,18,20,(100,0,10),(120,0,-10),-10)]):
    q=TR((x,0,-y))@fwd(d)@TR((0,2,0))@RX(ln)@TR((0,1,0));person(Z%n,q,{'Left Arm':la,'Right Arm':ra,'Head':(8,4,6),'Left Leg':(28,0,0),'Right Leg':(-24,0,0)},fid(Z%n),hat=False)
if v.get('fire'):
    fx_,fy_,fs_,fh_=v['fire']
# jungle edge in the fog, his wall and torches behind him
def gh(x,y):return .10*fbm(x,y,.16,3,1)+.03*fbm(x,y,.8,2,3)
xs=np.linspace(-45,45,300);ys=-7+97*np.linspace(0,1,260)**1.9;co=[(x,y,gh(x,y)) for y in ys for x in xs];q_=np.arange(300*260).reshape(260,300);f_=np.stack([q_[:-1,:-1],q_[:-1,1:],q_[1:,1:],q_[1:,:-1]],-1).reshape(-1,4)
m,t,b=nmat('mud');g=nd(t,'TexCoord');n1=nd(t,'TexNoise',i2=.55,i3=8.,i4=.62);n2=nd(t,'TexNoise',i2=9.,i3=6.);[t.links.new(g.outputs['Object'],q.inputs[0]) for q in(n1,n2)];r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.38;e[0].color=(.055,.040,.022,1);e[1].position=.62;e[1].color=(.075,.095,.030,1);t.links.new(n1.outputs[0],r.inputs[0]);t.links.new(r.outputs[0],b.inputs['Base Color']);ro=nd(t,'MapRange',i1=.4,i2=.6,i3=.35,i4=.9);t.links.new(n1.outputs[0],ro.inputs[0]);t.links.new(ro.outputs[0],b.inputs['Roughness']);u_=nd(t,'Bump',i0=.7);u_.inputs['Distance'].default_value=.08;t.links.new(n2.outputs[0],u_.inputs['Height']);t.links.new(u_.outputs[0],b.inputs['Normal']);mesh('mud',co,f_,m)
rg=np.random.default_rng(2);N=26000;gx=rg.uniform(-16,16,N);gy=-4+26*rg.random(N)**1.3;keep=np.array([fbm(x,y,.35,2,9)>-.12 for x,y in zip(gx,gy)]);gx,gy=gx[keep],gy[keep];N=len(gx);h_=rg.uniform(.22,.75,N);an=rg.uniform(0,6.28,N);wd=.028+.02*rg.random(N);ln=rg.normal(0,.22,(N,2));gz=np.array([gh(x,y) for x,y in zip(gx,gy)]);dx,dy=np.cos(an)*wd,np.sin(an)*wd
vv=np.stack([np.stack([gx-dx,gy-dy,gz],1),np.stack([gx+dx,gy+dy,gz],1),np.stack([gx+dx*.6+ln[:,0]*.4,gy+dy*.6+ln[:,1]*.4,gz+h_*.6],1),np.stack([gx-dx*.6+ln[:,0]*.4,gy-dy*.6+ln[:,1]*.4,gz+h_*.6],1),np.stack([gx+ln[:,0],gy+ln[:,1],gz+h_],1)],1).reshape(-1,3);i_=np.arange(N)*5;me=bpy.data.meshes.new('grass');me.from_pydata(vv.tolist(),[],np.stack([i_,i_+1,i_+2,i_+3],1).tolist()+np.stack([i_+3,i_+2,i_+4],1).tolist());m,t,b=nmat('grass');b.inputs['Base Color'].default_value=(.085,.13,.030,1);b.inputs['Roughness'].default_value=.6;me.materials.append(m);link(bpy.data.objects.new('grass',me))
def put(path,x,y,z,rz,s=1.):
    r=find(path);A=[]
    for k_ in desc(r):
        if K[k_]=='MeshPart':
            sz=np.asarray(P_[k_]['size'])/2;M_=P_[k_]['CFrame'];A+=[(M_@np.array([sz[0]*a,sz[1]*b_,sz[2]*c_,1]))[:3] for a in(1,-1) for b_ in(1,-1) for c_ in(1,-1)]
    A=np.array(A);lo,hi=A.min(0),A.max(0);bk=[P_[k_]['CFrame'][:3,3] for k_ in CH[r] if K[k_]=='MeshPart' and 'Bark' in nm(k_)];o_=(bk[0][0],lo[1],bk[0][2]) if bk else ((lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2);print(nm(r),(hi-lo).round(1));return model(r,TR((x,y,z))@RZ(rz)@MX.Scale(s,4),origin=o_)
DT='ReplicatedStorage/Deployables/Templates/';T_='ServerStorage/Nature/JungleTemplates/'
for x,y,rz in v.get('wall',[(-9.2,7.6,24),(-15.5,4.6,26)]):put(DT+'HighWoodWall',x,y,-.3,rz)
def flame(FT,i,off,st,H=2.2):
    Wd=H*136/(180*1.35)*1.15;n=(V(v['cam'])-FT);n.z=0;n.normalize();x=V((0,0,1)).cross(n);c=FT+n*off+V((0,0,-.42));co=[c-x*Wd/2,c+x*Wd/2,c+x*Wd/2+V((0,0,H)),c-x*Wd/2+V((0,0,H))]
    m=bpy.data.materials.new('fl');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');a=nd(t,'AddShader');q=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);im=nd(t,'TexImage',extension='CLIP');im.image=bpy.data.images.load(f'{D}fire/lay{i}.png');L=t.links.new;L(im.outputs[0],e.inputs[0]);se=nd(t,'SeparateColor');L(im.outputs[0],se.inputs[0]);iv=nd(t,'MapRange',i1=0.,i2=.22,i3=1.,i4=.10);L(se.outputs[0],iv.inputs[0]);L(iv.outputs[0],q.inputs[0]);L(q.outputs[0],a.inputs[0]);L(e.outputs[0],a.inputs[1]);L(a.outputs[0],o.inputs[0]);p=mesh('fl',co,[(0,1,2,3)],m,np.array([(0,0),(1,0),(1,1),(0,1)]),False);p.visible_shadow=False;p.visible_diffuse=False

if v.get('fire'):
    model('ReplicatedStorage/Deployables/Templates/Campfire',TR((fx_,fy_,-.05))@RZ(25)@MX.Scale(fs_,4),origin=(0,0,0));FF=V((fx_,fy_,.35));flame(FF,1,-.3,5.,fh_);flame(FF,0,.5,4.,fh_)
    for z,e in((1.2,.5),(2.6,.5)):light('POINT',FF+V((0,-.2,z)),(0,0,0),v.get('fp',3500)*e,(1,.42,.12),.5)
    rr=random.Random(5);em,t,b=nmat('ember');b.inputs['Emission Color'].default_value=(1,.27,.03,1);b.inputs['Emission Strength'].default_value=3.;b.inputs['Base Color'].default_value=(0,0,0,1)
    for i in range(70):
        p=FF+V((rr.gauss(0,2.4),rr.gauss(-1.5,1.6),rr.uniform(.8,6.5)));bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=rr.uniform(.010,.026),location=p);o=bpy.context.object;o.scale=(1,1,rr.uniform(1,3.5));o.rotation_euler=(rr.uniform(-.9,.9),rr.uniform(-.9,.9),0);o.data.materials.append(em);o.visible_shadow=False
for x,y in v.get('torches',[(-5.4,8.6),(-12.4,4.4)]):
    O_=put(DT+'GroundTorch',x,y,-.05,30);bpy.context.view_layer.update();tz=max((o.matrix_world@V(c)).z for o in O_ for c in o.bound_box);F_=V((x,y,tz-.25));flame(F_,1,-.1,5.);flame(F_,0,.2,4.);light('POINT',F_+V((0,-.4,.8)),(0,0,0),v.get('tl',900),(1,.42,.12),.4)
for n,x,y,z,rz,s in v.get('pl',[('JungleTree1',9,21,-.5,40,.9),('JungleTree2',-6,26,-.5,120,.9),('JunglePalm1',15,18,-.8,10,.7),('JungleTree3',21,32,-.5,200,1.),('JunglePalm3',3.2,30,-.8,80,.8),('JungleTree1',-16,34,-.5,10,1.),('JungleShrub1',7.8,9.5,-.2,30,1.),('JungleShrub2',12,12,-.2,90,1.1),('UnderPalm3',-3.6,15,-.3,60,.7),('JungleTree2',30,44,-.5,0,1.1),('JungleTree3',9,48,-.5,80,1.1)]):
    try:put(T_+n,x,y,z,rz,s)
    except Exception as e_:print('SKIP',n,e_)
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;t=w.node_tree;bg=t.nodes['Background'];g=nd(t,'TexCoord');sp_=nd(t,'SeparateXYZ');t.links.new(g.outputs['Generated'],sp_.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;FC=v.get('fog',(.40,.50,.51));e[0].position=0;e[0].color=(*FC,1);e[1].position=.75;e[1].color=(*v.get('top',(.10,.14,.17)),1);q=e.new(.22);q.color=(*v.get('mid',(.27,.35,.38)),1);t.links.new(sp_.outputs[2],r.inputs[0]);mp=nd(t,'Mapping');mp.inputs['Scale'].default_value=(1.6,1.6,4.);t.links.new(g.outputs['Generated'],mp.inputs[0]);n=nd(t,'TexNoise',i2=1.5,i3=8.,i4=.6);t.links.new(mp.outputs[0],n.inputs[0]);mr_=nd(t,'MapRange',i1=.3,i2=.7,i3=.62,i4=1.35);t.links.new(n.outputs[0],mr_.inputs[0]);mm=nd(t,'VectorMath',operation='SCALE');t.links.new(r.outputs[0],mm.inputs[0]);t.links.new(mr_.outputs[0],mm.inputs['Scale']);t.links.new(mm.outputs[0],bg.inputs[0]);bg.inputs[1].default_value=v.get('sky',.95)
def fogall(col,dens,start):
    for m in bpy.data.materials:
        if not m.node_tree or m.name.startswith(('fl','ember')):continue
        t=m.node_tree;ou=[x for x in t.nodes if x.type=='OUTPUT_MATERIAL'];pr=t.nodes.get('Principled BSDF')
        if not ou or not pr or not ou[0].inputs[0].links:continue
        L=t.links.new;src=ou[0].inputs[0].links[0].from_socket;al=pr.inputs['Alpha'].links[0].from_socket if pr.inputs['Alpha'].links else None
        if al:t.links.remove(pr.inputs['Alpha'].links[0]);pr.inputs['Alpha'].default_value=1
        cd=nd(t,'CameraData');su=nd(t,'Math',operation='SUBTRACT',i1=start);L(cd.outputs['View Distance'],su.inputs[0]);mx0=nd(t,'Math',operation='MAXIMUM',i1=0.);L(su.outputs[0],mx0.inputs[0]);mu=nd(t,'Math',operation='MULTIPLY',i1=-dens);L(mx0.outputs[0],mu.inputs[0]);ex=nd(t,'Math',operation='EXPONENT');L(mu.outputs[0],ex.inputs[0]);iv=nd(t,'Math',operation='SUBTRACT',i0=1.);L(ex.outputs[0],iv.inputs[1]);lp=nd(t,'LightPath');cm=nd(t,'Math',operation='MULTIPLY');L(iv.outputs[0],cm.inputs[0]);L(lp.outputs[0],cm.inputs[1])
        em=nd(t,'Emission',i1=1.);em.inputs[0].default_value=(*col,1);ms=nd(t,'MixShader');L(cm.outputs[0],ms.inputs[0]);L(src,ms.inputs[1]);L(em.outputs[0],ms.inputs[2]);fin=ms.outputs[0]
        if al:tr=nd(t,'BsdfTransparent');m2=nd(t,'MixShader');L(al,m2.inputs[0]);L(tr.outputs[0],m2.inputs[1]);L(fin,m2.inputs[2]);fin=m2.outputs[0]
        L(fin,ou[0].inputs[0])
fogall(v.get('fog',(.40,.50,.51)),v.get('fd',.048),v.get('fs',12.5))
zh=V((v['zx']-.1,v['zy']-.8,4.4));light('AREA',tuple(v.get('kp',(-1.0,-5.5,5.6))),V(v.get('kt',zh)),v['key'],tuple(v.get('kc',(1,.94,.86))),1.6);light('AREA',(.4,-1.8,5.2),zh,v['face'],(1,.90,.78),.7);light('AREA',(-4.6,2.8,6.4),(v['hx'],0,4.4),v['rimw'],tuple(v.get('r1c',(1,.62,.32))),1.2);light('AREA',(5.4,5.2,7.0),zh,v['rimw']*v.get('r2',1.),(.80,.92,1),1.4)
rc=bpy.data.collections.new('main')
for o in MAIN:
    if not o.get('norim'):rc.objects.link(o)
for o in bpy.data.objects:
    if o.type=='LIGHT' and o.data.type=='AREA' and min(abs(o.data.energy-v['rimw']),abs(o.data.energy-v['rimw']*v.get('r2',1.)))<1:o.light_linking.receiver_collection=rc
c=V(v['cam']);camera(c,v['to'],v['lens'],roll=v.get('roll',0),focus=(zh-c).length,f=v['fst']);render(D+v['out'],v['w'],v['h'],v['spp'],v['exp'])
