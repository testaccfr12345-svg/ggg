import numpy as np, json
from PIL import Image
D='/tmp/claude-0/s/616169558719/scratchpad/ref/c/'
res={}
for r in range(24,180):
    a=np.asarray(Image.open(D+'r_%03d.png'%r).convert('RGB')).astype(int)
    R,G,B=a[...,0],a[...,1],a[...,2]
    dark=((R+G+B)/3<70)&(B-R<25)
    dark[:22]=False; dark[:,:8]=False; dark[:,-8:]=False
    ys,xs=np.nonzero(dark)
    y0=ys.min(); tx=xs[ys<=y0+2].mean()
    pts=[]
    cx=tx
    for y in range(y0+8,y0+45):
        row=np.nonzero(dark[y, max(0,int(cx)-14):int(cx)+15])[0]
        if len(row)==0: continue
        c=row.mean()+max(0,int(cx)-14)
        pts.append((c,y)); cx=c
    pts=np.array(pts)
    if len(pts)>5:
        k=np.polyfit(pts[:,1],pts[:,0],1)[0]
        ang=np.degrees(np.arctan(k))
    else: ang=None
    res[r]=(tx/480,y0/270,ang)
json.dump(res,open('track.json','w'))
for r in range(24,180,2): t=res[r]; print(r,round(t[0],3),round(t[1],3),None if t[2] is None else round(t[2],1))
