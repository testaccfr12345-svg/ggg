import pickle,numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
z=np.load('ground.npz'); img=Image.fromarray(z['img']).convert('RGB'); din=z['din'].astype(np.float32); rock=z['rock']; pool=z['pool']; bi=pickle.load(open('bi.pkl','rb')); o=pickle.load(open('masks.pkl','rb'))
rng=np.random.default_rng(3); K=2.0; X0,Y0=60,85; S=3
# spacing, radius, dark, main, light, clumps (0 even .. 1 groups)
T={'grass':(9.6,4.0,(38,64,34),(66,100,46),(106,140,66),.5),'jungle':(6.9,4.4,(22,50,26),(40,80,36),(74,118,50),.12),'savannah':(21,4.6,(78,80,34),(112,112,46),(150,146,66),.35),'swamp':(10.4,3.9,(48,58,34),(76,86,46),(112,120,66),.4),
   'desert':(56,3.3,(66,84,44),(92,116,58),(132,150,80),.3),'snow':(11,3.8,(44,70,70),(82,110,106),(216,228,232),.55)}
H,W=din.shape; big=0
nz=nd.zoom(rng.random((H//44+3,W//44+3)).astype(np.float32),44,order=1)[:H,:W]
for q in o:
    b=q['b']; 
    if b not in T: continue
    sp,r,dk,mn,lt,cl=T[b]; R=int(q['r']*K*1.5+20); cx,cy=int((q['cx']-X0)*K),int((q['cy']-Y0)*K)
    x0,y0,x1,y1=max(0,cx-R),max(0,cy-R),min(W,cx+R),min(H,cy+R)
    pts=[]
    for y in np.arange(y0+4,y1-4,sp*.86):
        for x in np.arange(x0+4,x1-4,sp)+rng.random()*sp:
            px,py=x+rng.normal(0,sp*.26),y+rng.normal(0,sp*.26); ix,iy=int(px),int(py)
            if not(0<=ix<W and 0<=iy<H) or bi[iy,ix]!=b or din[iy,ix]<11+r or rock[iy,ix]>.35 or pool[iy,ix]>.3: continue
            if nz[iy,ix]<cl*rng.uniform(.75,1.1): continue
            pts.append((py,px,r*rng.uniform(.72,1.22)))
    pts.sort(); big+=len(pts)
    w,h=(x1-x0)*S,(y1-y0)*S; sh=Image.new('L',(w,h)); L=Image.new('RGBA',(w,h)); d,e=ImageDraw.Draw(sh),ImageDraw.Draw(L)
    for y,x,t in pts:
        X,Y,t=(x-x0)*S,(y-y0)*S,t*S; d.ellipse((X-t*.8,Y-t*.55,X+t*1.75,Y+t*1.6),fill=120)
        j=rng.uniform(.9,1.1); c=lambda v:tuple(int(min(255,k*j)) for k in v)+(255,)
        bl=[(X+rng.normal(0,t*.42),Y+rng.normal(0,t*.42),t*rng.uniform(.42,.7)) for _ in range(6)]
        for u,v,k in bl: e.ellipse((u-k*1.18+t*.1,v-k*1.18+t*.12,u+k*1.18+t*.1,v+k*1.18+t*.12),fill=c(dk))
        for u,v,k in bl: e.ellipse((u-k,v-k,u+k*.86,v+k*.86),fill=c(mn))
        lm=[(p+q)//2 for p,q in zip(lt,mn)]
        for u,v,k in bl[:4]: e.ellipse((u-k*.75,v-k*.8,u+k*.1,v+k*.02),fill=c(lm))
    sz=(x1-x0,y1-y0); sh=sh.resize(sz,Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.1)); L=L.resize(sz,Image.LANCZOS)
    t=img.crop((x0,y0,x1,y1)); t.paste(Image.new('RGB',sz,(14,26,26)),(0,0),sh); t.paste(L,(0,0),L); img.paste(t,(x0,y0))
print('trees',big)
# sea runs out into one flat colour at the edges, so the screen behind can be plain
a=np.asarray(img).astype(np.float32); lum=a.mean(2,keepdims=True); a=lum+(a-lum)*.88; yy,xx=np.mgrid[0:H,0:W]; e=np.clip(np.minimum(np.minimum(xx,W-1-xx),np.minimum(yy,H-1-yy)*1.6)/170,0,1); e=(e*e*(3-2*e))[...,None]
img=Image.fromarray(np.clip(a,0,255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.6,45,2)); al=Image.fromarray((e[...,0]*255).astype(np.uint8)); img.putalpha(al)
img.save('newmap.png'); 
def noise(h,w,base,oct,seed):
    r=np.random.default_rng(seed); out=np.zeros((h,w),np.float32); tot=0
    for i in range(oct):
        t=base/2**i; n=r.random((int(h/t)+4,int(w/t)+4)).astype(np.float32); out+=nd.zoom(n,(h/(n.shape[0]-3),w/(n.shape[1]-3)),order=3)[:h,:w]*.5**i; tot+=.5**i
    return out/tot
n=noise(1100,2400,100,4,5); f=noise(1100,2400,5,2,6); t=np.clip((n-.35)/.35,0,1); t=(t*t*(3-2*t)*.6)[...,None]
sea=np.array([24,58,68],np.float32)*(1-t)+np.array([33,80,90],np.float32)*t+((f-.5)*7)[...,None]
lum=sea.mean(2,keepdims=True); sea=lum+(sea-lum)*.88; Image.fromarray(np.clip(sea,0,255).astype(np.uint8)).save('sea.png')
