import bpy,bmesh,math,random,sys,numpy as np
from mathutils import Vector as V,Matrix as MX,noise
D='/tmp/claude-0/s/349205597810/scratchpad/tn/'
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
def link(o):S.collection.objects.link(o);return o
def mesh(n,co,f,m=None,uv=None,smooth=True):
    d=bpy.data.meshes.new(n);d.from_pydata(np.asarray(co).tolist(),[],np.asarray(f).tolist())
    if uv is not None:l=d.uv_layers.new(name='u');l.data.foreach_set('uv',np.asarray(uv,'f4')[np.asarray(f).ravel()].ravel())
    if m:d.materials.append(m)
    if smooth:d.shade_smooth()
    return link(bpy.data.objects.new(n,d))
def nmat(n):m=bpy.data.materials.new(n);m.use_nodes=True;t=m.node_tree;return m,t,t.nodes['Principled BSDF']
def nd(t,k,**v):
    n=t.nodes.new('ShaderNode'+k)
    for a,b in v.items():
        if a[0]=='i' and a[1:].isdigit():n.inputs[int(a[1:])].default_value=b
        else:setattr(n,a,b)
    return n
def light(ty,p,to,e,c,z,shape=None):
    l=bpy.data.lights.new('l',ty);l.energy=e;l.color=c
    if ty=='AREA':l.size=z
    elif ty=='SUN':l.angle=z
    else:l.shadow_soft_size=z
    o=link(bpy.data.objects.new('l',l));o.location=p;o.rotation_euler=(V(to)-V(p)).to_track_quat('-Z','Y').to_euler();return o
def fbm(x,y,s,o=4,seed=0):return noise.fractal(V((x*s,y*s,seed*7.3)),1.0,2.0,o)
def ground_h(x,y):
    """sand height: camera side is high, slopes into the sea at y~26"""
    h=-.055*max(0,y-6)-.0016*max(0,y-6)**2 if y>6 else .02*(6-y)*.4
    return h+.28*fbm(x,y,.09,3,1)+.05*fbm(x,y,.5,3,2)
SEA=-1.35
def sand(x0,x1,y0,y1,nx,ny,foot=()):
    xs=np.linspace(x0,x1,nx);t=np.linspace(0,1,ny);ys=y0+(y1-y0)*t**1.8;co=[];rng=random.Random(3)
    for y in ys:
        for x in xs:
            h=ground_h(x,y);w=x*.35+y*1.0+1.4*fbm(x,y,.16,2,5);rp=.028*math.sin(w*5.2)*max(0,min(1,.65+fbm(x,y,.13,2,6)))*max(0,1-max(0,y-14)/8)
            for fx,fy,fr,fd in foot:
                d=math.hypot(x-fx,y-fy)/fr
                if d<2:h+=fd*(-math.exp(-d*d*2.2)+.45*math.exp(-(d-1.15)**2*9))
            co.append((x,y,h+rp))
    a=np.arange(nx*ny).reshape(ny,nx);f=np.stack([a[:-1,:-1],a[:-1,1:],a[1:,1:],a[1:,:-1]],-1).reshape(-1,4)
    m,t,b=nmat('sand');g=nd(t,'TexCoord');n1=nd(t,'TexNoise',i2=260.,i3=3.);n2=nd(t,'TexNoise',i2=1.3,i3=6.);n3=nd(t,'TexNoise',i2=38.,i3=5.);[t.links.new(g.outputs['Object'],q.inputs[0]) for q in(n1,n2,n3)]
    r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=.3;e[0].color=(.36,.205,.085,1);e[1].position=.7;e[1].color=(.62,.385,.175,1);t.links.new(n2.outputs[0],r.inputs[0])
    mi=nd(t,'MixRGB',blend_type='MULTIPLY',i0=.6);t.links.new(r.outputs[0],mi.inputs[1]);r2=nd(t,'ValToRGB');r2.color_ramp.elements[0].position=.32;r2.color_ramp.elements[0].color=(.45,.4,.36,1);r2.color_ramp.elements[1].position=.56;t.links.new(n1.outputs[0],r2.inputs[0]);t.links.new(r2.outputs[0],mi.inputs[2])
    ge=nd(t,'SeparateXYZ');t.links.new(g.outputs['Object'],ge.inputs[0]);wet=nd(t,'MapRange',i1=SEA+.55,i2=SEA+.12,i3=0.,i4=1.);t.links.new(ge.outputs[2],wet.inputs[0]);mw=nd(t,'MixRGB',blend_type='MULTIPLY');t.links.new(wet.outputs[0],mw.inputs[0]);t.links.new(mi.outputs[0],mw.inputs[1]);mw.inputs[2].default_value=(.30,.27,.27,1);t.links.new(mw.outputs[0],b.inputs['Base Color'])
    ro=nd(t,'MapRange',i1=0.,i2=1.,i3=.92,i4=.18);t.links.new(wet.outputs[0],ro.inputs[0]);t.links.new(ro.outputs[0],b.inputs['Roughness'])
    b1=nd(t,'Bump',i0=.55);b1.inputs['Distance'].default_value=.012;t.links.new(n1.outputs[0],b1.inputs['Height']);b2=nd(t,'Bump',i0=.6);b2.inputs['Distance'].default_value=.05;t.links.new(n3.outputs[0],b2.inputs['Height']);t.links.new(b1.outputs[0],b2.inputs['Normal']);t.links.new(b2.outputs[0],b.inputs['Normal'])
    return mesh('sand',co,f,m)
def ocean(res=16,size=60,rep=(9,7),y=22,scale=.55,seed=3):
    bpy.ops.mesh.primitive_plane_add();o=bpy.context.object;o.name='sea';q=o.modifiers.new('o','OCEAN');q.geometry_mode='GENERATE';q.resolution=res;q.viewport_resolution=res;q.spatial_size=size;q.size=1;q.repeat_x,q.repeat_y=rep;q.wave_scale=scale;q.wind_velocity=9;q.choppiness=1.1;q.random_seed=seed;q.time=2.3;q.wave_alignment=.35;q.wave_direction=math.pi/2
    o.location=(-size*rep[0]/2+size/2,y+size/2,SEA)
    m,t,b=nmat('sea');b.inputs['Base Color'].default_value=(.004,.020,.045,1);b.inputs['Roughness'].default_value=.06;b.inputs['IOR'].default_value=1.33
    b.inputs['Specular Tint'].default_value=(.42,.62,1,1);b.inputs['IOR'].default_value=1.24;g=nd(t,'TexCoord');mp=nd(t,'Mapping');mp.inputs['Scale'].default_value=(.22,1.15,1);t.links.new(g.outputs['Object'],mp.inputs[0]);n=nd(t,'TexNoise',i2=1.5,i3=5.,i4=.55);t.links.new(mp.outputs[0],n.inputs[0]);u=nd(t,'Bump',i0=1.);u.inputs['Distance'].default_value=.55;t.links.new(n.outputs[0],u.inputs['Height']);t.links.new(u.outputs[0],b.inputs['Normal']);o.data.materials.append(m);return o
def sky(moon,mr,top=(.006,.010,.040),mid=(.020,.045,.135),hor=(.055,.115,.24),glow=(.10,.17,.32),stars=1.):
    """night sky + real moon photo, direction = moon (unit vector), mr = radius in radians"""
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;t=w.node_tree;bg=t.nodes['Background'];g=nd(t,'TexCoord');sp=nd(t,'SeparateXYZ');t.links.new(g.outputs['Generated'],sp.inputs[0])
    r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=0;e[0].color=(*hor,1);e[1].position=.75;e[1].color=(*top,1);q=e.new(.22);q.color=(*mid,1);t.links.new(sp.outputs[2],r.inputs[0])
    M=V(moon).normalized();dt=nd(t,'VectorMath',operation='DOT_PRODUCT');dt.inputs[1].default_value=M;t.links.new(g.outputs['Generated'],dt.inputs[0]);ac=nd(t,'Math',operation='ARCCOSINE');t.links.new(dt.outputs['Value'],ac.inputs[0])
    gl=nd(t,'MapRange',i1=mr*11.,i2=mr*.5,i3=0.,i4=1.,interpolation_type='SMOOTHERSTEP');t.links.new(ac.outputs[0],gl.inputs[0]);pw=nd(t,'Math',operation='POWER',i1=3.2);t.links.new(gl.outputs[0],pw.inputs[0]);a1=nd(t,'MixRGB',blend_type='ADD');t.links.new(pw.outputs[0],a1.inputs[0]);t.links.new(r.outputs[0],a1.inputs[1]);a1.inputs[2].default_value=(*glow,1)
    vo=nd(t,'TexVoronoi',i2=150.);t.links.new(g.outputs['Generated'],vo.inputs[0]);st=nd(t,'MapRange',i1=.10,i2=.03,i3=0.,i4=1.);t.links.new(vo.outputs[0],st.inputs[0]);wn=nd(t,'SeparateColor');t.links.new(vo.outputs[1],wn.inputs[0]);p2=nd(t,'Math',operation='POWER',i1=9.);t.links.new(wn.outputs[0],p2.inputs[0]);mu=nd(t,'Math',operation='MULTIPLY');t.links.new(st.outputs[0],mu.inputs[0]);t.links.new(p2.outputs[0],mu.inputs[1]);hz=nd(t,'MapRange',i1=.05,i2=.3,i3=0.,i4=1.6*stars);t.links.new(sp.outputs[2],hz.inputs[0]);m3=nd(t,'Math',operation='MULTIPLY');t.links.new(mu.outputs[0],m3.inputs[0]);t.links.new(hz.outputs[0],m3.inputs[1]);a2=nd(t,'MixRGB',blend_type='ADD');t.links.new(m3.outputs[0],a2.inputs[0]);t.links.new(a1.outputs[0],a2.inputs[1]);a2.inputs[2].default_value=(.8,.88,1,1)
    X=V((0,0,1)).cross(M).normalized();Y=M.cross(X);uu=[]
    for A in(-X,Y):
        d=nd(t,'VectorMath',operation='DOT_PRODUCT');d.inputs[1].default_value=A;t.links.new(g.outputs['Generated'],d.inputs[0]);k=nd(t,'Math',operation='MULTIPLY_ADD',i1=.5/math.sin(mr)*.955,i2=.5);t.links.new(d.outputs['Value'],k.inputs[0]);uu.append(k)
    cb=nd(t,'CombineXYZ');t.links.new(uu[0].outputs[0],cb.inputs[0]);t.links.new(uu[1].outputs[0],cb.inputs[1]);im=nd(t,'TexImage',extension='CLIP');im.image=bpy.data.images.load(D+'tex/moon2k.png');t.links.new(cb.outputs[0],im.inputs[0]);dk=nd(t,'MapRange',i1=mr,i2=mr*.985,i3=0.,i4=1.);t.links.new(ac.outputs[0],dk.inputs[0]);mv=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(im.outputs[0],mv.inputs[1]);mv.inputs[2].default_value=(6.5,6.7,6.6,1);mm=nd(t,'MixRGB');t.links.new(dk.outputs[0],mm.inputs[0]);t.links.new(a2.outputs[0],mm.inputs[1]);t.links.new(mv.outputs[0],mm.inputs[2]);t.links.new(mm.outputs[0],bg.inputs[0]);bg.inputs[1].default_value=1.
def camera(p,to,lens,roll=0,focus=None,f=4.):
    c=bpy.data.cameras.new('c');c.lens=lens;c.clip_end=4000;o=link(bpy.data.objects.new('c',c));o.location=p;o.rotation_euler=((V(to)-V(p)).to_track_quat('-Z','Y').to_matrix().to_4x4()@MX.Rotation(math.radians(roll),4,'Z')).to_euler();S.camera=o
    if focus:c.dof.use_dof=True;c.dof.focus_distance=focus;c.dof.aperture_fstop=f
    return o
def render(out,w,h,spp,exp=0.,look='AgX - Medium High Contrast'):
    r=S.render;r.engine='CYCLES';S.cycles.samples=spp;S.cycles.use_denoising=True;S.cycles.max_bounces=5;S.cycles.transparent_max_bounces=24;S.cycles.sample_clamp_indirect=6;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03;r.resolution_x,r.resolution_y=w,h;S.view_settings.view_transform='AgX';S.view_settings.look=look;S.view_settings.exposure=exp;r.filepath=out;bpy.ops.render.render(write_still=True)
