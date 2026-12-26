import numpy as np, json
from PIL import Image
D='/tmp/claude-0/s/616169558719/scratchpad/ref/c/'
out={}
for r in range(0,180):
    a=np.asarray(Image.open(D+'r_%03d.png'%r).convert('RGB')).astype(int)
    R,G,B=a[...,0],a[...,1],a[...,2]
    lum=(R+G+B)/3
    dark=(lum<70)&(B-R<25)
    dark[:22]=False; dark[:, :8]=False; dark[:, -8:]=False
    ys,xs=np.nonzero(dark[:, :])
    if len(ys)==0: out[r]=None; continue
    y0=ys.min()
    sel=ys<=y0+2
    tip=(float(xs[sel].mean()),float(y0))
    m=(ys<y0+70)
    X=np.stack([xs[m],ys[m]],1).astype(float)
    c=X.mean(0); u,s,vt=np.linalg.svd(X-c,full_matrices=False)
    d=vt[0]; 
    if d[1]<0: d=-d
    ang=float(np.degrees(np.arctan2(d[0],d[1])))
    out[r]=dict(tip=tip,ang=ang,n=int(m.sum()))
json.dump(out,open('/tmp/claude-0/s/616169558719/scratchpad/bl/track.json','w'))
for r in range(20,180,2):
    o=out[r]; print(r, None if o is None else (round(o['tip'][0]/480,3),round(o['tip'][1]/270,3),round(o['ang'],1),o['n']))
