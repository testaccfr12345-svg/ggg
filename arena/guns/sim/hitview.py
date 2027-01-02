"""hitview.py out: one bullet into metal, wood, concrete, dirt, glass: the hit, a blink later, what stays. Real numbers of GunFx"""
import sys,numpy as np,json,fxview as F,view as V,suite
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter as gf,map_coordinates
from concurrent.futures import ThreadPoolExecutor
D=4.0; W=640; OUT=sys.argv[1]; W=int(sys.argv[2]) if len(sys.argv)>2 else W; ONLY=sys.argv[3].split(',') if len(sys.argv)>3 else None
def nz(h,w,s,seed,ax=None): r=np.random.default_rng(seed); a=gf(r.standard_normal((h,w)),s if ax is None else ax); return (a-a.mean())/a.std()
def wall(kind,h,w,px):  # px = pixels per stud
    Y,X=np.mgrid[0:h,0:w]; Y=(Y-h/2)/px; X=(X-w/2)/px
    if kind=='Metal': g=.52+.020*nz(h,w,0,1,(1,60))+.02*nz(h,w,60,2); c=np.dstack([g*.96,g,g*1.05]); b=np.abs(((X+.95)%1.9)-.95); c*=(1-.35*np.exp(-(b/.02)**2))[...,None]; ry=((Y+.3)%.6)-.3; q=np.hypot(b-.12,ry); c*=(1+.25*np.exp(-(q/.035)**2)-.25*np.exp(-((q-.05)/.015)**2))[...,None]
    elif kind=='WoodPlanks': k=np.floor((X+.35)/.7); gr=nz(h,w,0,3,(70,1.6)); gr2=nz(h,w,0,4,(160,9)); tone=.92+.12*np.sin(k*37.7); g=(.50+.045*gr+.05*gr2)*tone; c=np.dstack([g*1.06,g*.74,g*.47]); e=((X+.35)%.7); c*=(1-.75*np.exp(-(np.minimum(e,.7-e)/.012)**2))[...,None]
    elif kind=='Concrete': g=.56+.018*nz(h,w,1.2,5)+.022*nz(h,w,9,6)+.030*nz(h,w,55,7); g-=.10*(nz(h,w,2.6,8)>2.5); c=np.dstack([g,g*.985,g*.95])
    elif kind=='Ground': g=.33+.045*nz(h,w,1.5,9)+.05*nz(h,w,7,10)+.04*nz(h,w,30,11); c=np.dstack([g*1.12,g*.86,g*.60])
    else: g=.33+.10*(X*.35+Y*.5+1)/2+.04*nz(h,w,120,12); c=np.dstack([g*.80,g*1.0,g*1.10]); st=((X*.9+Y*.55)%2.6)/2.6; c+=(.10*np.exp(-((st-.5)/.12)**2))[...,None]
    return np.clip(c,0,1).astype(np.float32)
KIND={'Metal':('METAL',[132,138,146]),'WoodPlanks':('WOOD',[140,98,62]),'Concrete':('CONCRETE',[146,143,136]),'Ground':('DIRT',[96,74,52]),'Glass':('GLASS',[150,180,190])}
KIND={k:v for k,v in KIND.items() if not ONLY or k in ONLY}
def job(mat):
    nm,col=KIND[mat]; d=F.run('AKM',[[0.3,'equip','AKM'],[1.3,'fire_down'],[1.33,'fire_up']],2.4,'hit_'+mat,mat,wall=D,wallColor=col); s=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot'][0]; P=F.spawn(d,3); keep=set(e['id'] for e in d['fx'] if not e.get('clear') and abs(e['cf'][2]+D)<.3); P=[p for p in P if p['id'] in keep]; hp=[e['cf'] for e in d['fx'] if not e.get('clear') and e['id'] in keep][0]
    w=1920; h=int(w*414/896); f=(h/2)/np.tan(np.radians(35)); px=f/D; bg=wall(mat,h,w,px); clean=bg.copy(); hole={'Metal':('HoleMetal',.20,.35),'WoodPlanks':('HoleWood',.29,.30),'Concrete':(None,.31,.45),'Glass':('HoleGlass',.52,1)}.get(mat)
    cx,cy=w/2+hp[0]*px,h/2-(hp[1]-1.5)*px
    if hole:
        n,z,q=hole; im=Image.open(F.MK+n+'.png') if n else Image.open('/home/user/ggg/arena/guns/impact/BulletHole.png') ; im=im.convert('RGBA').resize((int(z*px),)*2,Image.LANCZOS); im=im if mat=='WoodPlanks' else im.rotate(40,resample=Image.BICUBIC); F.blit(bg,np.array(im).astype(np.float32)/255,(cx,cy),1,0,np.array(col)/255*(1-q)+q,None,np.zeros((h,w)),1)
    ims=[]
    for t in(.034,.12,None):
        if t is None: I=bg
        else: fr=min(d['frames'],key=lambda f:abs(f['t']-s-t)); fr=dict(fr,cam=[0,1.5,0,1,0,0,0,1,0,0,0,1]); I=np.array(F.frame(d,P,fr,w,False,1,None,(bg,D+.06))).astype(np.float32)/255
        hw=px*1.15; hh=hw*.72; im=Image.fromarray((np.clip(I,0,1)*255).astype(np.uint8)).crop((int(cx-hw),int(cy-hh*1.08),int(cx+hw),int(cy+hh*.92))).resize((W,int(W*.72)),Image.LANCZOS); ims.append(im)
    return ims
with ThreadPoolExecutor(3) as ex: R=list(ex.map(job,KIND))
h=R[0][0].height; g=6; o=Image.new('RGB',(W*3+2*g,(h+g)*len(KIND)-g),(12,13,16)); dr=ImageDraw.Draw(o,'RGBA')
for j,(m,ims) in enumerate(zip(KIND,R)):
    for i,im in enumerate(ims):
        o.paste(im,(i*(W+g),j*(h+g))); t=('%s: hit'%KIND[m][0],'0.1 s later','what stays')[i]; dr.rounded_rectangle([i*(W+g)+10,j*(h+g)+10,i*(W+g)+26+dr.textlength(t,font=V.font(max(12,W//23))),j*(h+g)+50],8,fill=(18,20,26,215)); dr.text((i*(W+g)+18,j*(h+g)+13),t,fill=(255,205,60) if i==0 else (225,225,225),font=V.font(max(12,W//23)))
o.save(OUT); print(o.size)
