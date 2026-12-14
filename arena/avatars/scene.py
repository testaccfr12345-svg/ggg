import sys, json, math, bpy, bmesh
from mathutils import Vector
A=json.load(open(sys.argv[-1]))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=A.get('samples',48); sc.cycles.use_denoising=True
sc.render.resolution_x, sc.render.resolution_y = A.get('res',[700,900])
sc.view_settings.view_transform='Standard'
W,H=585,559
TORSO={'U':(231,8,128,64),'F':(231,74,128,128),'D':(231,204,128,64),'R':(165,74,64,128),'L':(361,74,64,128),'B':(427,74,128,128)}
RA={'U':(217,289,64,64),'L':(19,355,64,128),'B':(85,355,64,128),'R':(151,355,64,128),'F':(217,355,64,128),'D':(217,485,64,64)}
LA={'U':(308,289,64,64),'F':(308,355,64,128),'L':(374,355,64,128),'B':(440,355,64,128),'R':(506,355,64,128),'D':(308,485,64,64)}
def srgb(c): return tuple(((v/255)**2.2) for v in c)+(1,)
def img_mat(name,paths,base):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value=0.75
    rgb=nt.nodes.new('ShaderNodeRGB'); rgb.outputs[0].default_value=srgb(base); cur=rgb.outputs[0]
    for path in paths:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path,check_existing=True); t.interpolation=A.get('interp','Linear')
        mix=nt.nodes.new('ShaderNodeMix'); mix.data_type='RGBA'
        nt.links.new(t.outputs['Alpha'],mix.inputs[0]); nt.links.new(cur,mix.inputs[6]); nt.links.new(t.outputs['Color'],mix.inputs[7])
        cur=mix.outputs[2]
    nt.links.new(cur,b.inputs['Base Color'])
    return m
def col_mat(name,c,rough=0.7,metal=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=srgb(c); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    return m
def box(name,center,size,regions,mat):
    x,y,z=[s/2 for s in size]; cx,cy,cz=center
    F={'F':[(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z)],'B':[(x,y,-z),(-x,y,-z),(-x,y,z),(x,y,z)],
       'R':[(-x,y,-z),(-x,-y,-z),(-x,-y,z),(-x,y,z)],'L':[(x,-y,-z),(x,y,-z),(x,y,z),(x,-y,z)],
       'U':[(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],'D':[(-x,y,-z),(x,y,-z),(x,-y,-z),(-x,-y,-z)]}
    bm=bmesh.new(); uvl=bm.loops.layers.uv.new()
    for k,vs in F.items():
        verts=[bm.verts.new((cx+a,cy+b,cz+c)) for a,b,c in vs]; f=bm.faces.new(verts)
        rx,ry,rw,rh=regions[k]
        uvs=[(rx/W,1-(ry+rh)/H),((rx+rw)/W,1-(ry+rh)/H),((rx+rw)/W,1-ry/H),(rx/W,1-ry/H)]
        for l,uv in zip(f.loops,uvs): l[uvl].uv=uv
    me=bpy.data.meshes.new(name); bm.to_mesh(me); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    o.data.materials.append(mat); bev=o.modifiers.new('b','BEVEL'); bev.width=0.03; bev.segments=2
    return o
shirt=img_mat('shirt',[A['shirt']],A['skin']); pants=img_mat('pants',[A['pants']],A['skin']); tm=img_mat('torso',[A['pants'],A['shirt']],A['skin'])
box('Torso',(0,0,3),(2,1,2),TORSO,tm)
box('RArm',(-1.5,0,3),(1,1,2),RA,shirt); box('LArm',(1.5,0,3),(1,1,2),LA,shirt)
box('RLeg',(-0.5,0,1),(1,1,2),RA,pants); box('LLeg',(0.5,0,1),(1,1,2),LA,pants)
bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=0.6,depth=1.2,location=(0,0,4.6))
head=bpy.context.object; bv=head.modifiers.new('b','BEVEL'); bv.width=0.22; bv.segments=6; bv.limit_method='ANGLE'
bpy.ops.object.modifier_apply(modifier='b')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.loopcut_slice(number_cuts=0) if False else None; bpy.ops.object.mode_set(mode='OBJECT')
bm=bmesh.new(); bm.from_mesh(head.data); side=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z)>0.3]; bmesh.ops.subdivide_edges(bm,edges=side,cuts=12,use_grid_fill=True); bm.to_mesh(head.data); bm.free()
me=head.data
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
uvl=me.uv_layers.new(name='FaceUV')
for poly in me.polygons:
    for li in poly.loop_indices:
        v=me.vertices[me.loops[li].vertex_index].co
        uvl.data[li].uv=((v.x+0.6)/1.2,(v.z+0.7)/1.2)
hm=bpy.data.materials.new('head'); hm.use_nodes=True; nt=hm.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=0.6
t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(A['face'])
uvn=nt.nodes.new('ShaderNodeUVMap'); uvn.uv_map='FaceUV'; nt.links.new(uvn.outputs['UV'],t.inputs['Vector'])
geo=nt.nodes.new('ShaderNodeNewGeometry'); sep=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(geo.outputs['Normal'],sep.inputs[0])
mul=nt.nodes.new('ShaderNodeMath'); mul.operation='MULTIPLY'; mul.inputs[1].default_value=-3; mul.use_clamp=True; nt.links.new(sep.outputs['Y'],mul.inputs[0])
m2=nt.nodes.new('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.use_clamp=True; nt.links.new(mul.outputs[0],m2.inputs[0]); nt.links.new(t.outputs['Alpha'],m2.inputs[1])
mix=nt.nodes.new('ShaderNodeMix'); mix.data_type='RGBA'; mix.inputs[6].default_value=srgb(A['skin'])
nt.links.new(m2.outputs[0],mix.inputs[0]); nt.links.new(t.outputs['Color'],mix.inputs[7]); nt.links.new(mix.outputs[2],b.inputs['Base Color'])
head.data.materials.append(hm)
hc=A.get('helmet')
if hc:
    hmat=col_mat('helmet',hc,0.8); dk=col_mat('hdark',(30,30,30),0.6)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=0.74,location=(0,0.03,4.72))
    h=bpy.context.object; h.scale=(1.0,1.06,0.9)
    bm=bmesh.new(); bm.from_mesh(h.data)
    kill=[v for v in bm.verts if v.co.z< -0.12 or (v.co.y< -0.25 and v.co.z< 0.2)]
    bmesh.ops.delete(bm,geom=kill,context='VERTS'); bm.to_mesh(h.data); bm.free()
    s=h.modifiers.new('s','SOLIDIFY'); s.thickness=0.07; s.offset=1; h.modifiers.new('sub','SUBSURF').levels=1
    h.data.materials.append(hmat)
    for sx in (-1,1):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(sx*0.78,0.05,4.68)); r=bpy.context.object; r.scale=(0.06,0.62,0.12); r.data.materials.append(dk)
        bpy.ops.mesh.primitive_cube_add(size=1,location=(sx*0.66,-0.02,4.25)); st=bpy.context.object; st.scale=(0.05,0.06,0.55); st.rotation_euler=(0,sx*0.12,0); st.data.materials.append(dk)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-0.7,4.98)); n=bpy.context.object; n.scale=(0.3,0.12,0.18); n.rotation_euler=(0.35,0,0); n.data.materials.append(dk)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.32,0.34,0.38,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.6
bpy.ops.object.light_add(type='SUN',location=(4,-6,8)); L=bpy.context.object; L.data.energy=3.2; L.rotation_euler=(math.radians(50),0,math.radians(30))
bpy.ops.object.light_add(type='AREA',location=(-5,-4,5)); L2=bpy.context.object; L2.data.energy=250; L2.data.size=5; L2.rotation_euler=(math.radians(60),0,math.radians(-50))
bpy.ops.mesh.primitive_plane_add(size=30,location=(0,0,0)); fl=bpy.context.object; fl.data.materials.append(col_mat('floor',(70,72,76),0.9))
cam=bpy.data.cameras.new('c'); cam.lens=60; co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co); sc.camera=co
for i,(pos,tgt) in enumerate(A['views']):
    co.location=Vector(pos); d=Vector(tgt)-co.location; co.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=A['out']+'_%d.png'%i; bpy.ops.render.render(write_still=True)
