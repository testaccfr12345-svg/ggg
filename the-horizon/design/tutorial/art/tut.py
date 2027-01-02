# tutorial pictures from the logo scene: tut.py wall = cave wall with the painted steps, tut.py man = Uncle Stone, head only, clear background. <wall|man> <px> <samples> <out.png> [threads]
import sys; MODE=sys.argv.pop(1); BUST=MODE=='bust'; MODE='man' if BUST else MODE; DZ=.62 if BUST else 0.; PXX,SPP,OUT=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; TH=int(sys.argv[4]) if len(sys.argv)>4 else 4
sys.path.insert(0,'/home/user/ggg/the-horizon/design/discord/logo'); from rock import *
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
FW=4.5 if BUST else 2.72 if MODE=='man' else 6.34; BASE=.80; N=2048; ROLL=.14; rs=np.random.default_rng(4)
ux=lambda x:(x/FW+.5)*N; uy=lambda y:(BASE-y/FW)*N; Q=2
def draw(items):
    a=Image.new('L',(N*Q,N*Q),0); d=ImageDraw.Draw(a)
    for (n,x,c),k,yk,x0,y0 in items:
        for i,p in enumerate(c): d.polygon([(ux(x0+(x+u)*k)*Q,uy(y0+v*yk)*Q) for u,v in p],fill=0 if i else 255)
    return np.asarray(a.resize((N,N),Image.LANCZOS),float)/255
KX,KY=2.35,3.80
LEG=[[(0,.02),(.235,0),(.225,.40),(.60,.412),(.60,.590),(.23,.578),(.245,1.008),(-.01,.99)]]
WIDE=[[(0,.02),(.225,0),(.215,.405),(.655,.415),(.66,-.008),(.885,.012),(.87,.985),(.65,1.),(.66,.590),(.22,.578),(.235,1.008),(-.01,.99)]]
IT={'leg':[(('H',0,LEG),KX,KY,-.92*KX/2,0)],'mid':[(('H',0,WIDE),KX*1.02,KY,-.4425*KX*1.02,0)]}.get(MODE,[]); W_=MODE=='wall'; M=np.asarray(Image.open('/tmp/claude-0/s/616169558719/scratchpad/tut/mask.png').convert('L').resize((N,N)),float)/255 if W_ else draw(IT)
def rough(m,a,sg,th): 
    n1,n2=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),sg)) for _ in 'ab']; f,g=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),2.2)) for _ in 'ab']; yy,xx=np.mgrid[0:N,0:N].astype(float); m=mc(m,[yy+n1*a+f*1.5,xx+n2*a+g*1.5],order=1); return np.clip((gf(m,1.2)-th)/.22,0,1)
P=rough(M,1.8,15,.40) if W_ else rough(M,6.5,34,.40); PW=rough(np.asarray(Image.open('/tmp/claude-0/s/616169558719/scratchpad/tut/mask_words.png').convert('L'),float)/255,.45,11,.34) if W_ else P*0; hg=np.asarray(Image.open(PH+'rock_face_03_disp.jpg').convert('L').resize((N,N)),float)/255; hg=np.roll(hg,int(ROLL*N),1); hl=hg-gf(hg,14); hl/=hl.std(); wear=np.clip(1.02-(.22 if W_ else .55)*np.clip(-hl-.55,0,1.2)-.40*np.clip((lambda q:q/q.std())(gf(rs.standard_normal((N,N)),3))*.5+(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),40))*.45-.62,0,1),0,1); P=np.maximum(P*wear,PW*np.clip(wear+.75,0,1)*.97)
T=np.stack([P,np.zeros((N,N)),np.zeros((N,N))],-1); TP='/tmp/claude-0/s/616169558719/scratchpad/logo/paint_%s.png'%MODE; Image.fromarray((T*255).astype('u1')).save(TP)
# ---- the wall
nu=620; HF=gf(hg,2.0); v=[];q=[]; EX=1.35 if MODE=='man' else 1.10
xs=(np.arange(nu)/(nu-1)-.5)*EX; X,Yv=np.meshgrid(xs,xs); hh=mc(HF,[((Yv+.5)*N)%N,((X+.5)*N)%N],order=1,mode='grid-wrap'); co=np.stack([X*FW,.30-(hh-.5)*(.50 if MODE=='wall' else .95),-Yv*FW],-1).reshape(-1,3)
a=np.arange(nu*nu).reshape(nu,nu); f=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,1:]],-1).reshape(-1,4); me=bpy.data.meshes.new('wall'); me.from_pydata(co.tolist(),[],f.tolist()); l=me.uv_layers.new(name='u'); uvs=np.stack([X+.5,.5-Yv],-1).reshape(-1,2); l.data.foreach_set('uv',uvs[f.ravel()].astype('f4').ravel()); me.shade_smooth(); o=bpy.data.objects.new('wall',me); s.collection.objects.link(o)
m,t,b=new('wall',.88,.22); c=mixc(t,img(t,'rock_face_03_diff.jpg',box=0,coord='UV',off=(-ROLL,0,0)),(.34,.33,.33,1),1.,'MULTIPLY'); i=bpy.data.images.load(TP); i.colorspace_settings.name='Non-Color'; n=t.nodes.new('ShaderNodeTexImage'); n.image=i; n.extension='CLIP'; tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['UV'],n.inputs[0]); sp=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(n.outputs[0],sp.inputs[0])
c=mixc(t,c,(.92,.84,.70,1),sp.outputs[0]); t.links.new(c,b.inputs['Base Color']); bump(t,b,img(t,'rock_face_03_disp.jpg',True,box=0,coord='UV',off=(-ROLL,0,0)),1.,.10); me.materials.append(m)
zz=lambda fr:(.5-fr)*FW
LX=(-3.1,-4.6,-1.7); KE=800
if MODE=='mid': spear(FW*1.03,0,-.22,zz(1.06),2.5,58.,0.)
if MODE=='leg': spear(FW*.98,(.60+.10-.46)*KX,-.22,zz(1.03),2.6,58.,0.)
if MODE=='tip': spear(FW*2.2,-3.85,-.75,-10.6,1.9,58.,22.); LX=(-3.4,-5.2,1.2)
if MODE=='man':
    import shutil,cast as cast_; fi=np.asarray(Image.open(TR_+'/../avatar/tex/male_face.png').convert('RGBA'),float); dk=np.clip((150-fi[...,:3].mean(-1))/70,0,1)[...,None]; fi[...,:3]*=1-.85*dk; Image.fromarray(fi.astype('u1')).save(TR_+'/tmp/face_plain.png'); cast_.hairmat=lambda n,rgb,*a: hair(n,rgb,.62); G=mats()
    C=figure(G,'man','male',(0,0,0),14,1.07,(.80,.557,.412),'plain',(.23,.140,.085),[('male_hat',(1,1,1),(0,0,0))],pose={'Left Arm':(4,0,-5),'Right Arm':(4,0,5),'Head':(-3,3,0)},headsc=1.0); hz=C['_head'].z
    for k_ in('body','arm','head','stick','fur'):
        for o_ in C[k_]:
            if not o_.users_collection: s.collection.objects.link(o_)
            o_.matrix_world=Matrix.Translation((0,-.2,-hz+.03+DZ))@o_.matrix_world
            for m_ in o_.data.materials:
                if m_ and m_.use_nodes and 'Principled BSDF' in m_.node_tree.nodes: m_.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value=.35 if k_=='head' and 'hair' in m_.name else .08
    bpy.data.objects['wall'].hide_render=True; s.render.film_transparent=True; [setattr(o_,'hide_render',True) for k_ in(() if BUST else ('body','arm','fur')) for o_ in C[k_]]; LX=(-3.4,-5.0,.7+DZ); KE=560; light('AREA',(2.3,1.0,2.2),(0,0,.3),130,(1,.50,.22),.8)
if MODE=='man':
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); ok,hit,*_=s.ray_cast(dg,Vector((.235,-9,-.17+DZ)),Vector((0,1,0))); print('mouth',ok,hit,flush=True)      # beard hair behind the gap at the mouth, no skin shows
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1,location=(.235,hit.y+.10,-.18+DZ)); q_=bpy.context.object; q_.scale=(.12,.05,.09); q_.data.materials.append(cast_.hairmat('gap',(.075,.045,.028)))
    l_=light('SPOT',(-3.2,-5.0,2.3),(.02,-.4,.02+DZ),1350,(1,.64,.38),.22); l_.data.spot_size=math.radians(34); l_.data.spot_blend=1.; KE=230; light('AREA',(-2.6,1.1,1.6),(0,0,.1),150,(1,.55,.26),.7)
light('AREA',LX,(.1,0,.1),KE,(1,.62,.36),.34); light('AREA',(3.8,-7,1.5),(0,0,0),40,(1,.70,.50),3.); world((.10,.07,.06),.10)
camera((0,-26,0),(0,0,0),36*26/FW)
import inspect; src=inspect.getsource(render); src=src.replace('s.render.resolution_x=s.render.resolution_y=px',"s.render.resolution_x=px; s.render.resolution_y=round(px*414/896) if W_ else px; s.render.image_settings.color_mode='RGB' if W_ else 'RGBA'"); exec(src); render(PXX,SPP,OUT,TH)
