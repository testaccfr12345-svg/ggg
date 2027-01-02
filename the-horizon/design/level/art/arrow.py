import bpy,numpy as np,sys,math
from PIL import Image
S='/tmp/claude-0/s/616169558719/scratchpad/'
rng=np.random.default_rng(11)
def noise(shape,cell,oct=4,seed=0):
    g=np.random.default_rng(seed); H,W=shape; o=np.zeros(shape); a=1
    for k in range(oct):
        c=max(2,cell/2**k); n=g.normal(size=(int(H/c)+3,int(W/c)+3)); y=np.arange(H)/c; x=np.arange(W)/c; yi=y.astype(int); xi=x.astype(int); fy=(y-yi)[:,None]; fx=(x-xi)[None]; fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
        o+=a*((n[yi][:,xi]*(1-fx)+n[yi][:,xi+1]*fx)*(1-fy)+(n[yi+1][:,xi]*(1-fx)+n[yi+1][:,xi+1]*fx)*fy); a*=.5
    return o/o.std()
def mesh(name,X,Y,Z,mask,col,rough):
    H,W=Z.shape; v=np.stack([X,Y,Z],-1).reshape(-1,3).astype('f4'); i=np.arange(H*W).reshape(H,W)
    m=mask[:-1,:-1]&mask[1:,:-1]&mask[:-1,1:]&mask[1:,1:]; q=np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1)[m]
    me=bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co',v.ravel()); me.loops.add(q.size); me.loops.foreach_set('vertex_index',q.ravel()); me.polygons.add(len(q)); me.polygons.foreach_set('loop_start',np.arange(len(q))*4); me.update(calc_edges=True); me.polygons.foreach_set('use_smooth',np.ones(len(q),bool))
    a=me.color_attributes.new('C','FLOAT_COLOR','POINT'); c=np.concatenate([col.reshape(-1,3),rough.reshape(-1,1)],1).astype('f4'); a.data.foreach_set('color',c.ravel()); ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob); ob.data.materials.append(MAT); return ob
def setup(w,h,ortho):
    global MAT
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.use_denoising=False; s.render.film_transparent=True; s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='Standard'; s.render.threads_mode='FIXED'; s.render.threads=4
    MAT=bpy.data.materials.new('m'); MAT.use_nodes=True; n=MAT.node_tree; b=n.nodes['Principled BSDF']; a=n.nodes.new('ShaderNodeAttribute'); a.attribute_name='C'; n.links.new(a.outputs['Color'],b.inputs['Base Color']); n.links.new(a.outputs['Alpha'],b.inputs['Roughness'])
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); c.data.type='ORTHO'; c.data.ortho_scale=ortho; c.location=(0,-.9,6); c.rotation_euler=(math.atan2(.9,6),0,0); s.camera=c
    for loc,e,size,col in(((-3,3.2,4.2),260,1.2,(1,.95,.86)),((3.5,-1.5,3),45,3,(.75,.86,1)),((0,4,1.2),70,1.5,(1,.9,.75))):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=size; l.color=col; o=bpy.data.objects.new('l',l); o.location=loc; s.collection.objects.link(o); from mathutils import Vector; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.62,1); w.node_tree.nodes['Background'].inputs[1].default_value=.35
def lin(h): c=np.array([int(h[i:i+2],16)/255 for i in(1,3,5)]); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def out(n): bpy.context.scene.render.filepath=S+'lv3d/'+n; bpy.ops.render.render(write_still=True)
def stone(paint):
    setup(512,512,2.35); N=760; g=np.linspace(-1.12,1.12,N); X,Y=np.meshgrid(g,g); g2=np.random.default_rng(4)
    Z=np.full((N,N),.30)+noise((N,N),150,4,3)*.010+noise((N,N),16,3,5)*.0035
    warp=noise((N,N),70,3,8)*.018
    th=np.linspace(0,2*np.pi,11,endpoint=False)+g2.uniform(-.2,.2,11)
    R=np.full((N,N),9.)
    for t in th:
        d=g2.uniform(.86,.98); sl=g2.uniform(1.1,2.2); p=X*np.cos(t)+Y*np.sin(t)+warp; Z=np.minimum(Z,(d-p)*sl); R=np.minimum(R,d/np.maximum(1e-3,(X*np.cos(t)+Y*np.sin(t))/np.maximum(1e-6,np.hypot(X,Y))))
    for t in g2.uniform(0,2*np.pi,9):  # small chips on the rim
        cx,cy=.86*np.cos(t),.86*np.sin(t); d=np.hypot(X-cx,Y-cy); Z=np.minimum(Z,.12+d*1.15)
    rel=np.hypot(X,Y)/R; gr=np.exp(-((rel-.735+noise((N,N),40,2,9)*.006)/.043)**4); Z=Z-gr*.055
    im=np.asarray(Image.open(TEX).convert('RGB').resize((N,N)),float)/255; L=im.mean(2); L=(L-L.mean())/L.std()
    base=lin('#6f675b')*(1+.24*L[...,None]*.8)*(1+.08*noise((N,N),190,3,2)[...,None]); edge=np.clip((.27-Z)*2.2,0,1)[...,None]*(1-gr[...,None]); base=base*(1+.55*edge); base=base*(1-gr[...,None]*.62)
    ro=np.full((N,N),.72)
    if paint: k=np.clip(gr*1.25-.12+noise((N,N),9,3,21)*.10,0,1)[...,None]; base=base*(1-k)+lin('#E9B949')*(1+.10*noise((N,N),22,3,6)[...,None])*k*1.25
    mesh('stone',X,Y,Z,Z>0,np.clip(base,.005,.95),ro); out('stone_full.png' if paint else 'stone_empty.png')
def bone(paint):
    setup(1280,256,5.2); W,H=1500,330; gx=np.linspace(-2.5,2.5,W); gy=np.linspace(-.55,.55,H); X,Y=np.meshgrid(gx,gy); ax=np.abs(X)
    bend=.05*np.cos(X*.8+.3)-.03; Yb=Y-bend; wob=.012*noise((1,W),240,2,1)
    sm=lambda p,q,k: np.log(np.exp(p*k)+np.exp(q*k))/k
    # one real joint (right), other end broken off long ago (left)
    shaft=.150+.018*np.clip(-X/2,0,1)+.12*np.clip((X-1.25)/.85,0,1)**1.8+wob; h=np.clip((shaft*np.clip((2.32-X)/.30,0,1)**.5)**2-Yb**2,0,None)**.5
    brk=-2.18+.16*np.abs(noise((H,1),34,3,5))+.25*(Yb/.16)*.35; h=np.where(X>brk,h,0)
    k1=np.clip(.185**2-((X-2.12)/1.15)**2-(Yb-.105)**2,0,None)**.5; k2=np.clip(.165**2-((X-2.17)/1.1)**2-(Yb+.115)**2,0,None)**.5
    Z=np.where((h>0)|(k1>0)|(k2>0),sm(sm(h,k1,22),k2,22)-.05,0)
    Z=np.where(X<brk+.07,Z*np.clip((X-brk)/.07,0,1)**.5,Z)
    Z0=Z.copy(); Z=Z+(noise((H,W),60,3,3)*.004+noise((H,W),10,2,4)*.0016)*(Z>0)
    gr=np.zeros_like(Z); jit=np.random.default_rng(9)
    for i in range(10):
        x=-1.62+i*.262+(.17 if i>4 else 0)+jit.uniform(-.012,.012); sl=jit.uniform(-.14,.14); w=.030+jit.uniform(-.003,.004); gr=np.maximum(gr,np.exp(-((X-x-(Yb*sl))/w)**4)*np.clip((shaft*.88-np.abs(Yb))/.03,0,1))
    Z=np.where(Z>0,np.maximum(Z-gr*.085,.01),0)
    n1=noise((H,W),130,4,7); n2=noise((H,W),14,3,8); c=lin('#d8c49a')*(1+.10*n1[...,None]+.05*n2[...,None]); st=np.clip(.34+.42*noise((H,W),90,4,12)+.55*np.clip((ax-1.6)/.8,0,1),0,1)[...,None]; c=c*(1-st*.62)+lin('#7a5a36')*st*.62; cr=np.clip(1-np.abs(noise((H,W),34,3,15))*16,0,1)[...,None]*(ax[...,None]>.2)*.5; c=c*(1-cr); c=c*(1-gr[...,None]*.72)
    if paint: k=np.clip(gr*1.3-.1+noise((H,W),7,3,22)*.09,0,1)[...,None]; c=c*(1-k)+lin('#E9B949')*k*1.25
    mesh('bone',X,Y,Z,Z>0.004,np.clip(c,.005,.95),np.full(Z.shape,.5)); out('bone_full.png' if paint else 'bone_empty.png')

def arrow(paint):
    setup(400,560,2.75); bpy.context.scene.camera.data.sensor_fit='VERTICAL'; H,W=840,600; gx=np.linspace(-.98,.98,W); gy=np.linspace(1.37,-1.37,H); X,Y=np.meshgrid(gx,gy); g=np.random.default_rng(23)
    t=np.clip((1.22-Y)/1.75,0,1); w=.70*np.sin(t*np.pi/2)**.86                      # leaf blade
    w=np.where(Y<-.53,np.clip(.70-(-.53-Y)*2.3,.30,None),w); w=np.where(Y<-.86,.30+.13*np.clip((-.86-Y)/.2,0,1),w)
    w=w+.014*noise((H,1),26,3,3)*(w>.05); base=-1.13+.05*np.cos(X*4)+.012*noise((1,W),40,2,4); m=(np.abs(X)<w)&(Y>base)&(Y<1.22)
    e=np.minimum(w-np.abs(X),(Y-base)*.9); Z=np.minimum(e*.62,.25)+.02
    for i in range(190):   # flake scars from both edges to the middle
        y=g.uniform(-1.12,1.18); sd=g.choice([-1,1]); wy=np.interp(-y,-gy,w[:,0]); r=g.uniform(.10,.26); x=sd*(wy-g.uniform(-.02,.24)); an=g.uniform(-.5,.5)
        dx=(X-x)*np.cos(an)+(Y-y)*np.sin(an); dy=-(X-x)*np.sin(an)+(Y-y)*np.cos(an); d=np.sqrt((dx/1.7)**2+dy**2); zc=np.interp(abs(x),[0,max(wy,.05)],[.21,.02])
        Z=np.where(d<r*1.6,np.minimum(Z,zc-.012+(d/r)**2*.05),Z)
    Z=Z+noise((H,W),9,2,4)*.0011; n=noise((H,W),230,2,31)+.16*noise((H,W),46,2,32); n2=noise((H,W),280,2,47)+.14*noise((H,W),44,2,42)
    v=np.maximum(np.clip(1.5-np.abs(n)*8.5,0,1),np.clip(1.4-np.abs(n2)*11,0,1)*.97)*np.clip(e/.05,0,1); Z=Z-v*.016
    b=lin('#57504a')*(1+.16*noise((H,W),120,4,8)[...,None]); thin=np.clip(1-e/.13,0,1)[...,None]; b=b*(1-thin*.5)+lin('#a08c74')*thin*.5; b=b*(1-v[...,None]*.6); ro=np.full((H,W),.33)
    if paint: k=np.clip(v*1.5-.12,0,1); b=b*(1-k[...,None])+lin('#F0BC45')*1.3*k[...,None]; ro=ro+k*.1
    mesh('arrow',X,Y,Z,m,np.clip(b,.004,.95),ro); out('arrow_full.png' if paint else 'arrow_empty.png')
TEX=sys.argv[-1]
for p in(0,1): arrow(p)
