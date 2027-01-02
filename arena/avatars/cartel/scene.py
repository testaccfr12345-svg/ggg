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

cp=A.get('cap')
if cp:
    import numpy as np
    prof=[(0,0.36),(0.3,0.355),(0.55,0.31),(0.72,0.2),(0.79,0.08),(0.75,-0.02),(0.66,-0.07),(0.625,-0.08)]
    K=60;J=96
    def pr(t):
        f=t*(len(prof)-1);i=min(int(f),len(prof)-2);u=f-i
        a,b=prof[i],prof[i+1]
        return a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u
    bm=bmesh.new();rows=[]
    for k in range(1,K+1):
        t=k/K;rho,z=pr(t);row=[]
        for j in range(J):
            th=2*math.pi*j/J
            seam=0
            for m in range(8):
                dth=(th-m*math.pi/4+math.pi)%(2*math.pi)-math.pi
                seam=max(seam,math.exp(-(dth/0.05)**2))
            puff=1-0.035*seam*min(1,t*3)*(1 if t<0.92 else 0)
            x=rho*math.sin(th)*puff;y=-rho*math.cos(th)*puff*1.07
            fr=max(0,math.cos(th))
            z2=z-0.11*fr*min(1,t*1.4)*(rho/0.79)-0.02*seam*min(1,t*3)*(t<0.92)
            row.append(bm.verts.new((x,y+0.02,4.98+z2)))
        rows.append(row)
    top=bm.verts.new((0,0.02,4.98+prof[0][1]))
    for j in range(J): bm.faces.new((top,rows[0][j],rows[0][(j+1)%J]))
    for k in range(K-1):
        for j in range(J): bm.faces.new((rows[k][j],rows[k+1][j],rows[k+1][(j+1)%J],rows[k][(j+1)%J]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('crown');bm.to_mesh(me);bm.free()
    cr=bpy.data.objects.new('crown',me);sc.collection.objects.link(cr)
    for p in me.polygons: p.use_smooth=True
    so=cr.modifiers.new('s','SOLIDIFY');so.thickness=0.03;so.offset=-1
    cm=bpy.data.materials.new('tweed');cm.use_nodes=True;nt=cm.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.95
    tc=nt.nodes.new('ShaderNodeTexCoord');mp=nt.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(cp.get('scale',2.2),)*3
    tx=nt.nodes.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(cp['tex']);tx.projection='BOX';tx.projection_blend=0.35
    nt.links.new(tc.outputs['Object'],mp.inputs['Vector']);nt.links.new(mp.outputs['Vector'],tx.inputs['Vector'])
    tint=nt.nodes.new('ShaderNodeMix');tint.data_type='RGBA';tint.blend_type='MULTIPLY';tint.inputs[0].default_value=1.0;tint.inputs[7].default_value=srgb(cp.get('tint',[255,255,255]))
    nt.links.new(tx.outputs['Color'],tint.inputs[6]);nt.links.new(tint.outputs[2],b.inputs['Base Color'])
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=0.35;bp.inputs['Distance'].default_value=0.01
    nt.links.new(tx.outputs['Color'],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    cr.data.materials.append(cm)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,radius=0.075,location=(0,0.02,4.98+prof[0][1]))
    bt=bpy.context.object;bt.scale=(1,1,0.45);bt.data.materials.append(cm)
    for p in bt.data.polygons: p.use_smooth=True
    bm=bmesh.new();N=40;outer=[];inner=[]
    for i in range(N+1):
        th=-1.25+2.5*i/N
        ri=0.64;ro=0.64+0.34*math.cos(th*0.95)**1.6
        for r,lst in ((ri,inner),(ro,outer)):
            x=r*math.sin(th);y=-r*math.cos(th)*1.07
            drop=0.07*max(0,(r-0.64))/0.34
            lst.append(bm.verts.new((x,y+0.02,4.9-drop)))
    for i in range(N): bm.faces.new((inner[i],outer[i],outer[i+1],inner[i+1]))
    me=bpy.data.meshes.new('brim');bm.to_mesh(me);bm.free()
    br=bpy.data.objects.new('brim',me);sc.collection.objects.link(br)
    for p in me.polygons: p.use_smooth=True
    so=br.modifiers.new('s','SOLIDIFY');so.thickness=0.045;br.modifiers.new('sub','SUBSURF').levels=1
    br.data.materials.append(cm)

pc=A.get('pcap')
if pc:
    fm=bpy.data.materials.new('pcap');fm.use_nodes=True;nt=fm.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.9
    b.inputs['Base Color'].default_value=srgb(pc['color'])
    nz=nt.nodes.new('ShaderNodeTexNoise');nz.inputs['Scale'].default_value=180;nz.inputs['Detail'].default_value=6
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=0.25;bp.inputs['Distance'].default_value=0.005
    nt.links.new(nz.outputs['Fac'],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    dm=bpy.data.materials.new('pcapd');dm.use_nodes=True;db=dm.node_tree.nodes['Principled BSDF'];db.inputs['Roughness'].default_value=0.85
    db.inputs['Base Color'].default_value=srgb([int(c*0.72) for c in pc['color']])
    z0=pc.get('z',4.98);hgt=pc.get('h',0.4);R=pc.get('r',0.645)
    bm=bmesh.new();J=96;K=24;rows=[]
    for k in range(K+1):
        t=k/K
        z=z0+hgt*t
        rr=R*(1+0.05*math.sin(t*math.pi*0.9))
        if t>0.8: rr*=math.sqrt(max(0,1-((t-0.8)/0.2)**2))*0.25+0.75
        if pc.get('dome'):
            ph=t*math.pi/2*0.985
            z=z0+hgt*math.sin(ph);rr=R*math.cos(ph)
        row=[]
        for j in range(J):
            th=2*math.pi*j/J
            fr=max(0,math.cos(th))
            seam=0
            for m in range(6):
                dth=(th-m*math.pi/3+math.pi)%(2*math.pi)-math.pi
                seam=max(seam,math.exp(-(dth/0.035)**2))
            r2=rr*(1-0.012*seam*(t>0.25))
            row.append(bm.verts.new((r2*math.sin(th),-r2*math.cos(th)*1.04,z-pc.get('tilt',0.03)*fr*t)))
        rows.append(row)
    c=bm.verts.new((0,0,z0+hgt-0.005))
    for k in range(K):
        for j in range(J): bm.faces.new((rows[k][j],rows[k][(j+1)%J],rows[k+1][(j+1)%J],rows[k+1][j]))
    for j in range(J): bm.faces.new((rows[K][j],rows[K][(j+1)%J],c))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('pcap');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('pcap',me);sc.collection.objects.link(o);o.data.materials.append(fm)
    for p in me.polygons: p.use_smooth=True
    so=o.modifiers.new('s','SOLIDIFY');so.thickness=0.025;so.offset=-1
    bpy.ops.mesh.primitive_cylinder_add(vertices=96,radius=R+0.012,depth=0.1,location=(0,0,z0+0.05))
    bd=bpy.context.object;bd.scale=(1,1.04,1);bd.data.materials.append(dm)
    for p in bd.data.polygons: p.use_smooth=True
    bm=bmesh.new();N=40;outer=[];inner=[]
    for i in range(N+1 if pc.get('visor',0.3)>0 else 0):
        th=-1.2+2.4*i/N
        ri=R;ro=R+pc.get('visor',0.3)*math.cos(th*1.05)**1.4
        for r,lst in ((ri,inner),(ro,outer)):
            x=r*math.sin(th);y=-r*math.cos(th)*1.04
            drop=0.1*max(0,(r-R))/0.3
            lst.append(bm.verts.new((x,y,z0+0.02-drop)))
    for i in range(len(inner)-1): bm.faces.new((inner[i],outer[i],outer[i+1],inner[i+1]))
    me=bpy.data.meshes.new('visor');bm.to_mesh(me);bm.free()
    v=bpy.data.objects.new('visor',me);sc.collection.objects.link(v)
    for p in me.polygons: p.use_smooth=True
    so=v.modifiers.new('s','SOLIDIFY');so.thickness=0.04;v.modifiers.new('sub','SUBSURF').levels=1
    v.data.materials.append(fm)

bn=A.get('beanie')
if bn:
    km=bpy.data.materials.new('knit');km.use_nodes=True;nt=km.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.95
    b.inputs['Base Color'].default_value=srgb(bn['color'])
    try: b.inputs['Sheen Weight'].default_value=0.4
    except Exception: pass
    tc=nt.nodes.new('ShaderNodeTexCoord');wv=nt.nodes.new('ShaderNodeTexWave');wv.wave_type='BANDS';wv.bands_direction='Z';wv.inputs['Scale'].default_value=60;wv.inputs['Distortion'].default_value=1.5
    nz=nt.nodes.new('ShaderNodeTexNoise');nz.inputs['Scale'].default_value=260
    mx=nt.nodes.new('ShaderNodeMath');mx.operation='ADD'
    nt.links.new(tc.outputs['Object'],wv.inputs['Vector']);nt.links.new(wv.outputs['Fac'],mx.inputs[0]);nt.links.new(nz.outputs['Fac'],mx.inputs[1])
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=0.35;bp.inputs['Distance'].default_value=0.004
    nt.links.new(mx.outputs[0],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    R=bn.get('r',0.6);z0=bn.get('z',5.0);hgt=bn.get('h',0.38);NR=bn.get('ribs',44);cuff=bn.get('cuff',0.15)
    def rib(th,amp): return 1+amp*(0.5+0.5*math.cos(NR*th))**1.5
    bm=bmesh.new();J=NR*8;K=40;rows=[]
    for k in range(K+1):
        t=k/K;ph=t*math.pi/2*0.995
        c,sn=math.cos(ph),math.sin(ph)
        rr=R*(c**(2/2.6));zz=hgt*(sn**(2/2.6))
        a=0.03*max(0,1-t/0.85)
        row=[]
        for j in range(J):
            th=2*math.pi*j/J;r2=rr*rib(th,a)
            row.append(bm.verts.new((r2*math.sin(th),-r2*math.cos(th),z0+zz)))
        rows.append(row)
    top=bm.verts.new((0,0,z0+hgt))
    for k in range(K):
        for j in range(J): bm.faces.new((rows[k][j],rows[k][(j+1)%J],rows[k+1][(j+1)%J],rows[k+1][j]))
    for j in range(J): bm.faces.new((rows[K][j],rows[K][(j+1)%J],top))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('beanie');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('beanie',me);sc.collection.objects.link(o);o.data.materials.append(km)
    for p in me.polygons: p.use_smooth=True
    bm=bmesh.new();K2=24;rows=[]
    for k in range(K2):
        a=2*math.pi*k/K2
        dr=0.03*math.cos(a);dz=cuff/2*math.sin(a)
        dr=0.035+0.035*math.copysign(abs(math.cos(a))**0.5,math.cos(a))
        dz=cuff/2*math.copysign(abs(math.sin(a))**0.6,math.sin(a))
        row=[]
        for j in range(J):
            th=2*math.pi*j/J;r2=(R-0.01+dr)*rib(th,0.035*max(0,math.cos(a)))
            row.append(bm.verts.new((r2*math.sin(th),-r2*math.cos(th),z0+cuff/2-0.02+dz)))
        rows.append(row)
    for k in range(K2):
        for j in range(J): bm.faces.new((rows[k][j],rows[k][(j+1)%J],rows[(k+1)%K2][(j+1)%J],rows[(k+1)%K2][j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('cuff');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('cuff',me);sc.collection.objects.link(o);o.data.materials.append(km)
    for p in me.polygons: p.use_smooth=True

bt=A.get('beret')
if bt:
    fm=bpy.data.materials.new('felt');fm.use_nodes=True;nt=fm.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.95
    b.inputs['Base Color'].default_value=srgb(bt['color'])
    nz=nt.nodes.new('ShaderNodeTexNoise');nz.inputs['Scale'].default_value=300;nz.inputs['Detail'].default_value=8
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=0.15;bp.inputs['Distance'].default_value=0.003
    nt.links.new(nz.outputs['Fac'],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    J=160;bm=bmesh.new();rows=[]
    zT=bt.get('top',5.34);OX=-0.08
    def RZ(th):
        c=-math.sin(th)
        sl=bt.get('slouch',1.0)
        R=max(0.7,0.76+0.15*sl*c-0.03*math.cos(th)**2)
        zr=5.15-0.15*sl*max(0,c)**1.5
        return R,zr
    def prof(th):
        R,zr=RZ(th)
        pts=[(0.622,4.97),(0.622,5.0)]
        for i in range(1,7):
            u=i/6;pts.append((0.622+(R-0.04-0.622)*u,5.0+(zr-0.05-5.0)*u))
        for i in range(1,9):
            a=-math.pi/2+math.pi*i/8*0.9
            pts.append((R-0.04+0.04*math.cos(a),zr-0.01+0.04*math.sin(a)))
        Rs,zs=pts[-1]
        N=36
        for i in range(1,N+1):
            u=i/N*0.985
            pts.append((Rs*(1-u),zs+(zT-zs)*(1-(1-u)**3)))
        return pts
    for j in range(J):
        th=2*math.pi*j/J;row=[]
        for (r,z) in prof(th):
            k=min(1,max(0,(5.0-z)/-0.1)) if z>5.0 else 0
            row.append(bm.verts.new((r*math.sin(th)+OX*k,-r*math.cos(th),z)))
        rows.append(row)
    n=len(rows[0]);top=bm.verts.new((OX,0,zT))
    for j in range(J):
        a,b2=rows[j],rows[(j+1)%J]
        for i in range(n-1): bm.faces.new((a[i],b2[i],b2[i+1],a[i+1]))
        bm.faces.new((a[n-1],b2[n-1],top))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('beret');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('beret',me);sc.collection.objects.link(o);o.data.materials.append(fm)
    for p in me.polygons: p.use_smooth=True
    o.modifiers.new('sub','SUBSURF').levels=1
    lm=col_mat('band',(26,24,22),0.5)
    bpy.ops.mesh.primitive_cylinder_add(vertices=128,radius=0.624,depth=0.035,location=(0,0,4.985))
    bd=bpy.context.object;bd.data.materials.append(lm)
    for p in bd.data.polygons: p.use_smooth=True
    th=0.62;R,zr=RZ(th);u=0.1
    rr=(R-0.01)*(1-u);zb=zr+(zT-zr)*(1-(1-u)**3)+0.01
    bx,by=rr*math.sin(th)+OX,-rr*math.cos(th)
    rot=(math.pi/2-0.55,0,th)
    gm=col_mat('badge',(200,165,70),0.35,1.0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=0.1,depth=0.03,location=(bx,by,zb),rotation=rot)
    bg=bpy.context.object;bg.data.materials.append(gm)
    bpy.ops.mesh.primitive_cylinder_add(vertices=5,radius=0.06,depth=0.02,location=(bx*1.025,by*1.025,zb+0.004),rotation=rot)
    st=bpy.context.object;st.data.materials.append(col_mat('badge2',(150,30,30),0.5))
    if not bt.get('star',True): bpy.data.objects.remove(st)

hr=A.get('hair')
if hr:
    hm=bpy.data.materials.new('hair');hm.use_nodes=True;nt=hm.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.8
    b.inputs['Base Color'].default_value=srgb(hr['color'])
    nz=nt.nodes.new('ShaderNodeTexNoise');nz.inputs['Scale'].default_value=420;nz.inputs['Detail'].default_value=4
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=0.4;bp.inputs['Distance'].default_value=0.004
    nt.links.new(nz.outputs['Fac'],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    def bottom(th):
        a=abs(((th+math.pi)%(2*math.pi))-math.pi)
        if a<0.95: return 5.06
        if a<1.25: return 5.06-(a-0.95)/0.3*0.36
        if a<1.45: return 4.70+(a-1.25)/0.2*0.06
        return 4.76-(a-1.45)/(math.pi-1.45)*0.14
    J=128;K=30;R=0.618;bm=bmesh.new();rows=[]
    for k in range(K+1):
        t=k/K;row=[]
        for j in range(J):
            th=2*math.pi*j/J;zb=bottom(th);zt=hr.get('zt',5.2)
            if t<0.6:
                z=zb+(zt-zb)*(t/0.6);rr=R*(1-0.03*(1-min(1,t/0.08)))
            else:
                ph=(t-0.6)/0.4*math.pi/2*0.98
                z=zt+hr.get('dome',0.08)*math.sin(ph);rr=R*math.cos(ph)
            row.append(bm.verts.new((rr*math.sin(th),-rr*math.cos(th),z)))
        rows.append(row)
    top=bm.verts.new((0,0,hr.get('zt',5.2)+hr.get('dome',0.08)))
    for k in range(K):
        for j in range(J): bm.faces.new((rows[k][j],rows[k][(j+1)%J],rows[k+1][(j+1)%J],rows[k+1][j]))
    for j in range(J): bm.faces.new((rows[K][j],rows[K][(j+1)%J],top))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('hair');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('hair',me);sc.collection.objects.link(o);o.data.materials.append(hm)
    for p in me.polygons: p.use_smooth=True
    so=o.modifiers.new('s','SOLIDIFY');so.thickness=0.025;so.offset=1

def felt(name,c,sc_=300,st=0.15):
    m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.92
    b.inputs['Base Color'].default_value=srgb(c)
    nz=nt.nodes.new('ShaderNodeTexNoise');nz.inputs['Scale'].default_value=sc_;nz.inputs['Detail'].default_value=8
    bp=nt.nodes.new('ShaderNodeBump');bp.inputs['Strength'].default_value=st;bp.inputs['Distance'].default_value=0.003
    nt.links.new(nz.outputs['Fac'],bp.inputs['Height']);nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
    return m
def grid_obj(name,rows,mat,closed=True,cap=None,sub=1,solid=0.0):
    bm=bmesh.new();V=[[bm.verts.new(p) for p in r] for r in rows];J=len(V[0])
    for k in range(len(V)-1):
        for j in range(J if closed else J-1):
            bm.faces.new((V[k][j],V[k][(j+1)%J],V[k+1][(j+1)%J],V[k+1][j]))
    if cap is not None:
        c=bm.verts.new(cap)
        for j in range(J): bm.faces.new((V[-1][j],V[-1][(j+1)%J],c))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);o.data.materials.append(mat)
    for p in me.polygons: p.use_smooth=True
    if solid: m=o.modifiers.new('s','SOLIDIFY');m.thickness=solid;m.offset=-1
    if sub: o.modifiers.new('sub','SUBSURF').levels=sub
    return o
cb=A.get('cowboy')
if cb:
    fm=felt('cowboy',cb['color'],260,0.12)
    z0=4.98;J=128;rx,ry=0.66,0.72;H=cb.get('h',0.58);zt=z0+H
    rows=[]
    for k in range(25):
        t=k/24;row=[]
        for j in range(J):
            th=2*math.pi*j/J
            tp=1-0.08*t
            d=abs(((th+math.pi)%(2*math.pi))-math.pi)
            pin=1-0.13*math.exp(-((d-0.62)/0.28)**2)*t**2
            row.append((rx*tp*pin*math.sin(th),-ry*tp*pin*math.cos(th),z0+H*t))
        rows.append(row)
    top=rows[-1]
    for k in range(1,13):
        s2=1-k/12;row=[]
        for j in range(J):
            x,y,_=top[j];X,Y=x*s2,y*s2
            cr=0.15*math.exp(-(X/0.14)**2)*math.sqrt(max(0,1-(Y/(ry*0.92))**2))
            row.append((X,Y,zt+0.05*(1-s2**2)-cr))
        rows.append(row)
    grid_obj('crown',rows,fm,True,(0,0,zt+0.05-0.15),1,0.03)
    rows=[]
    for k in range(17):
        t=k/16;row=[]
        for j in range(J):
            th=2*math.pi*j/J
            R0x,R0y=rx-0.01,ry-0.01;R1x,R1y=1.12,1.28
            x=(R0x+(R1x-R0x)*t)*math.sin(th);y=-(R0y+(R1y-R0y)*t)*math.cos(th)
            z=z0+0.02+cb.get('curl',0.34)*math.sin(th)**2*t**2.2-0.07*math.cos(th)**2*t**1.5*(1 if math.cos(th)>0 else 0.4)
            row.append((x,y,z))
        rows.append(row)
    br=grid_obj('brim',rows,fm,True,None,1,0)
    m=br.modifiers.new('s2','SOLIDIFY');m.thickness=0.04;m.offset=0
    br.modifiers.move(len(br.modifiers)-1,0)
    rows=[]
    for k in range(2):
        z=z0+0.03+0.12*k;row=[]
        for j in range(J):
            th=2*math.pi*j/J;row.append(((rx+0.012)*math.sin(th),-(ry+0.012)*math.cos(th),z))
        rows.append(row)
    grid_obj('hband',rows,col_mat('hband',cb.get('band',[52,36,26]),0.6),True,None,0,0)
mk=A.get('mask')
if mk:
    from PIL import Image as PI, ImageDraw as PD
    TW,TH=1024,512
    im=PI.new('RGB',(TW,TH),tuple(mk.get('color',[20,20,22])));d=PD.Draw(im);wc=(225,222,212)
    zt_,zb_=4.53,3.72
    def P(th,z): return ((th+1.9)/3.8*TW,(zt_-z)/(zt_-zb_)*TH)
    cx=TW/2
    x,y=P(0,4.5);d.polygon([(cx-30,y+4),(cx+30,y+4),(cx,y+58)],fill=wc)
    for th in [i*0.13-0.52 for i in range(9)]:
        x0,y0=P(th-0.05,4.38);x1,y1=P(th+0.05,4.2);d.rounded_rectangle([x0,y0,x1,y1],radius=8,fill=wc)
        x0,y0=P(th-0.05,4.16);x1,y1=P(th+0.05,4.0);d.rounded_rectangle([x0,y0,x1,y1],radius=8,fill=wc)
    for sg in (-1,1):
        pts=[P(sg*0.62,4.4),P(sg*0.7,4.15),P(sg*0.55,3.95),P(sg*0.25,3.88),P(0,3.86)]
        d.line(pts,fill=wc,width=14,joint='curve')
        d.line([P(sg*0.66,4.3),P(sg*1.05,4.42)],fill=wc,width=10)
        d.line([P(sg*0.62,4.1),P(sg*1.0,4.05)],fill=wc,width=10)
    d.line([P(0,4.0),P(0,3.85)],fill=(20,20,22),width=6)
    tp='/tmp/claude-0/s/616169558719/scratchpad/av/mask_tex.png';im.save(tp)
    mm=bpy.data.materials.new('mask');mm.use_nodes=True;nt=mm.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=0.9
    tx=nt.nodes.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(tp);nt.links.new(tx.outputs['Color'],b.inputs['Base Color'])
    bm=bmesh.new();uvl=bm.loops.layers.uv.new();J=72;K=30;V=[]
    for k in range(K+1):
        row=[]
        for j in range(J+1):
            th=-1.9+3.8*j/J
            zb=4.0-0.3*max(0,math.cos(th))**3
            z=zt_+(zb-zt_)*k/K
            r=0.64+(max(0,4.02-z))*0.55+0.012*math.sin(9*th+z*6)
            row.append((bm.verts.new((r*math.sin(th),-r*math.cos(th),z)),(j/J,1-(zt_-z)/(zt_-zb_))))
        V.append(row)
    for k in range(K):
        for j in range(J):
            f=bm.faces.new((V[k][j][0],V[k+1][j][0],V[k+1][j+1][0],V[k][j+1][0]))
            for l,(kk,jj) in zip(f.loops,((k,j),(k+1,j),(k+1,j+1),(k,j+1))): l[uvl].uv=V[kk][jj][1]
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    me=bpy.data.meshes.new('mask');bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new('mask',me);sc.collection.objects.link(o);o.data.materials.append(mm)
    for p_ in me.polygons: p_.use_smooth=True
    sm=o.modifiers.new('s','SOLIDIFY');sm.thickness=0.02
    rows=[]
    for k in range(2):
        z=4.5-0.06*k;row=[]
        for j in range(96):
            th=2*math.pi*j/96;r=0.645;row.append((r*math.sin(th),-r*math.cos(th),z))
        rows.append(row)
    grid_obj('knot',rows,mm,True,None,0,0)
    for sg in (-1,1):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(sg*0.08,0.68,4.42));t_=bpy.context.object;t_.scale=(0.09,0.04,0.28);t_.rotation_euler=(0.25,sg*0.35,0);t_.data.materials.append(mm)
sh=A.get('shades')
if sh:
    gm=col_mat('shades',(12,12,14),0.15,0.3);fr=col_mat('frame',sh.get('frame',[20,20,20]),0.3,0.6)
    for sx in (-1,1):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(sx*0.2,-0.625,4.66));g=bpy.context.object;g.scale=(0.3,0.03,0.15);g.data.materials.append(gm)
        bv=g.modifiers.new('b','BEVEL');bv.width=0.04;bv.segments=3
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-0.63,4.7));br_=bpy.context.object;br_.scale=(0.14,0.03,0.03);br_.data.materials.append(fr)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,-0.63,4.745));br_=bpy.context.object;br_.scale=(0.74,0.035,0.035);br_.data.materials.append(fr)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.32,0.34,0.38,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.6
bpy.ops.object.light_add(type='SUN',location=(4,-6,8)); L=bpy.context.object; L.data.energy=3.2; L.rotation_euler=(math.radians(50),0,math.radians(30))
bpy.ops.object.light_add(type='AREA',location=(-5,-4,5)); L2=bpy.context.object; L2.data.energy=250; L2.data.size=5; L2.rotation_euler=(math.radians(60),0,math.radians(-50))
bpy.ops.mesh.primitive_plane_add(size=30,location=(0,0,0)); fl=bpy.context.object; fl.data.materials.append(col_mat('floor',(70,72,76),0.9))
cam=bpy.data.cameras.new('c'); cam.lens=60; co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co); sc.camera=co
for i,(pos,tgt) in enumerate(A['views']):
    co.location=Vector(pos); d=Vector(tgt)-co.location; co.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=A['out']+'_%d.png'%i; bpy.ops.render.render(write_still=True)
