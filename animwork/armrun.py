import numpy as np, json, sys
from armtrack import *
FC=0.27
A=np.load('arm_new.npy',allow_pickle=True).item()['A']
R=A[:3,:3]; Y=R[:,1]; H=A[:3,3]+Y*L/2; s=project(H)[0]
X0=np.array([s[0],s[1],-H[2],np.arcsin(Y[1]),np.arctan2(Y[0],-Y[2]),0.])
out={}
def run(frames):
    x=X0.copy()
    for n in frames:
        cream,_=masks(n)
        if cream.sum()<25: out[n]=None; print(n,'hidden',flush=True); continue
        x,c,a=fit(n,x,FC); out[n]=[list(x),c]; print(n,round(c,3),a,np.round(x,3),flush=True)
run(range(570,612,2) if sys.argv[1]=='A' else range(740,648,-2))
json.dump({k:v for k,v in out.items()},open('arm_%s.json'%sys.argv[1],'w'))
