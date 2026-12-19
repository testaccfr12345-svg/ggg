import numpy as np, json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from geom import *
LM={'F':np.array([0.001,0.294,-1.605]),'K':np.array([0.116,0.233,-0.55]),'R':np.array([0.006,0.338,-0.546]),
    'A':pos(ANCHOR),'G':np.zeros(3),'M':np.array([0,-0.36,-0.62])}
AX=(np.array([0,0.1,-0.5]),np.array([0,0.1,0.3]))
def g_of(p):
    g=np.eye(4); g[:3,:3]=Rot.from_rotvec(p[3:]).as_matrix(); g[:3,3]=p[:3]; return g
def v_of(g): return np.concatenate([g[:3,3],Rot.from_matrix(g[:3,:3]).as_rotvec()])
def resid(p,obs,prior,wp):
    g=g_of(p); r=[]
    for k,v in obs.items():
        if k=='B':
            a,b=project(np.stack([point(g,AX[0]),point(g,AX[1])]))
            t=(1.0-a[1])/(b[1]-a[1]+1e-9); x=a[0]+t*(b[0]-a[0]); r.append((x-v)*PX[0]/10)
        else:
            s=project(point(g,LM[k]))[0]; r+=list((s-np.array(v))*PX/10)
    if prior is not None: r+=list((p-prior)*wp)
    return r
def fit(obs,init,prior=None,wp=0.0):
    return least_squares(resid,init,args=(obs,prior,wp)).x
