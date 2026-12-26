import json, numpy as np, cv2
from ecc import load, mask_of
def sim_params(ecc_file, ref):
    E=json.load(open(ecc_file)); M=mask_of(load(ref)); ys,xs=np.nonzero(M); c=np.array([xs.mean(),ys.mean()])
    out={}
    for k,(W,cc) in E.items():
        W=np.array(W); A=W[:,:2]
        p=A@c+W[:,2]-c
        s=np.sqrt(abs(np.linalg.det(A))); th=np.degrees(np.arctan2(A[1,0]-A[0,1],A[0,0]+A[1,1]))
        out[int(k)]=(p[0],p[1],s,th,cc)
    return c,out
