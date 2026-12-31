import json,sys
exec(open('/tmp/claude-0/s/349205597810/scratchpad/tn/base.py').read());exec(open(D+'rbx.py').read());exec(open(D+'people.py').read())
O_='/tmp/claude-0/s/349205597810/scratchpad/fin/'
v=dict(w=960,h=540,spp=16,out='t1.png',dist=2.75,camz=-.18,camx=0,lens=30,px=.40,py=.43,roll=0,zd=24,zl=-22,zhx=20,zhy=-22,zhr=14,ra=(-1.0,-1.9,3.6),la=(1.3,-.2,2.6),armsX=None,fire=(4.6,11,1.,6.),fp=5000,key=60,kc=(1,.80,.60),kp=(1.4,-2.6,.2),fill=45,rim=900,sky=(.006,.014,.045),hor=(.020,.050,.13),fst=4.,exp=.1,tip=(.62,.56,2.55),butt=(1.05,1.25,.9),sr=95,shirt=.35,trees=1,seed=4,nem=50,cap=None)
v.update(json.loads(sys.argv[1]) if len(sys.argv)>1 else {})
Z='ServerStorage/ZombieSpawn/Zombies/Zombie %d'
def fid(p):r=find(p);h=[c for c in CH[r] if nm(c)=='Head'][0];return idn(P_[[c for c in CH[h] if K[c]=='Decal'][0]].get('TextureContent'))
def aim(root,side,target,reach=1.25):
    t=(R2B@root).inverted()@V(target);sx=1 if side=='Right Arm' else -1;j=V((sx,.5,0));q=(t-j)
    for _ in range(8):
        R=V((0,-1,0)).rotation_difference(q.normalized()).to_matrix();h=R@V((sx*.5,-reach,0));q=q+(t-j-h)*.6
    return R.to_4x4()
zr=fwd(v['zd'])@TR((0,2,0))@RZ(v.get('zroll',0))@RX(v['zl'])@TR((0,1,0))
W=person(Z%2,zr,{'Head':(v['zhx'],v['zhy'],v['zhr'])},fid(Z%2),hat=False,bev=.12)
hc=(R2B@W['Head'])@V((0,0,0))
# rebuild with aimed arms (targets given relative to head centre)
for o in list(bpy.data.objects):bpy.data.objects.remove(o)
W=person(Z%2,zr,{'Head':(v['zhx'],v['zhy'],v['zhr']),'Right Arm':aim(zr,'Right Arm',hc+V(v['ra'])),'Left Arm':aim(zr,'Left Arm',hc+V(v['la']))},fid(Z%2),hat=False,bev=.12)
print('HEAD',[round(x,2) for x in hc],'FACEDIR',[round(x,2) for x in ((R2B@W['Head']).to_3x3()@V((0,0,-1)))])
MAIN=[o for o in bpy.data.objects if o.type=='MESH']
# darken shirt cloth
if v['shirt']<1:
    for o in MAIN:
        for m in o.data.materials:
            if not m or not m.node_tree or m.name.startswith('skin'):continue
            t=m.node_tree;b=t.nodes.get('Principled BSDF')
            if b and b.inputs['Base Color'].links:
                s=b.inputs['Base Color'].links[0].from_socket
                if s.node.type=='MIX_RGB' and s.node.label=='dk':continue
                q=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);q.label='dk';t.links.new(s,q.inputs[1]);q.inputs[2].default_value=(v['shirt'],v['shirt']*.92,v['shirt']*.82,1);t.links.new(q.outputs[0],b.inputs['Base Color'])
# camera: level-ish at mouth height, placed so head centre lands on (px,py)
c=hc+V((v['camx'],-v['dist'],v['camz']));f=v['lens'];tgt=hc
import mathutils
def look(az,el):
    return (MX.Rotation(az,4,'Z')@MX.Rotation(math.radians(90)+el,4,'X')@MX.Rotation(math.radians(v['roll']),4,'Z'))
def proj(p,R):
    q=(TR(c)@R).inverted()@V(p);return .5+q.x/-q.z*f/36,.5-q.y/-q.z*f/20.25,-q.z
az=el=0.
for _ in range(40):
    x,y,_z=proj(hc,look(az,el));az+=(v['px']-x)*36/f*-1*-.8*-1*-1 if False else -(x-v['px'])*36/f*.8;el+=-(y-v['py'])*20.25/f*.8
R=look(az,el);print('PROJ',proj(hc,R),'az',math.degrees(az),'el',math.degrees(el))
def unproj(x,y,d):return (TR(c)@R)@V(((x-.5)*36/f*d,(.5-y)*20.25/f*d,-d))
# spear from the viewer's side: tip and butt given as (screen x, screen y, depth)
if v['tip']:
    b4=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=D+'../ns/spear.fbx');sp=[o for o in bpy.data.objects if o not in b4 and o.type=='MESH'];k=7.65/1.54*v.get('ss',1.)
    B=unproj(*v['tip']);G=unproj(*v['butt']);u=(B-G).normalized();print('TIP',B,'angle to view',math.degrees(u.angle(B-c)))
    Ms=TR(B-u*7.65*v.get('ss',1.))@u.to_track_quat('Z','Y').to_matrix().to_4x4()@RZ(v['sr'])@MX.Scale(k,4)@TR((0,0,.7143))
    for o in sp:o.matrix_world=Ms@o.matrix_world
HAND=[]
if v.get('hand'):
    hx,hs,ex,ey,ed,hr_=v['hand'];gp=B+(G-B)*hx;el=unproj(ex,ey,ed);dn=(gp-el).normalized();r_=find('StarterPlayer/StarterCharacter');hd_=[q for q in CH[r_] if nm(q)=='Head'][0];hm=skin(P_[hd_]['Color3uint8'],'hskin');ar=block('Hand',(1,5,1),hm,.12)
    zz=u-dn*u.dot(dn);zz.normalize();yy=-dn;xx=yy.cross(zz);Rm=MX((xx,yy,zz)).transposed() if False else __import__('mathutils').Matrix((xx,yy,zz)).transposed().to_4x4()
    AW=TR(gp+dn*.22*hs)@Rm@RY(hr_)@MX.Scale(hs,4)@TR((0,1,0));ar.matrix_world=AW@TR((0,1.5,0));HAND=[ar];L_={nm(q):q for q in CH[r_]}
    if 'R_Arm' in L_:
        o=part(L_['R_Arm']);o.matrix_world=AW@MX(P_[L_['Right Arm']]['CFrame'].tolist()).inverted()@MX(P_[L_['R_Arm']]['CFrame'].tolist());HAND.append(o)
    print('GRIP',[round(q,3) for q in proj(gp,R)])
def flame(FT,i,off,st,H):
    Wd=H*136/(180*1.35)*1.2;n=(c-FT);n.z=0;n.normalize();x=V((0,0,1)).cross(n);cc=FT+n*off+V((0,0,-.3));co=[cc-x*Wd/2,cc+x*Wd/2,cc+x*Wd/2+V((0,0,H)),cc-x*Wd/2+V((0,0,H))]
    m=bpy.data.materials.new('fl');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');a=nd(t,'AddShader');q=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);im=nd(t,'TexImage',extension='CLIP');im.image=bpy.data.images.load(f'{D}fire/lay{i}.png');L=t.links.new;L(im.outputs[0],e.inputs[0]);se=nd(t,'SeparateColor');L(im.outputs[0],se.inputs[0]);iv=nd(t,'MapRange',i1=0.,i2=.22,i3=1.,i4=.10);L(se.outputs[0],iv.inputs[0]);L(iv.outputs[0],q.inputs[0]);L(q.outputs[0],a.inputs[0]);L(e.outputs[0],a.inputs[1]);L(a.outputs[0],o.inputs[0]);p=mesh('fl',co,[(0,1,2,3)],m,np.array([(0,0),(1,0),(1,1),(0,1)]),False);p.visible_shadow=False;p.visible_diffuse=False
fx,fy,fs_,fh=v['fire'];P=unproj(fx,.5,fy);FF=V((P.x,P.y,.3))
b5=set(bpy.data.objects)
if v.get('camp',1):model('ReplicatedStorage/Deployables/Templates/Campfire',TR((P.x,P.y,-.05))@RZ(25)@MX.Scale(fs_,4),origin=(0,0,0))
CAMP=[o for o in bpy.data.objects if o not in b5 and o.type=='MESH']
for o in CAMP:
    for m in o.data.materials:
        if m and m.node_tree and m.node_tree.nodes.get('Principled BSDF'):
            t=m.node_tree;b=t.nodes['Principled BSDF'];q=b.inputs['Base Color']
            if q.links:
                f_=q.links[0].from_socket;g_=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(f_,g_.inputs[1]);g_.inputs[2].default_value=(v.get('log',.25),)*3+(1,);t.links.new(g_.outputs[0],q)
            else:q.default_value=tuple(z*v.get('log',.25) for z in q.default_value[:3])+(1,)
flame(FF,1,-.2,v.get('fe',5.),fh);flame(FF,0,.3,v.get('fe',5.)*.8,fh)
for z,e in((1.,.4),(2.6,.4),(4.2,.2)):light('POINT',FF+V((0,-.1,z)),(0,0,0),v['fp']*e,(1,.40,.10),.5)
rr=random.Random(v['seed'])
def ember(st):
    m=bpy.data.materials.new('em');m.use_nodes=True;t=m.node_tree;t.nodes.clear();o=nd(t,'OutputMaterial');lw=nd(t,'LayerWeight',i0=.35);iv=nd(t,'MapRange',i1=0.,i2=.75,i3=1.,i4=0.);mx=nd(t,'MixShader');tr=nd(t,'BsdfTransparent');e=nd(t,'Emission',i1=st);e.inputs[0].default_value=(1,.27,.012,1);L=t.links.new;L(lw.outputs[1],iv.inputs[0]);L(iv.outputs[0],mx.inputs[0]);L(tr.outputs[0],mx.inputs[1]);L(e.outputs[0],mx.inputs[2]);L(mx.outputs[0],o.inputs[0]);return m
em=[ember(q) for q in v.get('es',(1.1,1.8,3.))]
for i in range(v['nem']):
    sx=min(.995,max(.63,rr.gauss(v['fire'][0]-.02,.085)));sy=rr.uniform(.01,.60);d_=rr.uniform(5.,10.);p=unproj(sx,sy,d_)
    if p.z<.2:continue
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=rr.choice((.004,.005,.006,.007,.011))*d_/7,location=p);o=bpy.context.object;bpy.ops.object.shade_smooth();o.scale=(1,1,rr.uniform(3.,10.));o.rotation_euler=(rr.uniform(-.5,.5),rr.gauss(-.25,.45),0);o.data.materials.append(rr.choice(em));o.visible_shadow=False
m,t,b=nmat('mud');b.inputs['Base Color'].default_value=(.05,.035,.02,1);mesh('g',[(-60,-12,0),(60,-12,0),(60,90,0),(-60,90,0)],[(0,1,2,3)],m,None,False)
if v['trees']:
    T_='ServerStorage/Nature/JungleTemplates/'
    for n,sx,d_,z,rz,s in v.get('pl',[('JungleTree1',.05,13,-.5,10,.8),('JunglePalm1',.66,17,-.8,30,.55),('JungleTree2',.97,15,-.5,200,.8),('JunglePalm3',.22,20,-.8,120,.6)]):
        r=find(T_+n);bk=[P_[k_]['CFrame'][:3,3] for k_ in CH[r] if K[k_]=='MeshPart' and 'Bark' in nm(k_)][0];q=unproj(sx,.5,d_);model(r,TR((q.x,q.y,z))@RZ(rz)@MX.Scale(s,4),origin=(bk[0],0,bk[2]))
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;t=w.node_tree;bg=t.nodes['Background'];g=nd(t,'TexCoord');sp_=nd(t,'SeparateXYZ');t.links.new(g.outputs['Generated'],sp_.inputs[0]);r=nd(t,'ValToRGB');e=r.color_ramp.elements;e[0].position=0;e[0].color=(*v['hor'],1);e[1].position=.6;e[1].color=(*v['sky'],1);t.links.new(sp_.outputs[2],r.inputs[0]);t.links.new(r.outputs[0],bg.inputs[0])
KEYL=light('AREA',hc+V(v['kp']),hc+V((0,-.4,0)),v['key'],tuple(v['kc']),v.get('ks',.8))
l3=light('AREA',hc+V(v.get('rp',(2.6,1.7,.6))),hc,v['rim'],tuple(v.get('rc',(1,.36,.08))),1.2)
light('AREA',hc+V((-3.2,-1.6,1.6)),hc,v['fill'],(.25,.50,1),1.6)
if v['tip'] and v.get('tl',0):
    l5=light('AREA',B+V((-.5,-1.1,.7)),B,v['tl'],(1,.82,.62),.4);r5=bpy.data.collections.new('sp');[r5.objects.link(o) for o in sp+HAND];l5.light_linking.receiver_collection=r5
if HAND:
    lh=light('AREA',gp+V(v.get('hlp',(-.7,-1.2,.7))),gp,v.get('hl',14),(1,.86,.70),.5);rh=bpy.data.collections.new('hn');[rh.objects.link(o) for o in HAND];lh.light_linking.receiver_collection=rh
rc=bpy.data.collections.new('zr')
for o in MAIN:
    if o.name.startswith('Head') or not v.get('rimhead',1):rc.objects.link(o)
l3.light_linking.receiver_collection=rc;KEYL.light_linking.receiver_collection=rc
Hm=[o for o in bpy.data.objects if o.name.startswith('Head')][0]
for n in Hm.data.materials[0].node_tree.nodes:
    if n.type=='TEX_IMAGE':n.image=bpy.data.images.load('/tmp/claude-0/s/349205597810/scratchpad/fin/face_final.png')
    if n.type=='MATH' and n.operation=='MULTIPLY' and abs(n.inputs[1].default_value-1.7)<1e-3:n.inputs[1].default_value=1.
if v.get('blue'):
    l=light('AREA',hc+V(v.get('bp',(-1.9,.5,.8))),hc,v['blue'],(.03,.20,1),v.get('bs',.8))
    if v.get('blink',0):l.light_linking.receiver_collection=rc
if v.get('teeth'):
    t=Hm.data.materials[0].node_tree;b=t.nodes['Principled BSDF'];im=[n for n in t.nodes if n.type=='TEX_IMAGE'][0];mu=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(im.outputs[0],mu.inputs[1]);t.links.new(im.outputs[1],mu.inputs[2]);t.links.new(mu.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=v['teeth']
for m in bpy.data.materials:
    if m.name.startswith('skin') and m.node_tree:
        for n in m.node_tree.nodes:
            if n.type=='BUMP':n.inputs[0].default_value=v.get('bump',.05)
if v.get('srim') and v['tip']:
    l=light('AREA',B+V((.5,1.0,.5)),B,v['srim'],(1,.2,.02),.4);l.light_linking.receiver_collection=r5
from bpy_extras.object_utils import world_to_camera_view as W2
if v.get('body'):
    l=light('AREA',hc+V(v['kp']),hc+V((0,-.4,-.6)),v['body'],tuple(v['kc']),v.get('ks',.8));cb=bpy.data.collections.new('bd');[cb.objects.link(o) for o in MAIN if not o.name.startswith('Head') and not any(m_ and m_.name.startswith('skin') for m_ in o.data.materials)];l.light_linking.receiver_collection=cb
if v.get('mot'):
    for m in bpy.data.materials:
        if m.name.startswith('skin') and m.node_tree:
            t=m.node_tree;b=t.nodes['Principled BSDF'];g=nd(t,'TexCoord');n1=nd(t,'TexNoise',i2=3.2,i3=9.,i4=.68);t.links.new(g.outputs['Object'],n1.inputs[0]);r_=nd(t,'ValToRGB');e_=r_.color_ramp.elements;e_[0].position=.36;e_[0].color=(1-v['mot'],1-v['mot']*.8,1-v['mot'],1);e_[1].position=.62;e_[1].color=(1.,1.,1.,1);t.links.new(n1.outputs[0],r_.inputs[0])
            if b.inputs['Base Color'].links:
                s_=b.inputs['Base Color'].links[0].from_socket;q=nd(t,'MixRGB',blend_type='MULTIPLY',i0=1.);t.links.new(s_,q.inputs[1]);t.links.new(r_.outputs[0],q.inputs[2]);t.links.new(q.outputs[0],b.inputs['Base Color'])
            n2=nd(t,'TexNoise',i2=70.,i3=6.,i4=.6);t.links.new(g.outputs['Object'],n2.inputs[0]);bu=[n for n in t.nodes if n.type=='BUMP'];b2=nd(t,'Bump',i0=.10);b2.inputs['Distance'].default_value=.01;t.links.new(n2.outputs[0],b2.inputs['Height'])
            if bu:t.links.new(bu[0].outputs[0],b2.inputs['Normal'])
            t.links.new(b2.outputs[0],b.inputs['Normal'])

Pj=lambda p:(lambda q:(round(q[0],3),round(q[1],3)))(proj(p,R))
q=[proj(Hm.matrix_world@w_.co,R) for w_ in Hm.data.vertices];print('HEADBOX',[round(z_,3) for z_ in(min(a[0] for a in q),max(a[0] for a in q),min(a[1] for a in q),max(a[1] for a in q))])
fp_=lambda px,py:Hm.matrix_world@(lambda X,Y:V((X,Y,-math.sqrt(max(0,.615**2-X*X)))))(-(px/720-.5)*1.25,(.5-py/720)*1.25)
for n_,b_ in(('HEADMOUTH',(231,411,489,564)),('HEADBROWS',(212,170,503,312))):
    q=[proj(fp_(a,b),R) for a in(b_[0],b_[2]) for b in(b_[1],b_[3])];print(n_,[round(z_,3) for z_ in(min(a[0] for a in q),max(a[0] for a in q),min(a[1] for a in q),max(a[1] for a in q))])
print('HEADCAM',[round(x,3) for x in c],[round(math.degrees(x),2) for x in R.to_euler()])

cd=bpy.data.cameras.new('c');cd.lens=f;cd.clip_end=4000;co_=link(bpy.data.objects.new('c',cd));co_.matrix_world=TR(c)@R;S.camera=co_;cd.dof.use_dof=True;cd.dof.focus_distance=v.get('focus',v['dist']-.58);cd.dof.aperture_fstop=v['fst']
render(O_+v['out'],v['w'],v['h'],v['spp'],v['exp'])
