RX=lambda a:MX.Rotation(math.radians(a),4,'X');RY=lambda a:MX.Rotation(math.radians(a),4,'Y');RZ=lambda a:MX.Rotation(math.radians(a),4,'Z');TR=MX.Translation
# ---------- people (R6, same joints as the game)
def skin(c,n='skin'):
    m,t,b=nmat(n);l=lambda x:((x+.055)/1.055)**2.4;g=nd(t,'TexCoord');q=nd(t,'TexNoise',i2=3.2,i3=6.);t.links.new(g.outputs['Object'],q.inputs[0]);r=nd(t,'MixRGB');mr=nd(t,'MapRange',i1=.35,i2=.7);t.links.new(q.outputs[0],mr.inputs[0]);t.links.new(mr.outputs[0],r.inputs[0]);C=[l(x) for x in c];r.inputs[1].default_value=(C[0]*.86,C[1]*.80,C[2]*.76,1);r.inputs[2].default_value=(*C,1);t.links.new(r.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.52;b.inputs['Subsurface Weight'].default_value=.12;b.inputs['Subsurface Radius'].default_value=(.3,.12,.06);n2=nd(t,'TexNoise',i2=60.,i3=4.);t.links.new(g.outputs['Object'],n2.inputs[0]);u=nd(t,'Bump',i0=.12);u.inputs['Distance'].default_value=.02;t.links.new(n2.outputs[0],u.inputs['Height']);t.links.new(u.outputs[0],b.inputs['Normal']);return m
def block(n,s,m,bev=.10):
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1);bmesh.ops.scale(bm,vec=s,verts=bm.verts);bmesh.ops.bevel(bm,geom=bm.edges[:]+bm.verts[:],offset=bev,segments=5,profile=.5,affect='EDGES');d=bpy.data.meshes.new(n);bm.to_mesh(d);bm.free();d.materials.append(m);d.shade_smooth();return link(bpy.data.objects.new(n,d))
def headmesh(m,face):
    n=96 if 'HEADE' in globals() else 48;R=.615;H=.60;e=globals().get('HEADE',.17);prof=[(0,-H)]+[(R-e+e*math.sin(a),-H+e-e*math.cos(a)) for a in np.linspace(0,math.pi/2,16 if 'HEADE' in globals() else 8)]+[(R-e+e*math.cos(a),H-e+e*math.sin(a)) for a in np.linspace(0,math.pi/2,16 if 'HEADE' in globals() else 8)]+[(0,H)]
    co=[];f=[]
    for r,y in prof:
        for k in range(n):a=2*math.pi*k/n;co.append((r*math.sin(a),y,r*math.cos(a)))
    for i in range(len(prof)-1):
        for k in range(n):f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    m=m.copy();t=m.node_tree;b=t.nodes['Principled BSDF'];src=b.inputs['Base Color'].links[0].from_socket;g=nd(t,'TexCoord');mp=nd(t,'Mapping');mp.inputs['Scale'].default_value=(-1/1.25,1/1.25,1);mp.inputs['Location'].default_value=(.5,.5,0);t.links.new(g.outputs['Object'],mp.inputs[0]);i=nd(t,'TexImage',extension='CLIP');i.image=image(face);t.links.new(mp.outputs[0],i.inputs[0]);sp=nd(t,'SeparateXYZ');t.links.new(g.outputs['Object'],sp.inputs[0]);fr=nd(t,'Math',operation='LESS_THAN',i1=-.15);t.links.new(sp.outputs[2],fr.inputs[0]);mu=nd(t,'Math',operation='MULTIPLY');t.links.new(fr.outputs[0],mu.inputs[0]);ab=nd(t,'Math',operation='MULTIPLY',i1=1.7);ab.use_clamp=True;t.links.new(i.outputs[1],ab.inputs[0]);t.links.new(ab.outputs[0],mu.inputs[1]);x=nd(t,'MixRGB');t.links.new(mu.outputs[0],x.inputs[0]);t.links.new(src,x.inputs[1]);t.links.new(i.outputs[0],x.inputs[2]);t.links.new(x.outputs[0],b.inputs['Base Color'])
    for nm_,v0 in(('Subsurface Weight',.12),('Specular IOR Level',.5)):
        q_=nd(t,'MapRange',i1=0.,i2=1.,i3=v0,i4=0.);t.links.new(mu.outputs[0],q_.inputs[0]);t.links.new(q_.outputs[0],b.inputs[nm_])
    return mesh('Head',co,f,m)
J={'Head':((0,1,0),(0,-.5,0)),'Left Arm':((-1,.5,0),(.5,.5,0)),'Right Arm':((1,.5,0),(-.5,.5,0)),'Left Leg':((-1,-1,0),(-.5,1,0)),'Right Leg':((1,-1,0),(.5,1,0))}
SZ={'Torso':(2,2,1),'Left Arm':(1,2,1),'Right Arm':(1,2,1),'Left Leg':(1,2,1),'Right Leg':(1,2,1)}
def person(path,root,pose,face,skincol=None,bev=.10,hat=True):
    """root: torso matrix in Roblox space; pose: part -> (x,y,z) degrees around its joint"""
    r=find(path);L={nm(c):c for c in CH[r]};col=skincol if skincol is not None else P_[L['Head']]['Color3uint8'];m=skin(col);W={'Torso':root}
    for p,(a,b) in J.items():e=pose.get(p,(0,0,0));W[p]=root@TR(a)@(e if isinstance(e,MX) else RZ(e[2])@RY(e[1])@RX(e[0]))@TR(-V(b))
    rest={p:MX(P_[L[p]]['CFrame'].tolist()) for p in list(SZ)+['Head']}
    for p,s in SZ.items():o=block(p,s,m,bev);o.matrix_world=R2B@W[p]
    h=headmesh(m,face);h.matrix_world=R2B@W['Head']
    host={'Hat':'Head','Body':'Torso','L_Arm':'Left Arm','R_Arm':'Right Arm','L_Leg':'Left Leg','R_Leg':'Right Leg'}
    if hat is not True:
        host=dict(host);host.pop('Hat')
        if hat:
            h3=find(hat);C3={nm(c):c for c in CH[h3]};o=part(C3['Hat']);o['norim']=1;o.matrix_world=R2B@W['Head']@MX(P_[C3['Head']]['CFrame'].tolist()).inverted()@MX(P_[C3['Hat']]['CFrame'].tolist())
    for n,ho in host.items():
        if n in L and L[n] is not None:o=part(L[n]);o.matrix_world=R2B@W[ho]@rest[ho].inverted()@MX(P_[L[n]]['CFrame'].tolist())
    if 'PirateWeapon' in L:
        for x in desc(L['PirateWeapon']):
            if K[x]=='MeshPart':
                o=part(x)
                if o:o.matrix_world=R2B@W['Right Arm']@rest['Right Arm'].inverted()@MX(P_[x]['CFrame'].tolist())
    return W
fwd=lambda d:RY(180+d)
