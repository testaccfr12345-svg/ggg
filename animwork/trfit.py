import numpy as np, json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot, Slerp
from lmfit import LM, AX
from geom import *
O=json.load(open('keyobs.json'))
Rh=Rot.from_matrix(IDLE[:3,:3]); 
GV=np.load('vertpose.npy'); Rv=Rot.from_matrix(GV[:3,:3])
SL=Slerp([0,1],Rot.concatenate([Rh,Rv]))
def R_of(a):
    a=float(a)
    if 0<=a<=1: return SL(a)
    rel=(Rv*Rh.inv()).as_rotvec()
    return Rot.from_rotvec(rel*a)*Rh
def g_of(p):
    g=np.eye(4); g[:3,:3]=(Rot.from_rotvec(p[4:])*R_of(p[0])).as_matrix(); g[:3,3]=p[1:4]; return g
def resid(p,obs,prior,wp,we):
    g=g_of(p); r=[]
    for k,v in obs.items():
        if k=='B':
            a,b=project(np.stack([point(g,AX[0]),point(g,AX[1])]))
            t=(1.0-a[1])/(b[1]-a[1]+1e-9); x=a[0]+t*(b[0]-a[0]); r.append((x-v)*PX[0]/10)
        else:
            s=project(point(g,LM[k]))[0]; r+=list((s-np.array(v))*PX/10)
    r+=list(p[4:]*we)
    if prior is not None: r+=list((p-prior)*wp)
    return r
def fit(obs,init,prior=None,wp=0.0,we=8.0):
    return least_squares(resid,init,args=(obs,prior,wp,we)).x
if __name__=='__main__':
    res={}
    p0=np.concatenate([[0],IDLE[:3,3],[0,0,0]])
    pv=np.concatenate([[1],GV[:3,3],[0,0,0]])
    for seq,start in [([96,100,104,107,109,110,111,112,113,114,116,118,121,125,150],p0),([201,198,195,193,191,190,189,187,185,183,181,179,176,172,150],p0)]:
        p=start.copy()
        for n in seq:
            p=fit(O[str(n)],p,p,0.2); res[str(n)]=p.tolist()
            g=g_of(p); err=np.abs(np.array(resid(p,O[str(n)],None,0,0))[:-3]).max()
            print(n,'a %.3f pos %s e %s maxerr %.2f'%(p[0],np.round(p[1:4],3),np.round(np.degrees(p[4:]),1),err))
        print()
    json.dump(res,open('trposes.json','w'))
