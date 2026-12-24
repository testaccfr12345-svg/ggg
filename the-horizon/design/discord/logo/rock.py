# stone letters + the real spear, shared by the logo scenes
import sys,os; TR_='/tmp/claude-0/s/616169558719/scratchpad/leg/tribe'; PH='/tmp/claude-0/s/616169558719/scratchpad/ph/tex/'; sys.path[:0]=[TR_,'/home/user/ggg/the-horizon/design/discord/logo']; os.chdir(TR_)
import bpy,math,random,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from cast import *
from mathutils import noise as mn
from mathutils.kdtree import KDTree
import glyphs as GL
s=bpy.context.scene
def img(t,p,nc=False,box=.25,coord='Object',sc=1.,off=(0,0,0)):
    i=bpy.data.images.load(PH+p,check_existing=True); i.colorspace_settings.name='Non-Color' if nc else 'sRGB'; n=t.nodes.new('ShaderNodeTexImage'); n.image=i; c=t.nodes.new('ShaderNodeTexCoord'); m=t.nodes.new('ShaderNodeMapping'); m.inputs['Scale'].default_value=(sc,)*3; m.inputs['Location'].default_value=off; t.links.new(c.outputs[coord],m.inputs[0]); t.links.new(m.outputs[0],n.inputs[0])
    if box: n.projection='BOX'; n.projection_blend=box
    return n.outputs[0]
def mixc(t,a,b,f=1.,mode='MIX'):
    x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode
    for i,v in((6,a),(7,b),(0,f)):
        if isinstance(v,(tuple,float,int)): x.inputs[i].default_value=v
        else: t.links.new(v,x.inputs[i])
    return x.outputs[2]
def rng(t,src,a,b,c,d):
    m=t.nodes.new('ShaderNodeMapRange'); [setattr(m.inputs[i],'default_value',v) for i,v in((1,a),(2,b),(3,c),(4,d))]; t.links.new(src,m.inputs[0]); return m.outputs[0]
def bump(t,b,src,st,dist):
    u=t.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value=st; u.inputs['Distance'].default_value=dist; t.links.new(src,u.inputs['Height'])
    if b.inputs['Normal'].links: t.links.new(b.inputs['Normal'].links[0].from_socket,u.inputs['Normal'])
    t.links.new(u.outputs[0],b.inputs['Normal'])
def new(name,rough=.8,spec=.3):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Specular IOR Level'].default_value=spec; return m,t,b
def stone(name='stone',tint=(.62,.58,.54,1),edge=(1.7,1.6,1.45,1),tex='rock_boulder_dry',sc=.42):
    m,t,b=new(name,.62,.4); c=mixc(t,img(t,tex+'_diff.jpg',sc=sc),tint,1.,'MULTIPLY'); g=t.nodes.new('ShaderNodeNewGeometry'); hi=rng(t,g.outputs['Pointiness'],.505,.56,0.,1.); lo=rng(t,g.outputs['Pointiness'],.40,.495,.30,1.)
    c=mixc(t,c,mixc(t,c,edge,1.,'MULTIPLY'),hi); cm=t.nodes.new('ShaderNodeCombineColor'); [t.links.new(lo,cm.inputs[i]) for i in range(3)]; t.links.new(mixc(t,c,cm.outputs[0],1.,'MULTIPLY'),b.inputs['Base Color']); bump(t,b,img(t,tex+'_disp.jpg',True,sc=sc),.55,.05); return m
def letter(name,contours,x,z,h,wk,depth,mat,seed,vox=.011):
    """one letter: cut out, thick, then knapped like the spear tip: many small flat chips, bigger ones on the edges"""
    cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'; cu.extrude=depth/2-.045; cu.bevel_depth=.045; cu.bevel_resolution=0; cu.offset=-.045
    for c in contours:
        sp=cu.splines.new('POLY'); sp.points.add(len(c)-1); sp.use_cyclic_u=True
        for p,(a,b) in zip(sp.points,c): p.co=(a*wk,b*h,0,1)
    o=bpy.data.objects.new(name,cu); s.collection.objects.link(o); bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    o=bpy.data.objects.new(name,me); s.collection.objects.link(o); md=o.modifiers.new('r','REMESH'); md.mode='VOXEL'; md.voxel_size=vox; bpy.context.view_layer.update(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=m2; me=m2
    n=len(me.vertices); co=np.empty(n*3,'f4'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); no=np.empty(n*3,'f4'); me.vertices.foreach_get('normal',no); no=no.reshape(-1,3); rs=np.random.default_rng(seed)
    from scipy.spatial import cKDTree
    d=np.zeros(n)
    for size,amp in((.42,.105),(.17,.030)):                 # flat chips in two sizes
        lo,hi=co.min(0)-size,co.max(0)+size; k=int(np.prod((hi-lo)/size)*1.1)+8; c=rs.uniform(lo,hi,(k,3)); tr=cKDTree(c); w=co+.25*size*np.sin(co[:,[1,2,0]]*9/size*.2); _,i=tr.query(w); tl=rs.normal(size=(k,3)); tl/=np.linalg.norm(tl,axis=1)[:,None]; d+=amp*(np.einsum('ij,ij->i',w-c[i],tl[i])/size-.10)
    fr=np.abs(no[:,2]); co+=no*(d*(1.-.35*(fr>.9)))[:,None]; me.vertices.foreach_set('co',co.ravel()); me.update(); me.shade_smooth()
    try: me.set_sharp_from_angle(angle=math.radians(28))
    except Exception: pass
    me.materials.clear(); me.materials.append(mat); o.matrix_world=Matrix.Translation((x,0,z))@Matrix.Rotation(math.pi/2,4,'X'); return o
def spear(length,x,y,z,thick=1.3,roll=60.,tilt=0.):
    o=game_stick('spear',1.)[0]; v=np.array([q.co for q in o.data.vertices]); k=length/np.ptp(v[:,1]); o.data.transform(Matrix.Diagonal((k*thick,k,k*thick,1))); o.data.transform(Matrix.Translation((-np.median(v[:,0])*k*thick,0,-np.median(v[:,2])*k*thick)))
    o.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(math.radians(tilt),4,'Y')@Matrix.Rotation(math.radians(roll),4,'Z')@Matrix.Rotation(math.pi/2,4,'X'); return o
def light(typ,p,to,e,c,size): l=bpy.data.lights.new('l',typ); l.energy=e; l.color=c; o=bpy.data.objects.new('l',l); o.location=p; o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); (setattr(l,'size',size) if typ=='AREA' else setattr(l,'angle' if typ=='SUN' else 'shadow_soft_size',size)); return o
def camera(p,to,lens,focus=None,fst=4.):
    c=bpy.data.cameras.new('c'); c.sensor_width=36; c.lens=lens; c.clip_end=5000; o=bpy.data.objects.new('c',c); o.location=p; o.rotation_euler=(Vector(to)-Vector(p)).to_track_quat('-Z','Y').to_euler(); s.collection.objects.link(o); s.camera=o
    if focus: c.dof.use_dof=True; c.dof.focus_distance=focus; c.dof.aperture_fstop=fst
    return o
def world(c,e): w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; q=w.node_tree.nodes['Background'].inputs; q[0].default_value=(*c,1); q[1].default_value=e
def render(px,spp,out,threads,vol=False):
    s.render.engine='CYCLES'; s.cycles.samples=spp; s.cycles.use_denoising=True; s.cycles.max_bounces=5; s.cycles.sample_clamp_indirect=4; s.render.threads_mode='FIXED'; s.render.threads=threads; s.render.resolution_x=s.render.resolution_y=px; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'; s.render.image_settings.file_format='PNG'; s.render.filepath=out; bpy.ops.render.render(write_still=True); print('OK',flush=True)
