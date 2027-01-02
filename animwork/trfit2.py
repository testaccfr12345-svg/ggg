import numpy as np, json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot, Slerp
from lmfit import LM, AX
from geom import *
O=json.load(open('keyobs.json'))
GV=np.load('vertpose.npy')
Rh=Rot.from_matrix(IDLE[:3,:3]); Rv=Rot.from_matrix(GV[:3,:3]); Ph=IDLE[:3,3]; Pv=GV[:3,3]
SL=Slerp([0,1],Rot.concatenate([Rh,Rv]))
def R_of(a):
    if 0<=a<=1: return SL(a)
    return Rot.from_rotvec((Rv*Rh.inv()).as_rotvec()*a)*Rh
def g_of(p):
    g=np.eye(4); g[:3,:3]=(Rot.from_rotvec(p[4:])*R_of(float(p[0]))).as_matrix(); g[:3,3]=Ph+(Pv-Ph)*p[0]+p[1:4]; return g
def resid(p,obs,wd,we):
    g=g_of(p); r=[]
    for k,v in obs.items():
        if k=='B':
            a,b=project(np.stack([point(g,AX[0]),point(g,AX[1])]))
            t=(1.0-a[1])/(b[1]-a[1]+1e-9); x=a[0]+t*(b[0]-a[0]); r.append((x-v)*PX[0]/10)
        else:
            s=project(point(g,LM[k]))[0]; r+=list((s-np.array(v))*PX/10)
    return r+list(p[1:4]*wd)+list(p[4:]*we)
def fit(obs,init,wd=6,we=6): return least_squares(resid,init,args=(obs,wd,we)).x
if __name__=='__main__':
    res={}
    for seq in [[96,100,104,107,109,110,111,112,113,114,116,118,121,125,150],[201,198,195,193,191,190,189,187,185,183,181,179,176,172,150]]:
        p=np.zeros(7)
        for n in seq:
            p=fit(O[str(n)],p); res[str(n)]=p.tolist()
            err=np.abs(np.array(resid(p,O[str(n)],0,0))[:-6]).max()
            print(n,'a %.3f d %s e %s err %.2f'%(p[0],np.round(p[1:4],3),np.round(np.degrees(p[4:]),1),err))
        print()
    json.dump(res,open('trposes.json','w'))
