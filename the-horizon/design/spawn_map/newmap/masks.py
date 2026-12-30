from PIL import Image
import numpy as np, pickle
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/'
a=np.asarray(Image.open(S+'map/real_map.jpg').convert('RGB')).astype(np.float32)
def px(x,z): return 572+(x+2600)*.07625, 250+(z+9199)*.07717
I=[(-4430,992,342,1.358,1.274,"sand"),(-6062,66,342,2.917,1.207,"sand"),(864,630,810,.704,1.347,"grass"),(-1276,2434,504,2.835,1.075,"grass"),(900,-5200,360,1.826,.864,"snow"),(2800,-5202,324,1.774,1.039,"snow"),(3666,632,504,1.309,1.339,"grass"),(2764,2690,468,.906,1.309,"grass"),(640,3420,468,.964,1.086,"grass"),(-2600,-9199,900,2.161,.817,"arctic"),(3800,-9199,950,2.759,.918,"arctic"),(-6601,5598,900,.744,.875,"desert"),(-3400,5700,860,.526,.905,"desert"),(1960,6671,900,.002,.792,"savannah"),(-674,7932,920,1.588,1.319,"savannah"),(2051,8409,439,2.352,1.192,"savannah"),(4000,8398,439,1.874,1.142,"savannah"),(5810,5469,880,2.489,1.179,"jungle"),(8447,5712,439,2.38,1.277,"jungle"),(5763,2762,439,1.805,.903,"jungle"),(7729,3565,439,2.294,.789,"jungle"),(7976,52,880,2.218,.797,"swamp"),(5682,-1523,430,2.954,1.287,"swamp"),(-4648,-3844,468,.578,.929,"grass"),(5504,-4476,396,.672,.941,"grass")]
Z=3; out=[]
for x,z,r,ang,asp,b in I:
    cx,cy=px(x,z); R=int(r*.0767*1.42+10); X,Y=int(cx)-R,int(cy)-R
    c=a[Y:Y+2*R,X:X+2*R]; g=nd.zoom(c.mean(2),Z,order=1); best=None
    yy,xx=np.mgrid[0:g.shape[0],0:g.shape[1]]; d=np.hypot(xx-R*Z,yy-R*Z)
    for t in range(56,150,4):
        l,k=nd.label(g>=t); e=set(np.unique(np.r_[l[0],l[-1],l[:,0],l[:,-1]]))-{0}
        f=nd.binary_opening(~np.isin(l,list(e)),iterations=5); l2,k2=nd.label(f)
        if not k2: continue
        q=np.unique(l2[d<r*.0767*Z*.4]); q=q[q>0]
        if not len(q): continue
        s=[(l2==i).sum() for i in q]; m=nd.binary_fill_holes(l2==q[int(np.argmax(s))]); fr=m.sum()/(np.pi*(r*.0767*Z)**2)
        if .42<fr<1.35 and not (m[0].any() or m[-1].any() or m[:,0].any() or m[:,-1].any()): best=(t,m,fr); break
    print(b,round(cx),round(cy),best and (best[0],round(float(best[2]),2)))
    out.append(dict(b=b,cx=cx,cy=cy,X=X,Y=Y,R=R,r=r*.0767,m=best[1] if best else None,g=g))
pickle.dump(out,open('masks.pkl','wb'))
