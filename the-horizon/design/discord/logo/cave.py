# logo B: the name painted on a cave wall, the I is the real spear standing in front, one fire. cave.py <px> <samples> <out.png> [threads]
import sys; PXX,SPP,OUT=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; TH=int(sys.argv[4]) if len(sys.argv)>4 else 4
sys.path.insert(0,'/home/user/ggg/the-horizon/design/discord/logo'); from rock import *
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter as gf, map_coordinates as mc
L,sx,W=GL.word(); H=GL.YS; FW=W/.86; X0=-W/2; BASE=.735; N=2048; ROLL=.14; rs=np.random.default_rng(4)
ux=lambda x:(x/FW+.5)*N; uy=lambda y:(BASE-y/FW)*N; Q=2
def draw(items):
    a=Image.new('L',(N*Q,N*Q),0); d=ImageDraw.Draw(a)
    for (n,x,c),k,yk,x0,y0 in items:
        for i,p in enumerate(c): d.polygon([(ux(x0+(x+u)*k)*Q,uy(y0+v*yk)*Q) for u,v in p],fill=0 if i else 255)
    return np.asarray(a.resize((N,N),Image.LANCZOS),float)/255
M=draw([(l,1,H,X0,0) for l in L]); TL,tw=GL.the(); kt=.30; M2=draw([(l,kt,.46,X0+.02,H+.20) for l in TL])
def rough(m,a,sg,th): 
    n1,n2=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),sg)) for _ in 'ab']; f,g=[(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),2.2)) for _ in 'ab']; yy,xx=np.mgrid[0:N,0:N].astype(float); m=mc(m,[yy+n1*a+f*1.5,xx+n2*a+g*1.5],order=1); return np.clip((gf(m,1.2)-th)/.22,0,1)
P=np.maximum(rough(M,5.5,26,.40),rough(M2,2.5,20,.36)); hg=np.asarray(Image.open(PH+'rock_face_03_disp.jpg').convert('L').resize((N,N)),float)/255; hg=np.roll(hg,int(ROLL*N),1); hl=hg-gf(hg,14); hl/=hl.std(); wear=np.clip(1.02-.55*np.clip(-hl-.55,0,1.2)-.40*np.clip((lambda q:q/q.std())(gf(rs.standard_normal((N,N)),3))*.5+(lambda q:q/q.std())(gf(rs.standard_normal((N,N)),40))*.45-.62,0,1),0,1); P=P*wear
T=np.stack([P,np.zeros((N,N)),np.zeros((N,N))],-1); TP='/tmp/claude-0/s/616169558719/scratchpad/logo/paint.png'; Image.fromarray((T*255).astype('u1')).save(TP)
# ---- the wall
nu=620; HF=gf(hg,2.0); v=[];q=[]; EX=1.10
xs=(np.arange(nu)/(nu-1)-.5)*EX; X,Yv=np.meshgrid(xs,xs); hh=mc(HF,[np.clip((Yv+.5)*N,0,N-1),np.clip((X+.5)*N,0,N-1)],order=1,mode='nearest'); co=np.stack([X*FW,.30-(hh-.5)*.95,-Yv*FW],-1).reshape(-1,3)
a=np.arange(nu*nu).reshape(nu,nu); f=np.stack([a[:-1,:-1],a[1:,:-1],a[1:,1:],a[:-1,1:]],-1).reshape(-1,4); me=bpy.data.meshes.new('wall'); me.from_pydata(co.tolist(),[],f.tolist()); l=me.uv_layers.new(name='u'); uvs=np.stack([X+.5,.5-Yv],-1).reshape(-1,2); l.data.foreach_set('uv',uvs[f.ravel()].astype('f4').ravel()); me.shade_smooth(); o=bpy.data.objects.new('wall',me); s.collection.objects.link(o)
m,t,b=new('wall',.88,.22); c=mixc(t,img(t,'rock_face_03_diff.jpg',box=0,coord='UV',off=(-ROLL,0,0)),(.34,.33,.33,1),1.,'MULTIPLY'); i=bpy.data.images.load(TP); i.colorspace_settings.name='Non-Color'; n=t.nodes.new('ShaderNodeTexImage'); n.image=i; n.extension='CLIP'; tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['UV'],n.inputs[0]); sp=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(n.outputs[0],sp.inputs[0])
c=mixc(t,c,(.92,.84,.70,1),sp.outputs[0]); t.links.new(c,b.inputs['Base Color']); bump(t,b,img(t,'rock_face_03_disp.jpg',True,box=0,coord='UV',off=(-ROLL,0,0)),1.,.10); me.materials.append(m)
zz=lambda fr:(.5-fr)*FW
spear(FW*1.02,X0+sx,-.20,zz(1.065),1.80,58.,0.)
light('AREA',(-3.1,-4.6,-1.7),(.1,0,.1),800,(1,.62,.36),.34); light('AREA',(3.8,-7,1.5),(0,0,0),40,(1,.70,.50),3.); world((.10,.07,.06),.10)
camera((0,-26,0),(0,0,0),36*26/FW)
render(PXX,SPP,OUT,TH)
