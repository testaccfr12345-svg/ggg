exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read());exec(open(D+'people.py').read());exec(open(D+'rig.py').read())
v=dict(w=800,h=450,spp=14,out='d1.png',cam=(0,0,3.5),pitch=5.,lens=30,roll=0,exp=.15,fst=6.,bh=(.62,.36,6.1),byaw=-34,kind='BearWild',man=(.20,.46,6.6),md=50,mh=(2,-14,0),mlean=-10,tip=(.405,.50,6.3),fist=(.27,.78,5.7),fire=(.47,7.4,1.,5.4),fp=1500,fe=2.0,sky=(.008,.024,.085),hor=(.022,.065,.20),nem=24,seed=4,key=150,kp=(-1.4,-3.,-3.2),fill=70,rim=700,rp=(2.6,3.,2.2),mk=110,mr=350,face='1928771830',pl=[('JunglePalm1',.045,30,-.8,30,.55)],
 pose={'Root_M':(58,0,0),'Hip_R':(-56,0,0),'Hip_L':(-56,0,0),'Spine2_M':(-10,0,0),'Spine3_M':(-12,0,0),'Chest_M':(-12,0,0),'Neck_M':(-12,4,0),'Neck1_M':(-10,4,0),'Neck2_M':(-8,4,0),'Head_M':(-2,6,8),'Jaw_M':(-40,0,0),'Shoulder_L':(58,0,-38),'Elbow_L':(36,0,0),'Wrist_L':(-6,0,0),'Shoulder_R':(-10,0,10),'Elbow_R':(20,0,0)})
u_=json.loads(sys.argv[1]) if len(sys.argv)>1 else {};u0=set(u_.get('pose',{}));ps=dict(v['pose'],**{k:tuple(q) for k,q in u_.pop('pose',{}).items()});v.update(u_);v['pose']=ps if not v.get('fresh') else {k:q for k,q in ps.items() if k in u0}
c=V(v['cam']);CR=MX.Rotation(math.radians(90+v['pitch']),4,'X')@MX.Rotation(math.radians(v['roll']),4,'Z');f_=v['lens']
def unproj(x,y,d):return (TR(c)@CR)@V(((x-.5)*36/f_*d,(.5-y)*20.25/f_*d,-d))
def proj(p):q=(TR(c)@CR).inverted()@V(p);return .5+q.x/-q.z*f_/36,.5-q.y/-q.z*f_/20.25,-q.z
# bear: moved so that the middle of the head lands on the wanted spot
r=find('ServerStorage/AnimalSpawn/Templates/SKM_Bear_Animations');x=[q for q in desc(r) if K[q]=='MeshPart' and nm(q)==v['kind']][0];i=idn(P_[x].get('MeshContent') or P_[x].get('MeshId'));o=part(x);o.data=o.data.copy();c0=P_[x]['CFrame'][:3,3];Tm=RZ(180+v['byaw'])@R2B@TR(-V(c0))@MX(P_[x]['CFrame'].tolist())
J_=pose_mesh(o,i,v['pose']);nms,par_,pos_,W_=readskin(i);hd=[nms.index(q) for q in('Head_M','Jaw_M','Eye_R','Eye_L','Ear_R','Ear_L','Ear2_R','Ear2_L','Ear3_R','Ear3_L')];hv=[k for k in range(len(W_)) if W_[k,hd].sum()>.6];pts=[Tm@V(o.data.vertices[k].co) for k in hv];HC=sum(pts,V())/len(pts);o.matrix_world=TR(unproj(*v['bh'])-HC)@Tm;
if v.get('stand'):bpy.context.view_layer.update();lw=min((o.matrix_world@q.co).z for q in o.data.vertices);hw=o.matrix_world@V(J_['Root_M']);o.matrix_world=TR(V((v['stand'][0]-hw.x,v['stand'][1]-hw.y,v['stand'][2]-lw)))@o.matrix_world;bpy.context.view_layer.update()
B=o;HD=o.matrix_world@V(J_['Head_M'])
from scipy.optimize import minimize
def fk(pose,b_):
    nm_,pr,ps_,_w=SKN;ch=[];q=nm_.index(b_)
    while q>=0:ch.append(q);q=pr[q]
    M=MX.Identity(4)
    for q in reversed(ch):
        e=pose.get(nm_[q],(0,0,0));cc=V(ps_[q]);M=M@TR(cc)@(RY(e[1])@RX(e[0])@RZ(e[2]))@TR(-cc)
    return M@V(ps_[nm_.index(b_)])
if v.get('grip'):
    SKN=readskin(i);V0=_mc[i][0];mn_,mx_=V0.min(0),V0.max(0);src=part(x);ex_=np.array([q.co for q in src.data.vertices]);bpy.data.objects.remove(src);en_,sc_=ex_.min(0),(mx_-mn_)/(ex_.max(0)-ex_.min(0));w2m=lambda p:V((np.array(o.matrix_world.inverted()@V(p))-en_)*sc_+mn_)
    base=sum(v['pose'].get(q,(0,0,0))[0] for q in('Root_M','RootPart1_M','RootPart2_M','Spine1_M','Spine2_M','Spine3_M','Chest_M'))
    for sd,tg in v['grip'].items():
        T_g=w2m(tg);sg=1 if sd=='R' else -1
        def mk(a):return {f'Shoulder_{sd}':(a[0],0,a[1]),f'Elbow_{sd}':(a[2],0,0),f'Wrist_{sd}':(v.get('pawdown',-22)-base-a[0]-a[2],v.get('pawyaw',0)*sg,0)}
        def cost(a):q=dict(v['pose']);q.update(mk(a));return (fk(q,f'Wrist_{sd}')-T_g).length_squared/50+.002*max(0,-a[2])**2+.002*max(0,a[2]-95)**2+.0004*a[1]**2
        best=min((minimize(cost,a0,method='Nelder-Mead',options=dict(maxiter=600)) for a0 in((40,6*sg,20),(70,6*sg,50),(10,10*sg,60))),key=lambda q:q.fun);v['pose'].update(mk(best.x));print('GRIP',sd,best.x.round(0),round(math.sqrt((fk(v['pose'],f'Wrist_{sd}')-T_g).length_squared)*.0435,2))
    mw=o.matrix_world.copy();bpy.data.objects.remove(o);o=part(x);o.data=o.data.copy();J_=pose_mesh(o,i,v['pose']);o.matrix_world=mw;B=o;bpy.context.view_layer.update()
def box(vs):q=[proj(o.matrix_world@V(o.data.vertices[k].co)) for k in vs];return [round(100*z) for z in(min(a[0] for a in q),max(a[0] for a in q),min(a[1] for a in q),max(a[1] for a in q))]
pw=[nms.index(q) for q in nms if q.endswith('_L') and 'Finger' in q and '1_L' in q or q in('Wrist_L',)];print('HEADBOX',box(hv),'WRIST',[round(100*q) for q in proj(o.matrix_world@V(J_['Wrist_L']))[:2]],'BEAR LOW',round(min((o.matrix_world@V(q.co)).z for q in o.data.vertices),2))
# mouth gets its own object so the red stays red
m0=o.data.materials[0];im=[n.image for n in m0.node_tree.nodes if n.type=='TEX_IMAGE' and n.image][0];iw,ih=im.size;px=np.empty(iw*ih*4,'f4');im.pixels.foreach_get(px);px=px.reshape(ih,iw,4);ul=o.data.uv_layers[0].data;mf=[]
for p in o.data.polygons:
    uv=np.mean([ul[l].uv[:] for l in p.loop_indices],0)%1;q=px[int(uv[1]*(ih-1)),int(uv[0]*(iw-1))]
    if (q[0]>.30 and q[1]<.45*q[0] and q[2]<.5*q[0]) or (q[:3].min()>.55 and proj(o.matrix_world@p.center)[2]<20 and all(k in set(hv) for k in p.vertices)):mf.append(p.index)
print('MOUTH faces',len(mf),'of',len(o.data.polygons))
o2=o.copy();o2.data=o.data.copy();link(o2)
for ob,keep in((o,False),(o2,True)):
    bm=bmesh.new();bm.from_mesh(ob.data);bm.faces.ensure_lookup_table();S_=set(mf);bmesh.ops.delete(bm,geom=[q for q in bm.faces if (q.index in S_)!=keep],context='FACES');bm.to_mesh(ob.data);bm.free()
mm=m0.copy();o2.data.materials[0]=mm;t=mm.node_tree;b=t.nodes['Principled BSDF'];s_=b.inputs['Base Color'].links[0].from_socket;mq=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(s_,mq.inputs[1]);mq.inputs[2].default_value=(*v.get('mdk',(1,1,1)),1);t.links.new(mq.outputs[0],b.inputs['Base Color']);t.links.new(mq.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=v.get('me',.25);b.inputs['Roughness'].default_value=.4
b=m0.node_tree.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=.62
if v.get('fur',1)!=1:
    t=m0.node_tree;s_=b.inputs['Base Color'].links[0].from_socket;q=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(s_,q.inputs[1]);q.inputs[2].default_value=(*[v['fur']*z for z in(1,.92,.84)],1);t.links.new(q.outputs[0],b.inputs['Base Color'])
MOUTH=o2
# caveman
def aim(root,side,target,reach=1.25):
    t=(R2B@root).inverted()@V(target);sx=1 if side=='Right Arm' else -1;j=V((sx,.5,0));q=(t-j)
    for _ in range(8):
        R=V((0,-1,0)).rotation_difference(q.normalized()).to_matrix();h=R@V((sx*.5,-reach,0));q=q+(t-j-h)*.6
    return R.to_4x4()

CAMV=c.copy()
def mat3(x,y,z):return MX(((x[0],y[0],z[0],0),(x[1],y[1],z[1],0),(x[2],y[2],z[2],0),(0,0,0,1)))
UP=V((0,0,1));B2R=R2B.inverted();HS=[];MEN=[]
def prone(pth,fc_,hx,hy,ang,prop,hyaw,hpit,hroll,ra,la,legs):
    """lies on the belly; ang = direction the head points to (0 = to the camera, 90 = screen right); prop = chest lifted"""
    d=V((math.sin(math.radians(ang)),-math.cos(math.radians(ang)),0));p_=math.radians(prop);y=(d*math.cos(p_)+UP*math.sin(p_)).normalized();x=d.cross(UP).normalized();z_=x.cross(y);RT=mat3(x,y,z_);hip=V((hx,hy,.52))-d*2.2;root=B2R@TR(hip+y*1.0)@RT
    f=V((math.sin(math.radians(hyaw)),-math.cos(math.radians(hyaw)),0));hp=math.radians(hpit);f=(f*math.cos(hp)+UP*math.sin(hp)).normalized();xx=f.cross(UP).normalized();xx.normalize();yy=xx.cross(f).normalized();HR=mat3(xx,yy,-f)@RZ(hroll);E=root.to_3x3().inverted()@(B2R.to_3x3()@HR.to_3x3());b4=set(bpy.data.objects)
    ps={'Head':E.to_4x4(),'Right Arm':aim(root,'Right Arm',V(ra)),'Left Arm':aim(root,'Left Arm',V(la)),'Left Leg':(-prop+legs[0],0,-7),'Right Leg':(-prop+legs[1],0,7)};wr=v.get('wear') if 'Caveman 2' in pth else None;globals().pop('HEADE',None)
    if v.get('round') and 'Caveman 2' in pth:globals()['HEADE']=v['round']
    bd=v.get('beard') if 'Caveman 2' in pth and not wr else None;W=person(pth,root,ps,fc_,hat=not(bd or wr or (v.get('bare') and 'Caveman 2' in pth)))
    if wr:
        OF=json.load(open(D+'offsets.json'))
        for p_ in wr:
            for c_ in CH[find('ServerStorage/AvatarParts/'+p_)]:
                k_=OF.get(p_+'/'+nm(c_))
                if k_ and k_['off']:o_=part(c_);wa=v.get('wear_at',{}).get(p_);o_.matrix_world=R2B@W[k_['host']]@((TR((0,wa[0],wa[1]))@RY(wa[2])) if wa else MX(k_['off']))
    if bd:
        for c_ in CH[find('ServerStorage/AvatarParts/Man/Beard/'+bd[0])]:o_=part(c_);o_.matrix_world=R2B@W['Head']@TR((0,bd[1],bd[2]))
    if wr and any('Hair/' in p_ for p_ in wr): # HASHAIR
        import collections as cl
        bpy.context.view_layer.update();new=[q for q in bpy.data.objects if q not in b4 and q.type=='MESH'];HI=(R2B@W['Head']).inverted();BX=[((R2B@W[p_]).inverted(),h_) for p_,h_ in(('Torso',(1.,1.,.5)),('Left Arm',(.5,1.,.5)),('Right Arm',(.5,1.,.5)))]
        inb=lambda p:any(all(abs(z_)<h_[a_]-.015 for a_,z_ in enumerate(M_@p)) for M_,h_ in BX)
        hr_=[q for q in new if q.name.split('.')[0]=='hair'][0];P3=[hr_.matrix_world@w_.co for w_ in hr_.data.vertices];ky=[tuple(round(z_,4) for z_ in p) for p in P3];ad=cl.defaultdict(set)
        for e_ in hr_.data.edges:a_,b_=(ky[z_] for z_ in e_.vertices);ad[a_].add(b_);ad[b_].add(a_)
        ins={k_:inb(V(k_)) for k_ in set(ky)};top={k_:(HI@V(k_)).y for k_ in ins};seen=set();keep=set();nl=0
        for k_ in ins:
            if k_ in seen:continue
            st=[k_];isl=[];seen.add(k_)
            while st:
                x_=st.pop();isl.append(x_)
                for y_ in ad[x_]:
                    if y_ not in seen:seen.add(y_);st.append(y_)
            ok_=[z_ for z_ in isl if not ins[z_]]
            if not ok_:continue
            nl+=1;s0=max(ok_,key=lambda z_:top[z_]);st=[s0];keep.add(s0)
            while st:
                for y_ in ad[st.pop()]:
                    if y_ not in keep and not ins[y_]:keep.add(y_);st.append(y_)
        from scipy.spatial import cKDTree as KT_
        al=list(ins);kt=KT_(np.array(al));gone=np.array([z_ not in keep for z_ in al])
        for q in new:
            n0_=q.name.split('.')[0]
            if n0_ not in('hair','cord'):continue
            bm=bmesh.new();bm.from_mesh(q.data);bm.verts.ensure_lookup_table()
            if n0_=='hair':dl=[f_ for f_ in bm.faces if all(ky[w_.index] not in keep for w_ in f_.verts)]
            else:
                dd,ix=kt.query(np.array([q.matrix_world@w_.co for w_ in bm.verts]),k=6);bad=gone[ix].mean(1)>.5;dl=[f_ for f_ in bm.faces if sum(bad[w_.index] for w_ in f_.verts)*2>len(f_.verts)]
            print('LOCKCUT',q.name,'dreads',nl,'faces removed',len(dl),'of',len(bm.faces));bmesh.ops.delete(bm,geom=dl,context='FACES');bm.to_mesh(q.data);bm.free()
    g_=[q for q in bpy.data.objects if q not in b4 and q.type=='MESH'];MH=(R2B@W['Head'])@V((0,0,0));HS.append((MH,g_));MEN.extend(g_);print('MAN',[round(100*q) for q in proj(MH)[:2]],[round(q,1) for q in MH])
for q in v['men']:prone(*q)
if v.get('kid'):
    kx,ky,kz,kd,ks_,hs_,kl=v['kid'];col=P_[[c_ for c_ in CH[find('StarterPlayer/StarterCharacter')] if nm(c_)=='Head'][0]]['Color3uint8'];root=B2R@TR((kx,ky,kz))@R2B@fwd(kd)@RX(kl)@MX.Scale(ks_,4)@TR((0,1,0));b4=set(bpy.data.objects);ka=v.get('karm',[[38,0,24],[38,0,-24]])
    W=person('ServerStorage/ZombieSpawn/Cavemen/Caveman 2',root,{'Head':tuple(v.get('khead',(-6,0,5))),'Right Arm':tuple(ka[0]),'Left Arm':tuple(ka[1]),'Left Leg':(78-kl,0,-14),'Right Leg':(78-kl,0,14)},'900000001',skincol=col,hat=False);g_=[q for q in bpy.data.objects if q not in b4 and q.type=='MESH'];HM=[q for q in g_ if q.name.startswith('Head')][0];nk=HM.matrix_world@V((0,-.55,0));HM.matrix_world=TR(nk)@MX.Scale(hs_,4)@TR(-nk)@HM.matrix_world;bpy.context.view_layer.update();MH=HM.matrix_world@V((0,0,0));HS.append((MH,g_));print('KID',[round(100*q) for q in proj(MH)[:2]],[round(q,1) for q in MH])
    tm,t,b=nmat('tear');b.inputs['Base Color'].default_value=(.10,.42,.95,1);b.inputs['Roughness'].default_value=.08;b.inputs['Emission Color'].default_value=(.12,.45,1,1);b.inputs['Emission Strength'].default_value=.55
    for dx,dy,r_,tl in v.get('drops',[(-.95,.10,.085,35),(-1.18,-.32,.065,20),(.95,.14,.085,-35),(1.2,-.26,.065,-20),(-.80,.52,.05,50),(.82,.55,.05,-50)]):
        p=HM.matrix_world@V((-dx*.75,dy*.75,-.45));bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,radius=r_,location=p);o_=bpy.context.object;bpy.ops.object.shade_smooth()
        for w_ in o_.data.vertices:
            if w_.co.z>0:f=1-.92*(w_.co.z/r_)**1.4;w_.co.x*=max(.03,f);w_.co.y*=max(.03,f);w_.co.z*=1.75
        o_.rotation_euler=(0,math.radians(tl),0);o_.data.materials.append(tm);g_.append(o_)
def gh(x,y):return .10*fbm(x,y,.16,3,1)+.03*fbm(x,y,.8,2,3)
xs=np.linspace(-45,45,300);ys=-7+97*np.linspace(0,1,260)**1.9;co=[(x,y,gh(x,y)) for y in ys for x in xs];q_=np.arange(300*260).reshape(260,300);f_=np.stack([q_[:-1,:-1],q_[:-1,1:],q_[1:,1:],q_[1:,:-1]],-1).reshape(-1,4)
m,t,b=nmat('mud');g=nd(t,'TexCoord');n1=nd(t,'TexNoise',i2=.55,i3=8.,i4=.62);n2=nd(t,'TexNoise',i2=9.,i3=6.);[t.links.new(g.outputs['Object'],q.inputs[0]) for q in(n1,n2)];r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.38;e[0].color=(.055,.040,.022,1);e[1].position=.62;e[1].color=(.075,.095,.030,1);t.links.new(n1.outputs[0],r.inputs[0]);t.links.new(r.outputs[0],b.inputs['Base Color']);ro=nd(t,'MapRange',i1=.4,i2=.6,i3=.80,i4=.95);t.links.new(n1.outputs[0],ro.inputs[0]);t.links.new(ro.outputs[0],b.inputs['Roughness']);u_=nd(t,'Bump',i0=.7);u_.inputs['Distance'].default_value=.08;t.links.new(n2.outputs[0],u_.inputs['Height']);t.links.new(u_.outputs[0],b.inputs['Normal']);mesh('mud',co,f_,m)
rg=np.random.default_rng(2);N=v.get('ng',30000);gx=rg.uniform(-16,16,N);gy=-4+26*rg.random(N)**1.3;keep=np.array([fbm(x,y,.35,2,9)>-.12 and not(abs(x)<v.get('clr',4.6) and y<v.get('cly',7.2)) for x,y in zip(gx,gy)]);gx,gy=gx[keep],gy[keep];N=len(gx);h_=rg.uniform(.22,.75,N);an=rg.uniform(0,6.28,N);wd=.028+.02*rg.random(N);ln=rg.normal(0,.22,(N,2));gz=np.array([gh(x,y) for x,y in zip(gx,gy)]);dx,dy=np.cos(an)*wd,np.sin(an)*wd
vv=np.stack([np.stack([gx-dx,gy-dy,gz],1),np.stack([gx+dx,gy+dy,gz],1),np.stack([gx+dx*.6+ln[:,0]*.4,gy+dy*.6+ln[:,1]*.4,gz+h_*.6],1),np.stack([gx-dx*.6+ln[:,0]*.4,gy-dy*.6+ln[:,1]*.4,gz+h_*.6],1),np.stack([gx+ln[:,0],gy+ln[:,1],gz+h_],1)],1).reshape(-1,3);i_=np.arange(N)*5;me=bpy.data.meshes.new('grass');me.from_pydata(vv.tolist(),[],np.stack([i_,i_+1,i_+2,i_+3],1).tolist()+np.stack([i_+3,i_+2,i_+4],1).tolist());m,t,b=nmat('grass');b.inputs['Base Color'].default_value=(.085,.13,.030,1);b.inputs['Roughness'].default_value=.6;me.materials.append(m);link(bpy.data.objects.new('grass',me))
def put(path,x,y,z,rz,s=1.):
    r=find(path);A=[]
    for k_ in desc(r):
        if K[k_]=='MeshPart':
            sz=np.asarray(P_[k_]['size'])/2;M_=P_[k_]['CFrame'];A+=[(M_@np.array([sz[0]*a,sz[1]*b_,sz[2]*c_,1]))[:3] for a in(1,-1) for b_ in(1,-1) for c_ in(1,-1)]
    A=np.array(A);lo,hi=A.min(0),A.max(0);bk=[P_[k_]['CFrame'][:3,3] for k_ in CH[r] if K[k_]=='MeshPart' and 'Bark' in nm(k_)];o_=(bk[0][0],lo[1],bk[0][2]) if bk else ((lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2);print(nm(r),(hi-lo).round(1));return model(r,TR((x,y,z))@RZ(rz)@MX.Scale(s,4),origin=o_)

# short grass around them
rg=np.random.default_rng(5);N=5200;gx=rg.uniform(-6,6,N);gy=rg.uniform(1.2,7.4,N);h_=rg.uniform(.05,.24,N)*np.clip((gy-.2)/4,.4,1);an=rg.uniform(0,6.28,N);wd=.016+.012*rg.random(N);ln=rg.normal(0,.08,(N,2));gz=np.array([gh(x,y) for x,y in zip(gx,gy)]);dx,dy=np.cos(an)*wd,np.sin(an)*wd
vv=np.stack([np.stack([gx-dx,gy-dy,gz],1),np.stack([gx+dx,gy+dy,gz],1),np.stack([gx+ln[:,0],gy+ln[:,1],gz+h_],1)],1).reshape(-1,3);i_=np.arange(N)*3;me=bpy.data.meshes.new('grass2');me.from_pydata(vv.tolist(),[],np.stack([i_,i_+1,i_+2],1).tolist());me.materials.append(bpy.data.materials['grass']);link(bpy.data.objects.new('grass2',me))
# the fallen log: real log of the game's sail raft with the jungle tree bark
r=find('ReplicatedStorage/Deployables/Templates/SailRaft');bk=[k_ for k_ in desc(r) if K[k_]=='MeshPart' and nm(k_)==v['log'][0]][0];LG=part(bk);_,lx,ly,lz,ls,lr,lyaw=v['log'];bp=P_[bk]['CFrame'][:3,3];sz_=P_[bk]['size'];LG.matrix_world=TR((lx,ly,lz))@RZ(lyaw)@RY(v.get('ltilt',0))@RZ(90)@RY(lr)@MX.Diagonal((ls,1.15,ls,1))@R2B@TR((-bp[0],-bp[1],-bp[2]))@MX(P_[bk]['CFrame'].tolist());bpy.context.view_layer.update()
bb=[LG.matrix_world@V(q) for q in LG.bound_box];PWs=[o.matrix_world@V(J_[q]) for q in('Wrist_R','Wrist_L')];print('PAWS',[[round(z,1) for z in q] for q in PWs]);print('LOG',[round(min(q[i_] for q in bb),1) for i_ in range(3)],[round(max(q[i_] for q in bb),1) for i_ in range(3)],LG.data.materials[0].name)
c=CAMV
def flame(FT,i,off,st,H):
    Wd=H*136/(180*1.35)*1.2;n=(c-FT);n.z=0;n.normalize();x=V((0,0,1)).cross(n);cc=FT+n*off+V((0,0,-.3));co=[cc-x*Wd/2,cc+x*Wd/2,cc+x*Wd/2+V((0,0,H)),cc-x*Wd/2+V((0,0,H))]
    m=bpy.data.materials.new('fl');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');a=nd(t,'AddShader');q=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);im=nd(t,'TexImage',extension='CLIP');im.image=bpy.data.images.load(f'{D}fire/lay{i}.png');L=t.links.new;L(im.outputs[0],e.inputs[0]);se=nd(t,'SeparateColor');L(im.outputs[0],se.inputs[0]);iv=nd(t,'MapRange',i1=0.,i2=.22,i3=1.,i4=.10);L(se.outputs[0],iv.inputs[0]);L(iv.outputs[0],q.inputs[0]);L(q.outputs[0],a.inputs[0]);L(e.outputs[0],a.inputs[1]);L(a.outputs[0],o.inputs[0]);p=mesh('fl',co,[(0,1,2,3)],m,np.array([(0,0),(1,0),(1,1),(0,1)]),False);p.visible_shadow=False;p.visible_diffuse=False
if v.get('fire'):
    fx,fy,fs_,fh=v['fire'];FF=V((fx,fy,.25+v.get('fz',0)));model('ReplicatedStorage/Deployables/Templates/Campfire',TR((fx,fy,-.05+v.get('fz',0)))@RZ(25)@MX.Scale(fs_,4),origin=(0,0,0));flame(FF,1,-.2,v['fe'],fh);flame(FF,0,.3,v['fe']*.8,fh)
    for z,e in((1.,.4),(2.6,.4),(4.0,.2)):light('POINT',FF+V((0,0,z)),(0,0,0),v['fp']*e,(1,.40,.10),.5)
def ember(st):
    m=bpy.data.materials.new('em');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');lw=nd(t,'LayerWeight',i0=.35);iv=nd(t,'MapRange',i1=0.,i2=.75,i3=1.,i4=0.);mx=nd(t,'MixShader');tr=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);e.inputs[0].default_value=(1,.27,.012,1);L=t.links.new;L(lw.outputs[1],iv.inputs[0]);L(iv.outputs[0],mx.inputs[0]);L(tr.outputs[0],mx.inputs[1]);L(e.outputs[0],mx.inputs[2]);L(mx.outputs[0],o.inputs[0]);return m
em=[ember(q) for q in(.7,1.1,1.9)];rr=random.Random(v['seed'])
for k in range(v['nem'] if v['fire'] else 0):
    z=rr.uniform(1.5,9);p=FF+V((rr.gauss(0,.4+.16*z),rr.gauss(.6,.9),z));dd=(p-c).length
    if dd<2:continue
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=rr.choice((.004,.005,.006,.007,.011))*dd/7*1.6,location=p);o=bpy.context.object;bpy.ops.object.shade_smooth();o.scale=(1,1,rr.uniform(3.,9.));o.rotation_euler=(rr.uniform(-.5,.5),rr.gauss(-.2,.45),0);o.data.materials.append(rr.choice(em));o.visible_shadow=False
T_='ServerStorage/Nature/JungleTemplates/'
for n,x,y,z_,rz,s_ in v['trees']:
    try:put(T_+n,x,y,z_,rz,s_)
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

c=CAMV
fogall(v['fog'],v['fd'],v['fs'])
def lk(l,obs):
    q=bpy.data.collections.new('lk');[q.objects.link(z) for z in obs];l.light_linking.receiver_collection=q
BR=[B]
if v.get('fangs'):
    fm,t,b=nmat('fang');b.inputs['Base Color'].default_value=(.86,.78,.60,1);b.inputs['Roughness'].default_value=.38;b.inputs['Emission Color'].default_value=(.86,.78,.60,1);b.inputs['Emission Strength'].default_value=v.get('fge',.10)
    BM_,mn2,sc2,en2=RIGM;OW=B.matrix_world
    for bone,(px_,py_,pz_),up_,ln_,rd_,back in v['fangs']:
        for sg in((1,-1) if px_ else (1,)):
            n_=6;K_=6;cs=[]
            for a_ in range(K_):
                t_=a_/(K_-1);c0_=np.array([sg*(px_+v.get('splay',.06)*ln_*t_),py_+up_*(ln_*t_-.9),pz_+back*ln_*t_**2]);R_=rd_*(1-t_)**.72 if a_<K_-1 else 0
                cs+=[c0_+[R_*math.cos(2*math.pi*(q_+.5)/n_),0,R_*1.15*math.sin(2*math.pi*(q_+.5)/n_)] for q_ in range(n_)] if R_ else [c0_]
            Vt=np.array(cs);Vt=(np.c_[Vt,np.ones(len(Vt))]@BM_[bone].T)[:,:3];Vt=(Vt-mn2)/sc2+en2;fc=[(a_*n_+q_,a_*n_+(q_+1)%n_,(a_+1)*n_+(q_+1)%n_,(a_+1)*n_+q_) for a_ in range(K_-2) for q_ in range(n_)]+[((K_-2)*n_+q_,(K_-2)*n_+(q_+1)%n_,(K_-1)*n_) for q_ in range(n_)]
            fc=[t3 for f4 in fc for t3 in ([f4] if len(f4)==3 else [(f4[0],f4[1],f4[2]),(f4[0],f4[2],f4[3])])];fo=mesh('fang',Vt,fc,fm,None,False);fo.matrix_world=OW.copy();BR.append(fo);fo['w']=f'{bone[:4]} {px_} {"+" if sg>0 else "-"}'
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update();im_=[n.image for n in MOUTH.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image][0];w2,h2=im_.size;p2=np.empty(w2*h2*4,'f4');im_.pixels.foreach_get(p2);p2=p2.reshape(h2,w2,4);ul2=MOUTH.data.uv_layers[0].data;tf=[]
    for p in MOUTH.data.polygons:
        uv=np.mean([ul2[l].uv[:] for l in p.loop_indices],0)%1;q=p2[int(uv[1]*(h2-1)),int(uv[0]*(w2-1))]
        if q[0]>.30 and q[1]<.45*q[0]:tf.append(tuple(p.vertices))
    if v.get('tongue_'):
        kx_,kz_,ky_=v['tongue_'];Mi=np.linalg.inv(BM_['Jaw_M'])
        for q in sorted({w for f in tf for w in f}):
            c4=np.array([*((np.array(MOUTH.data.vertices[q].co)-en2)*sc2+mn2),1.]);c4=Mi@c4;c4[0]*=kx_;c4[1]+=ky_;c4[2]+=kz_*np.clip((-c4[2]-99)/9,0,1);c4=BM_['Jaw_M']@c4;MOUTH.data.vertices[q].co=(c4[:3]-mn2)/sc2+en2
        MOUTH.data.update()
    TV=[MOUTH.matrix_world@q.co for q in MOUTH.data.vertices];TB=BVHTree.FromPolygons(TV,tf)
    for fo in BR[1:]:lip=BVHTree.FromPolygons([B.matrix_world@q.co for q in B.data.vertices],[tuple(p.vertices) for p in B.data.polygons]);FB=BVHTree.FromPolygons([fo.matrix_world@q.co for q in fo.data.vertices],[tuple(p.vertices) for p in fo.data.polygons]);print('TONGUE',fo['w'],'touches' if FB.overlap(TB) else 'free',len(FB.overlap(TB)),'| fur',len(FB.overlap(lip)))
lk(light('AREA',HD+V(v['kp']),HD,v['key'],tuple(v['kc']),1.2),BR);lk(light('AREA',c+V((-.8,.3,.9)),HD,v['fill'],(.75,.86,1),1.4),BR);lk(light('AREA',HD+V(v['rp']),HD,v['rim'],tuple(v['rc']),2.2),BR);lk(light('AREA',HD+V(v['rp2']),HD,v['rim2'],tuple(v['rc']),2.2),BR)
lk(light('AREA',HD+V((-.5,-4.5,-1.4)),HD+V((0,-1,-.6)),v['ml'],(1,.95,.9),.8),[MOUTH])
for MH,g_ in HS:
    lk(light('AREA',MH+V(v['mkp']),MH,v['mk'],tuple(v['kc']),1.),g_);lk(light('AREA',MH+V((.3,-4.5,2.2)),MH,v['mf'],(.75,.86,1),1.4),g_);lk(light('AREA',MH+V((0,2.4,3.2)),MH+V((0,.6,-.3)),v['mr'],tuple(v['rc']),1.8),g_)
LGL=1
lk(light('AREA',(-1.2,2.2,2.6),(-.3,7.4,1.6),v.get('lgk',420),tuple(v['kc']),1.6),[LG]);lk(light('AREA',(1.,9.6,6.),(0,7.8,2.2),v.get('lgr',500),tuple(v['rc']),3.),[LG])
light('SUN',V(v['sun'])*40,(0,0,0),v['se'],tuple(v['rc']),.02);light('AREA',(v['wl'][0],v['wl'][1],v['wl'][2]),(0,6.5,.8),v['wl'][3],tuple(v['kc']),1.6)
cd=bpy.data.cameras.new('c');cd.lens=v['lens'];cd.clip_end=4000;co_=link(bpy.data.objects.new('c',cd));co_.matrix_world=TR(c)@CR;S.camera=co_;cd.dof.use_dof=True;cd.dof.focus_distance=v['focus'];cd.dof.aperture_fstop=v['fst'];
if v.get('border'):x0,x1,y0,y1=v['border'];S.render.use_border=True;S.render.use_crop_to_border=True;S.render.border_min_x,S.render.border_max_x,S.render.border_min_y,S.render.border_max_y=x0,x1,1-y1,1-y0
render(D+v['out'],v['w'],v['h'],v['spp'],v['exp'])
