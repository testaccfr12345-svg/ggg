import pickle,numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
z=np.load('ground2.npz'); img=Image.fromarray(z['img']).convert('RGB'); din=z['din'].astype(np.float32); rock=z['rock']; pool=z['pool']; bi=pickle.load(open('bi2.pkl','rb')); o=pickle.load(open('masks.pkl','rb'))
rng=np.random.default_rng(3); Q=1.75; S=2
# spacing, radius, dark, main, light, clumps (0 even .. 1 groups)
T={'grass':(9.6,4.0,(38,64,34),(66,100,46),(106,140,66),.5),'jungle':(6.9,4.4,(22,50,26),(40,80,36),(74,118,50),.12),'savannah':(21,4.6,(78,80,34),(112,112,46),(150,146,66),.35),'swamp':(10.4,3.9,(48,58,34),(76,86,46),(112,120,66),.4),
   'desert':(56,3.3,(66,84,44),(92,116,58),(132,150,80),.3),'snow':(11,3.8,(44,70,70),(82,110,106),(216,228,232),.55)}
H,W=din.shape; big=0
nz=nd.zoom(rng.random((H//44+3,W//44+3)).astype(np.float32),44,order=1)[:H,:W]
ns={}; exec(open('paint2.py').read().split('\n')[[i for i,l in enumerate(open('paint2.py').read().split('\n')) if l.startswith('PLACE')][0]],ns)
for i,PX,PY,RR in ns['PLACE']:
    q=o[i]; b=q['b']; 
    if b not in T: continue
    sp,r,dk,mn,lt,cl=T[b]; tiny=.6 if i==7 else 1; sp*=Q*.86*tiny; r*=Q*.86*tiny; cl=.0 if i==7 else cl; R=int(RR*1.55+20); cx,cy=PX,PY
    x0,y0,x1,y1=max(0,cx-R),max(0,cy-R),min(W,cx+R),min(H,cy+R)
    pts=[]
    for y in np.arange(y0+4,y1-4,sp*.86):
        for x in np.arange(x0+4,x1-4,sp)+rng.random()*sp:
            px,py=x+rng.normal(0,sp*.26),y+rng.normal(0,sp*.26); ix,iy=int(px),int(py)
            if not(0<=ix<W and 0<=iy<H) or bi[iy,ix]!=b or din[iy,ix]<11+r/Q or rock[iy,ix]>.35 or pool[iy,ix]>.3: continue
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
    sz=(x1-x0,y1-y0); sh=sh.resize(sz,Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.8)); L=L.resize(sz,Image.LANCZOS)
    t=img.crop((x0,y0,x1,y1)); t.paste(Image.new('RGB',sz,(14,26,26)),(0,0),sh); t.paste(L,(0,0),L); img.paste(t,(x0,y0))
print('trees',big)
from PIL import ImageFont
a=np.asarray(img).astype(np.float32); lum=a.mean(2,keepdims=True); a=lum+(a-lum)*.88
img=Image.fromarray(np.clip(a,0,255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.8,45,2)); img.save('ring_plain.png')
import glob; F=sorted(glob.glob('/tmp/claude-0/s/616169558719/scratchpad/**/PatrickHand*.ttf',recursive=False)+glob.glob('/tmp/claude-0/s/616169558719/scratchpad/*/PatrickHand*.ttf')+glob.glob('/tmp/claude-0/s/616169558719/scratchpad/*/*/PatrickHand*.ttf'))[0]
lab,_=nd.label(z['land'])
def low(x,y): m=lab==lab[y,x]; return int(np.where(m.any(1))[0].max()),int(np.where(m.any(0))[0].mean())
L=[]
for n,x,y,s_ in [('Start island',1300,850,54),('Grass island',880,820,52),('Arctic',980,285,52),('Swamp',2110,500,52),('Jungle',2030,1205,52),('Savannah',1300,1375,52),('Desert',590,1260,52)]:
    yy_,xx_=low(x,y); L.append((n,xx_,yy_+s_*.62+8,s_))
L+=[('Snow',1605,low(1725,340)[0]+38,46),('Sand islands',345,low(230,825)[0]+42,46)]
print([(n,int(x),int(y)) for n,x,y,_ in L],img.size)
sh=Image.new('L',img.size); d=ImageDraw.Draw(sh)
for n,x,y,z_ in L: d.text((x,y+2),n,font=ImageFont.truetype(F,z_),fill=150,anchor='mm')
img.paste(Image.new('RGB',img.size,(12,30,36)),(0,0),sh.filter(ImageFilter.GaussianBlur(5))); d=ImageDraw.Draw(img)
for n,x,y,z_ in L: d.text((x,y),n,font=ImageFont.truetype(F,z_),fill=(237,232,220),anchor='mm')
img.save('ring.png'); img.resize((1950,1290),Image.LANCZOS).save('../horizon_island_map_v2.jpg',quality=94)
