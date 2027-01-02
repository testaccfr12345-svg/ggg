exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read());exec(open(D+'people.py').read());exec(open(D+'rig.py').read())
v=dict(w=960,h=540,spp=12,out='g1.png',cam=(0,-17,5.2),pitch=2.2,lens=27,exp=.0,sun=(-.55,-.62,.72),se=4.4,sky=1.0,fst=9.,focus=22.)
v.update(json.loads(sys.argv[1]) if len(sys.argv)>1 else {})
SEA=0.
ISL=[(-27,25,18,13,2.6),(-15.5,13,8,5.,.35),(27,23,18,13,2.6),(16.2,7.2,11.4,6.3,1.35),(-80,125,62,26,5.),(88,135,66,28,5.),(5,175,90,26,4.)]
SMT=lambda q:np.clip(q,0,1)**2*(3-2*np.clip(q,0,1))
def Hn(x,y):
    z=np.full(np.broadcast(x,y).shape,-5.)
    for cx,cy,rx,ry,h in ISL:e=1-((x-cx)/rx)**2-((y-cy)/ry)**2;z=np.maximum(z,-5+(h+5)*SMT((e+.75)/1.5))
    return z+.16*np.sin(x*.55+1.3*np.sin(y*.31))*np.sin(y*.47+np.sin(x*.27))+.05*np.sin(x*1.9+y*.7)*np.sin(y*2.1-x*.6)
hz=lambda x,y:float(Hn(np.float64(x),np.float64(y)))
# ---------- land
def land(x0,x1,y0,y1,n,m_):
    xs=np.linspace(x0,x1,n);ys=np.linspace(y0,y1,m_);X,Y=np.meshgrid(xs,ys);Z=Hn(X,Y);a=np.arange(n*m_).reshape(m_,n);f=np.stack([a[:-1,:-1],a[:-1,1:],a[1:,1:],a[1:,:-1]],-1).reshape(-1,4);k=(Z.ravel()[f]>-1.6).any(1);return np.stack([X.ravel(),Y.ravel(),Z.ravel()],1),f[k]
m,t,b=nmat('sand');L=t.links.new;g=nd(t,'TexCoord');n1=nd(t,'TexNoise',i2=130.,i3=3.);n2=nd(t,'TexNoise',i2=.9,i3=7.);n3=nd(t,'TexNoise',i2=14.,i3=5.);[L(g.outputs['Object'],q.inputs[0]) for q in(n1,n2,n3)]
r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.32;e[0].color=(.60,.43,.24,1);e[1].position=.68;e[1].color=(.86,.70,.46,1);L(n2.outputs[0],r.inputs[0]);sx=nd(t,'SeparateXYZ');L(g.outputs['Object'],sx.inputs[0]);ad=nd(t,'Math',operation='MULTIPLY_ADD',i1=.9,i2=-.45);L(n2.outputs[0],ad.inputs[0]);zz=nd(t,'Math',operation='ADD');L(sx.outputs[2],zz.inputs[0]);L(ad.outputs[0],zz.inputs[1])
gm=nd(t,'MapRange',i1=1.15,i2=1.75,i3=0.,i4=1.);L(zz.outputs[0],gm.inputs[0]);gr=nd(t,'ValToRGB');e=gr.color_ramp.elements;e[0].color=(.045,.085,.016,1);e[1].color=(.12,.20,.035,1);L(n3.outputs[0],gr.inputs[0]);mg=nd(t,'MixRGB');L(gm.outputs[0],mg.inputs[0]);L(r.outputs[0],mg.inputs[1]);L(gr.outputs[0],mg.inputs[2])
wt=nd(t,'MapRange',i1=.28,i2=.04,i3=0.,i4=1.);L(sx.outputs[2],wt.inputs[0]);mw=nd(t,'MixRGB',blend_type='MULTIPLY');L(wt.outputs[0],mw.inputs[0]);L(mg.outputs[0],mw.inputs[1]);mw.inputs[2].default_value=(.55,.50,.46,1);L(mw.outputs[0],b.inputs['Base Color']);ro=nd(t,'MapRange',i1=0.,i2=1.,i3=.9,i4=.25);L(wt.outputs[0],ro.inputs[0]);L(ro.outputs[0],b.inputs['Roughness']);b1=nd(t,'Bump',i0=.35);b1.inputs['Distance'].default_value=.02;L(n1.outputs[0],b1.inputs['Height']);b2=nd(t,'Bump',i0=.5);b2.inputs['Distance'].default_value=.12;L(n3.outputs[0],b2.inputs['Height']);L(b1.outputs[0],b2.inputs['Normal']);L(b2.outputs[0],b.inputs['Normal'])
for q in((-48,48,-6,42,620,320),(-150,160,92,210,420,160)):co,f=land(*q);mesh('land',co,f,m)
# ---------- sea: colour from the real depth
N=1536;X,Y=np.meshgrid(np.linspace(-130,130,N),np.linspace(-20,240,N));dp=np.clip(-Hn(X,Y)/5,0,1);im=bpy.data.images.new('depth',N,N,float_buffer=True,is_data=True);im.pixels.foreach_set(np.stack([dp,dp,dp,np.ones_like(dp)],-1).astype('f4').ravel());im.update()
o=ocean(res=15,size=60,rep=(9,7),y=-40,scale=v.get('wave',.42),seed=5);m=o.data.materials[0];t=m.node_tree;L=t.links.new;b=t.nodes['Principled BSDF'];g=nd(t,'NewGeometry');mp=nd(t,'Mapping');mp.inputs['Location'].default_value=(.5,20/260,0);mp.inputs['Scale'].default_value=(1/260,1/260,1);L(g.outputs['Position'],mp.inputs[0]);ti=nd(t,'TexImage',extension='EXTEND');ti.image=im;L(mp.outputs[0],ti.inputs[0])
nz=nd(t,'TexNoise',i2=.16,i3=6.,i4=.6);L(g.outputs['Position'],nz.inputs[0]);a1=nd(t,'Math',operation='MULTIPLY_ADD',i1=.22,i2=-.11);L(nz.outputs[0],a1.inputs[0]);a2=nd(t,'Math',operation='ADD');L(ti.outputs[0],a2.inputs[0]);L(a1.outputs[0],a2.inputs[1])
r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=0;e[0].color=(.50,.80,.66,1);e[1].position=1;e[1].color=(.0,.19,.33,1)
for p_,c_ in((.10,(.20,.68,.60,1)),(.34,(.015,.50,.52,1)),(.68,(.0,.33,.45,1))):q=e.new(p_);q.color=c_
L(a2.outputs[0],r.inputs[0]);nf=nd(t,'TexNoise',i2=1.7,i3=8.,i4=.7);L(g.outputs['Position'],nf.inputs[0]);a3=nd(t,'Math',operation='MULTIPLY_ADD',i1=.10,i2=-.045);L(nf.outputs[0],a3.inputs[0]);a4=nd(t,'Math',operation='ADD');L(ti.outputs[0],a4.inputs[0]);L(a3.outputs[0],a4.inputs[1]);fo=nd(t,'MapRange',i1=.030,i2=.006,i3=0.,i4=1.);L(a4.outputs[0],fo.inputs[0])
mx=nd(t,'MixRGB');L(fo.outputs[0],mx.inputs[0]);L(r.outputs[0],mx.inputs[1]);mx.inputs[2].default_value=(.92,.96,.95,1);L(mx.outputs[0],b.inputs['Base Color']);L(mx.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=v.get('sem',.16);rm=nd(t,'MapRange',i1=0.,i2=1.,i3=.07,i4=.8);L(fo.outputs[0],rm.inputs[0]);L(rm.outputs[0],b.inputs['Roughness']);b.inputs['Specular Tint'].default_value=(.75,.92,1,1);b.inputs['IOR'].default_value=1.22
# ---------- mountain and far jungle
def ridge(x0,x1,y0,y1,nx,ny,fn,mat):
    xs=np.linspace(x0,x1,nx);ys=np.linspace(y0,y1,ny);co=[(x,y,fn(x,y)) for y in ys for x in xs];a=np.arange(nx*ny).reshape(ny,nx);return mesh('hill',co,np.stack([a[:-1,:-1],a[:-1,1:],a[1:,1:],a[1:,:-1]],-1).reshape(-1,4),mat)
MC=v.get('mount',(6,330,118,112))
def vol(x,y):
    dx,dy=x-MC[0],y-MC[1];d=math.hypot(dx,dy*.8);a=math.atan2(dy,dx);rd=abs(noise.noise(V((math.cos(a)*4.2,math.sin(a)*4.2,d*.006))));h=MC[3]*(max(0,1-d/MC[2])**v.get('mp',1.35));h-=rd*v.get('rdg',34)*min(1,d/30)*max(0,1-d/MC[2])**.7;h+=4*fbm(x,y,.045,4,2)*max(0,1-d/MC[2]*.8);cr=max(0,1-d/9.5);return h-13*cr**1.2+(3*math.sin(a*3+1)*cr)+.5*fbm(x,y,.2,3,4)-2
m,t,b=nmat('mount');L=t.links.new;g=nd(t,'NewGeometry');sx=nd(t,'SeparateXYZ');L(g.outputs['Position'],sx.inputs[0]);n1=nd(t,'TexNoise',i2=.11,i3=9.,i4=.65);L(g.outputs['Position'],n1.inputs[0]);a1=nd(t,'Math',operation='MULTIPLY_ADD',i1=46.,i2=-23.);L(n1.outputs[0],a1.inputs[0]);a2=nd(t,'Math',operation='ADD');L(sx.outputs[2],a2.inputs[0]);L(a1.outputs[0],a2.inputs[1]);mr=nd(t,'MapRange',i1=0.,i2=MC[3]*.95);L(a2.outputs[0],mr.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].color=(.030,.085,.018,1);e[1].color=(.20,.155,.125,1);e[1].position=.86;q=e.new(.50);q.color=(.065,.115,.030,1);L(mr.outputs[0],r.inputs[0]);L(r.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.95;ridge(MC[0]-MC[2]*1.05,MC[0]+MC[2]*1.05,MC[1]-MC[2]*1.3,MC[1]+40,v.get('mres',[420,260])[0],v.get('mres',[420,260])[1],vol,m)
m,t,b=nmat('farjungle');L=t.links.new;g=nd(t,'NewGeometry');n1=nd(t,'TexNoise',i2=.5,i3=7.,i4=.7);L(g.outputs['Position'],n1.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.35;e[0].color=(.016,.050,.010,1);e[1].position=.66;e[1].color=(.10,.20,.035,1);L(n1.outputs[0],r.inputs[0]);L(r.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.9
def jun(x,y):
    e=max((1-((x-cx)/rx)**2-((y-cy)/ry)**2) for cx,cy,rx,ry,h in ISL[4:]);q=max(0,min(1,(e-.12)/.5));return -2+q*(11+5*fbm(x,y,.035,2,8))+(q>0)*2.4*abs(noise.noise(V((x*.42,y*.42,3.))))*min(1,q*3)+(q>0)*1.1*abs(noise.noise(V((x*1.1,y*1.1,7.))))
ridge(-142,154,98,200,560,190,jun,m)
# ---------- jungle on both sides
T_='ServerStorage/Nature/JungleTemplates/'
def put(n,x,y,rz,s,z=None):
    r=find(T_+n);A=[];bk=[P_[k_]['CFrame'][:3,3] for k_ in CH[r] if K[k_]=='MeshPart' and 'Bark' in nm(k_)]
    for k_ in desc(r):
        if K[k_]=='MeshPart':M_=P_[k_]['CFrame'];sz=np.asarray(P_[k_]['size'])/2;A+=[(M_@np.array([sz[0]*a,sz[1]*b_,sz[2]*c_,1]))[1] for a in(1,-1) for b_ in(1,-1) for c_ in(1,-1)]
    o_=bk[0] if bk else P_[[k_ for k_ in desc(r) if K[k_]=='MeshPart'][0]]['CFrame'][:3,3];return model(r,TR((x,y,(hz(x,y) if z is None else z)-.25))@RZ(rz)@MX.Scale(s,4),origin=(o_[0],min(A),o_[2]))
if v.get('names'):print('TREES',[(nm(c),) for c in CH[find('ServerStorage/Nature/JungleTemplates')]])
for q in v['pl']:
    try:put(*q)
    except Exception as e_:print('SKIP',q[0],repr(e_)[:80])
# GRASS3D
rg=np.random.default_rng(3);N=v.get('ng',60000);gx=rg.uniform(-46,46,N);gy=rg.uniform(3,38,N);hh=Hn(gx,gy);kp=hh>1.32+.35*rg.random(N);gx,gy,hh=gx[kp],gy[kp],hh[kp];N=len(gx);h_=rg.uniform(.25,.8,N);an=rg.uniform(0,6.28,N);wd=.03+.03*rg.random(N);ln=rg.normal(0,.2,(N,2));dx,dy=np.cos(an)*wd,np.sin(an)*wd
vv=np.stack([np.stack([gx-dx,gy-dy,hh-.05],1),np.stack([gx+dx,gy+dy,hh-.05],1),np.stack([gx+ln[:,0],gy+ln[:,1],hh+h_],1)],1).reshape(-1,3);i_=np.arange(N)*3;me=bpy.data.meshes.new('grass');me.from_pydata(vv.tolist(),[],np.stack([i_,i_+1,i_+2],1).tolist());m,t,b=nmat('grass');ob=nd(t,'NewGeometry');ra=nd(t,'ValToRGB');e=ra.color_ramp.elements;e[0].color=(.05,.13,.012,1);e[1].color=(.20,.34,.045,1);t.links.new(ob.outputs['Random Per Island'],ra.inputs[0]);t.links.new(ra.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.6;b.inputs['Subsurface Weight'].default_value=.0;me.materials.append(m);link(bpy.data.objects.new('grass',me));print('GRASS',N)
# LEAFLIGHT: sun shines through the leaves
sn=set()
for o in bpy.data.objects:
    if o.type=='MESH' and 'Leaf' in o.name:
        for m in o.data.materials:
            if not m or m.name in sn or not m.node_tree:continue
            sn.add(m.name);t=m.node_tree;b=t.nodes.get('Principled BSDF')
            if not b or not b.inputs['Base Color'].links:continue
            L=t.links.new;sk=b.inputs['Base Color'].links[0].from_socket;h=nd(t,'HueSaturation');h.inputs['Saturation'].default_value=v.get('lsat',1.18);h.inputs['Value'].default_value=v.get('lval',1.9);h.inputs['Hue'].default_value=.492;L(sk,h.inputs['Color']);L(h.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.45
            ou=[x for x in t.nodes if x.type=='OUTPUT_MATERIAL'][0];al=b.inputs['Alpha'].links[0].from_socket if b.inputs['Alpha'].links else None;tl=nd(t,'BsdfTranslucent');h2=nd(t,'HueSaturation');h2.inputs['Value'].default_value=1.5;h2.inputs['Saturation'].default_value=1.15;L(h.outputs[0],h2.inputs['Color']);L(h2.outputs[0],tl.inputs[0])
            if al:
                for l in list(b.inputs['Alpha'].links):t.links.remove(l)
                b.inputs['Alpha'].default_value=1.
            mx=nd(t,'MixShader',i0=.32);L(b.outputs[0],mx.inputs[1]);L(tl.outputs[0],mx.inputs[2]);fin=mx.outputs[0]
            if al:tr=nd(t,'BsdfTransparent');m2=nd(t,'MixShader');L(al,m2.inputs[0]);L(tr.outputs[0],m2.inputs[1]);L(fin,m2.inputs[2]);fin=m2.outputs[0]
            L(fin,ou.inputs[0])
print('LEAVES',len(sn))
# ---------- raft
rx,ry,rz,rt=v['raft'];model(find('ReplicatedStorage/Deployables/Templates/LogRaft'),TR((rx,ry,v.get('rh',.28)))@MX.Rotation(math.radians(rt[0]),4,'X')@MX.Rotation(math.radians(rt[1]),4,'Y')@RZ(rz),origin=(89,64.6,-938))
# ---------- animals
def animal(tpl,kind,x,y,ang,pose,z=None,s=1.,roll=0,tilt=0,fang=0):
    r=find('ServerStorage/AnimalSpawn/Templates/'+tpl);k_=[q for q in desc(r) if K[q]=='MeshPart' and nm(q)==kind][0];i=idn(P_[k_].get('MeshContent') or P_[k_].get('MeshId'));o=part(k_);o.data=o.data.copy();c0=P_[k_]['CFrame'][:3,3];Tm=RZ(180+ang)@RX(tilt)@RY(roll)@MX.Scale(s,4)@R2B@TR(-V(c0))@MX(P_[k_]['CFrame'].tolist())
    if pose:
        try:pose_mesh(o,i,pose)
        except Exception as e_:print('POSE',kind,repr(e_)[:90])
    lw=min((Tm@q.co).z for q in o.data.vertices) if z is None else 0;o.matrix_world=TR((x,y,(hz(x,y)-lw-.05) if z is None else z))@Tm
    if fang:
        fm,t_,b=nmat('fang');b.inputs['Base Color'].default_value=(.88,.82,.66,1);b.inputs['Roughness'].default_value=.35;BM_,mn2,sc2,en2=RIGM
        for bone,(px_,py_,pz_),up_,ln_,rd_,back in [['Head_M',(4.3,5.6,-107.2),-1,9.8,2.05,.16],['Jaw_M',(4.9,2.3,-106.6),1,7.4,1.25,.02],['Head_M',(1.55,3.9,-109.2),-1,3.6,1.3,.05]]:
            for sg in(1,-1):
                n_=6;K_=6;cs=[]
                for a_ in range(K_):
                    t0=a_/(K_-1);c_=np.array([sg*(px_+.06*ln_*t0),py_+up_*(ln_*t0-.9),pz_+back*ln_*t0**2]);R_=rd_*(1-t0)**.72 if a_<K_-1 else 0;cs+=[c_+[R_*math.cos(2*math.pi*(q_+.5)/n_),0,R_*1.15*math.sin(2*math.pi*(q_+.5)/n_)] for q_ in range(n_)] if R_ else [c_]
                Vt=np.array(cs);Vt=(np.c_[Vt,np.ones(len(Vt))]@BM_[bone].T)[:,:3];Vt=(Vt-mn2)/sc2+en2;fc=[]
                for a_ in range(K_-2):
                    for q_ in range(n_):A_,B_,C_,D_=a_*n_+q_,a_*n_+(q_+1)%n_,(a_+1)*n_+(q_+1)%n_,(a_+1)*n_+q_;fc+=[(A_,B_,C_),(A_,C_,D_)]
                fc+=[((K_-2)*n_+q_,(K_-2)*n_+(q_+1)%n_,(K_-1)*n_) for q_ in range(n_)];fo=mesh('fang',Vt,fc,fm,None,False);fo.matrix_world=o.matrix_world.copy()
    return o
for q in v['animals']:animal(*q[:6],**(q[6] if len(q)>6 else {}))
# ---------- sky with real looking clouds
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;t=w.node_tree;L=t.links.new;bg=t.nodes['Background'];g=nd(t,'TexCoord');sp=nd(t,'SeparateXYZ');L(g.outputs['Generated'],sp.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=0;e[0].color=(.50,.76,.93,1);e[1].position=.55;e[1].color=(.020,.155,.56,1);q=e.new(.14);q.color=(.17,.47,.83,1);L(sp.outputs[2],r.inputs[0])
dv=nd(t,'Math',operation='ADD',i1=.16);L(sp.outputs[2],dv.inputs[0]);px=nd(t,'Math',operation='DIVIDE');L(sp.outputs[0],px.inputs[0]);L(dv.outputs[0],px.inputs[1]);py=nd(t,'Math',operation='DIVIDE');L(sp.outputs[1],py.inputs[0]);L(dv.outputs[0],py.inputs[1]);cb=nd(t,'CombineXYZ');L(px.outputs[0],cb.inputs[0]);L(py.outputs[0],cb.inputs[1])
def cl(off):
    mp=nd(t,'Mapping');mp.inputs['Location'].default_value=(v.get('cx',1.3)+off[0],v.get('cy',.4)+off[1],0);mp.inputs['Scale'].default_value=(.62,.62,1);L(cb.outputs[0],mp.inputs[0]);n=nd(t,'TexNoise',i2=1.0,i3=12.,i4=.56);L(mp.outputs[0],n.inputs[0]);return n
n0=cl((0,0));n1=cl((.05,.10));cv=nd(t,'MapRange',i1=v.get('cl0',.52),i2=v.get('cl0',.52)+.11,i3=0.,i4=1.,interpolation_type='SMOOTHSTEP');L(n0.outputs[0],cv.inputs[0]);df=nd(t,'Math',operation='SUBTRACT');L(n0.outputs[0],df.inputs[0]);L(n1.outputs[0],df.inputs[1]);sh=nd(t,'MapRange',i1=-.07,i2=.06,i3=1.,i4=0.);L(df.outputs[0],sh.inputs[0]);cc=nd(t,'MixRGB');L(sh.outputs[0],cc.inputs[0]);cc.inputs[1].default_value=(.62,.74,.88,1);cc.inputs[2].default_value=(1.25,1.22,1.16,1)
hm=nd(t,'MapRange',i1=.01,i2=.10,i3=0.,i4=.96);L(sp.outputs[2],hm.inputs[0]);mu=nd(t,'Math',operation='MULTIPLY');L(cv.outputs[0],mu.inputs[0]);L(hm.outputs[0],mu.inputs[1]);mm=nd(t,'MixRGB');L(mu.outputs[0],mm.inputs[0]);L(r.outputs[0],mm.inputs[1]);L(cc.outputs[0],mm.inputs[2]);L(mm.outputs[0],bg.inputs[0]);bg.inputs[1].default_value=v['sky']
light('SUN',V(v['sun'])*50,(0,0,0),v['se'],(1,.93,.80),.009)
LK={m.name for m in bpy.data.materials if m.name in sn}
for m in bpy.data.materials:
    if m.name in LK:m.name='fl_'+m.name
z_=open(D+'zom.py').read();i=z_.index("def fogall(");j=z_.index("fogall(v.get('fog'",i);exec(z_[i:j]);fogall(tuple(v.get('haze',(.42,.68,.90))),v.get('fd',.0024),v.get('fs',55.))
c=V(v['cam']);cd=bpy.data.cameras.new('c');cd.lens=v['lens'];cd.clip_end=4000;co_=link(bpy.data.objects.new('c',cd));co_.matrix_world=TR(c)@MX.Rotation(math.radians(90+v['pitch']),4,'X');S.camera=co_;cd.dof.use_dof=True;cd.dof.focus_distance=v['focus'];cd.dof.aperture_fstop=v['fst']
if v.get('border'):x0,x1,y0,y1=v['border'];S.render.use_border=True;S.render.use_crop_to_border=True;S.render.border_min_x,S.render.border_max_x,S.render.border_min_y,S.render.border_max_y=x0,x1,1-y1,1-y0
render(D+v['out'],v['w'],v['h'],v['spp'],v['exp'])
