import struct,DracoPy,os,re,pickle,collections,numpy as np,json
K,P_,PA=pickle.load(open(D+'game.pkl','rb'));CH=collections.defaultdict(list)
for a_,b_ in PA.items():CH[b_].append(a_)
nm=lambda r:P_[r].get('Name','?')
def find(p):
    q=p.split('/');c=[r for r in CH[-1] if nm(r)==q[0]]
    for s in q[1:]:c=[x for r in c for x in CH[r] if nm(x)==s]
    return c[0]
def desc(r):
    st=[r];o=[]
    while st:x=st.pop();o.append(x);st+=CH[x]
    return o
idn=lambda s:(re.findall(r'(\d{6,})',str(s or '')) or [None])[0]
_mc={}
def readmesh(i):
    if i in _mc:return _mc[i]
    d=open(f'{D}m/{i}.bin','rb').read();nl=d.index(b'\n');v=d[8:nl].decode().strip();p=nl+1;sk=None
    if v[0]in'67':
        lod=None
        while p<len(d):
            t=d[p:p+8].rstrip(b'\0');ver,sz=struct.unpack_from('<II',d,p+8);b=d[p+16:p+16+sz];p+=16+sz
            if t==b'COREMESH':
                if ver==2:
                    n=struct.unpack_from('<I',b)[0];q=DracoPy.decode(b[4:4+n]);V_=np.asarray(q.points,'f4');F_=np.asarray(q.faces,'i4').reshape(-1,3);N_=np.asarray(q.normals,'f4') if q.normals is not None else None;U_=np.asarray(q.tex_coord,'f4')
                else:
                    n=struct.unpack_from('<I',b)[0];a=np.frombuffer(b,'u1',n*40,4).reshape(n,40);V_=a[:,:12].copy().view('<f4');N_=a[:,12:24].copy().view('<f4');U_=a[:,24:32].copy().view('<f4');m=struct.unpack_from('<I',b,4+n*40)[0];F_=np.frombuffer(b,'<u4',m*3,8+n*40).reshape(-1,3).astype('i4')
            elif t==b'LODS':
                _,h,n=struct.unpack_from('<HBI',b);lod=struct.unpack_from('<%dI'%n,b,7)
        if lod and len(lod)>=2 and lod[1]>lod[0]:F_=F_[lod[0]:lod[1]]
    else:
        if v[0]=='2':h,vs,fs,nv,nf=struct.unpack_from('<HBBII',d,p);nl_=0;nb=0
        elif v[0]=='3':h,vs,fs,ls,nl_,nv,nf=struct.unpack_from('<HBBHHII',d,p);nb=0
        else:h,lt,nv,nf,nl_,nb=struct.unpack_from('<HHIIHH',d,p);vs=40
        p+=h;a=np.frombuffer(d,'u1',nv*vs,p).reshape(nv,vs);V_=a[:,:12].copy().view('<f4');N_=a[:,12:24].copy().view('<f4');U_=a[:,24:32].copy().view('<f4');p+=nv*vs+(nv*8 if nb else 0);F_=np.frombuffer(d,'<u4',nf*3,p).reshape(-1,3).astype('i4');p+=nf*12
        if nl_>=2:l=struct.unpack_from('<%dI'%nl_,d,p);F_=F_[l[0]:l[1]]
    _mc[i]=(V_,N_,U_,F_);return _mc[i]
_im={}
def image(i,nc=False):
    k=(i,nc)
    if k not in _im:
        f=f'{D}m/{i}.bin'
        if not i or not os.path.exists(f):_im[k]=None
        else:im=bpy.data.images.load(f,check_existing=False);im.colorspace_settings.name='Non-Color' if nc else 'sRGB';_im[k]=im
    return _im[k]
R2B=MX(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
_mt={}
def material(r):
    sa=[c for c in CH[r] if K[c]=='SurfaceAppearance'];p=P_[r];g=lambda q,*n:next((idn(q.get(x)) for x in n if idn(q.get(x))),None)
    if sa:q=P_[sa[0]];c=g(q,'ColorMapContent','ColorMap');n=g(q,'NormalMapContent','NormalMap');ro=g(q,'RoughnessMapContent','RoughnessMap');me=g(q,'MetalnessMapContent','MetalnessMap');am=q.get('AlphaMode',0);tint=q.get('Color',np.ones(3))
    else:c=g(p,'TextureContent','TextureID');n=ro=me=None;am=1;tint=np.ones(3)
    col=tuple(np.asarray(p.get('Color3uint8',(.6,.6,.6)),float));k=(c,n,ro,me,am,tuple(np.round(np.asarray(tint,float),3)),col if not c or am==0 else 0)
    if k in _mt:return _mt[k]
    m,t,b=nmat('g_'+nm(r));L=t.links.new;b.inputs['Roughness'].default_value=.8;b.inputs['Specular IOR Level'].default_value=.3;lin=lambda v:tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in v)
    if image(c):
        i=nd(t,'TexImage');i.image=image(c);o=i.outputs[0]
        if am==1:
            if image(c).channels==4 and image(c).depth==32:L(i.outputs[1],b.inputs['Alpha'])
        else:x=nd(t,'MixRGB');L(i.outputs[1],x.inputs[0]);x.inputs[1].default_value=(*lin(col),1);L(o,x.inputs[2]);o=x.outputs[0]
        if np.abs(np.asarray(tint)-1).max()>.01:x=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);L(o,x.inputs[1]);x.inputs[2].default_value=(*lin(tint),1);o=x.outputs[0]
        L(o,b.inputs['Base Color'])
    else:b.inputs['Base Color'].default_value=(*lin(col),1)
    for a,s in((ro,'Roughness'),(me,'Metallic')):
        if image(a,True):i=nd(t,'TexImage');i.image=image(a,True);L(i.outputs[0],b.inputs[s])
    if image(n,True):i=nd(t,'TexImage');i.image=image(n,True);u=nd(t,'NormalMap');L(i.outputs[0],u.inputs[1]);L(u.outputs[0],b.inputs['Normal'])
    _mt[k]=m;return m
def part(r,M=MX(),only_mesh=True,cf=None):
    """one MeshPart as a Blender object; M = extra Blender matrix"""
    p=P_[r];i=idn(p.get('MeshContent') or p.get('MeshId'))
    if not i or not os.path.exists(f'{D}m/{i}.bin'):print('NO MESH',nm(r),i);return None
    v,n,u,f=readmesh(i);s=np.asarray(p['size'],float);z=p.get('InitialSize');z=np.asarray(z,float) if z is not None else np.ptp(v,axis=0);v=v*(s/np.maximum(z,1e-6));d=bpy.data.meshes.new(nm(r));d.vertices.add(len(v));d.vertices.foreach_set('co',v.astype('f4').ravel());d.loops.add(f.size);d.loops.foreach_set('vertex_index',f.ravel());d.polygons.add(len(f));d.polygons.foreach_set('loop_start',np.arange(0,f.size,3));d.polygons.foreach_set('loop_total',np.full(len(f),3));l=d.uv_layers.new(name='u');uv=u[f.ravel()].copy();uv[:,1]=1-uv[:,1];l.data.foreach_set('uv',uv.astype('f4').ravel());d.update();d.validate();d.shade_smooth()
    if n is not None and len(n)==len(v):
        try:d.normals_split_custom_set_from_vertices((n/np.maximum(np.linalg.norm(n,axis=1)[:,None],1e-6)).tolist())
        except Exception as e:print(e)
    d.materials.append(material(r));o=link(bpy.data.objects.new(nm(r),d));o.matrix_world=M@R2B@MX((cf if cf is not None else p['CFrame']).tolist());return o
def model(path,M=MX(),skip=(),origin=None):
    r=find(path) if isinstance(path,str) else path;O=[]
    for x in desc(r):
        if K[x]=='MeshPart' and nm(x) not in skip and P_[x].get('Transparency',0)<.95:
            o=part(x,M@(MX.Translation(-(R2B@V(origin))) if origin is not None else MX()))
            if o:O.append(o)
    return O
