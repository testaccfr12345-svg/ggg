import sys; sys.path.insert(0,'../wall/src')
import OpenEXR,numpy as np,cv2
from tone import film,out,WARM,COLD
def lay(p):
    r={};a=None
    for part in OpenEXR.File(p).parts:
        for k,v in part.channels.items():
            n=(part.name() or '')+'|'+k; x=v.pixels
            for g in('fire','gold','flint'):
                if g in n and x.ndim==3: r[g]=x[...,:3].astype('f4')
            if a is None and x.ndim==3 and x.shape[2]==4 and 'Combined' in n and not any(g in n for g in('fire','gold','flint')): a=x[...,3].astype('f4')
    return r,a
r,a=lay(sys.argv[1]); print({k:(v.shape,round(float(v.mean()),4)) for k,v in r.items()}, None if a is None else a.mean())
if a is None:
    for part in OpenEXR.File(sys.argv[1]).parts: print(part.name(),list(part.channels)[:6])
P=dict(np.load('../quick/plates.npz')); H,W=a.shape; w,h=1180,547
def bg(x,up=-.0,z=1.0):
    cx,cy=int(P['cx']),int(P['cy']); s=z*W/1092; M=np.float32([[s,0,W/2-s*cx],[0,s,235/759*H-s*(cy)]]); return cv2.warpAffine(x,M,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
y,x=np.mgrid[0:H,0:W].astype('f4'); fl=np.exp(-(((x-W/2)/(W*.42))**2)-(((y-H*.72)/(H*.62))**2))[...,None]
al=a[...,None]; k=float(sys.argv[2]) if len(sys.argv)>2 else .02
def cmpz(fire,gold,hands,carve):
    wall=(bg(P['cA'])+bg(P['cB']))*.5 if carve else (bg(P['gA'])+bg(P['gB']))*.5
    b=wall*fire*np.array([1,.62,.32],'f4')*.55*fl
    if gold: b=b+bg(P['gG'])*gold+bg(P['H'])*hands
    f=r['fire']*k*fire+r['gold']*k*6*gold+al*.004*np.array([.7,.8,1],'f4')
    return film(b*(1-al)+f)
A=cmpz(1.0,0,0,True); B=cmpz(.35,1.0,.9,False); C=film((bg(P['cA'])*COLD*.10*fl)*(1-al)+r['flint']*k*2.2)
out('mood.jpg',np.vstack([A,B])); out('mood_flint.jpg',C)
