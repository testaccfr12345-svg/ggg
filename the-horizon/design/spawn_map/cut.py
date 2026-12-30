from PIL import Image
import numpy as np
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/'
src=Image.open(S+'map/real_map.jpg').convert('RGB'); a=np.asarray(src).astype(float)
P={'grass':(983,1168,50),'jungle':(1217,1380,90),'savannah':(918,1475,92),'swamp':(1380,963,84)}
sh=Image.new('RGB',(1060,270),(24,28,26))
for i,(n,(cx,cy,r)) in enumerate(P.items()):
    R=int(r*1.12); c=a[cy-R:cy+R,cx-R:cx+R]; g=nd.zoom(c.mean(2),3,order=1)
    best=None
    for t in range(60,125,5):
        wall=g<t
        l,k=nd.label(~wall); edge=set(np.unique(np.r_[l[0],l[-1],l[:,0],l[:,-1]]))-{0}
        out=np.isin(l,list(edge)); f=nd.binary_opening(~out,iterations=5); l2,k2=nd.label(f)
        if not k2: continue
        s=nd.sum(f,l2,range(1,k2+1)); fr=s.max()/f.size
        if .3<fr<.72: best=(t,nd.binary_fill_holes(l2==1+int(np.argmax(s))),fr); break
    print(n,best and (best[0],round(best[2],2)))
    if not best: continue
    al=np.clip(nd.gaussian_filter(best[1].astype(float),1.6)*1.5-.25,0,1)
    C=nd.zoom(c,(3,3,1),order=1)
    im=Image.fromarray(np.dstack([np.clip(C*1.15,0,255),al*255]).astype('uint8'),'RGBA')
    im=im.crop(im.getbbox()); q=max(im.size); o=Image.new('RGBA',(q,q),(60,50,30,0)); o.paste(im,((q-im.width)//2,(q-im.height)//2))
    o=o.resize((256,256),Image.LANCZOS); o.save(S+f'solo/isl_{n}.png'); sh.paste(o,(5+i*264,7),o)
sh.save(S+'solo/chk.jpg')
