import newhold
import json, numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.spatial.transform import Rotation as Rot, Slerp
from trfit2 import fit, g_of, O, GV, IDLE, Ph, Pv
from geom import *
from lmfit import LM
V=GV
SH={int(k):np.array(v[:4]) for k,v in json.load(open('sim_hold.json')).items()}
SM={int(k):np.array(v[:4]) for k,v in json.load(open('sim_move.json')).items()}
PIV_H=np.array([379.9,286.1])/[640,360]; PIV_M=np.array([421.9,257.4])/[640,360]
def surf_point(gref,gours,piv):
    w=GUNV@gref[:3,:3].T+gref[:3,3]; s=project(w); d=np.linalg.norm(s-piv,axis=1)
    idx=np.argsort(d)[:200]; idx=idx[np.argsort(-w[idx,2])][:40]
    loc=GUNV[idx].mean(0); return gours[:3,:3]@loc+gours[:3,3]
def rotm(axis,ang):
    return Rot.from_rotvec(axis/np.linalg.norm(axis)*ang).as_matrix()
def simM(q,P,sign=1):
    dx,dy,s,r=q; D=-P[2]
    P1=P/s; k=TY*(-P1[2])/180
    P2=P1+np.array([dx*k,-dy*k,0])
    M=np.eye(4); R=rotm(P2,sign*np.radians(r)); M[:3,:3]=R; M[:3,3]=P2-R@P; return M
def chk(M,g,P,q):
    w=GUNV[::50]@g[:3,:3].T+g[:3,3]; s0=project(w)*[640,360]; c=project(P)[0]*[640,360]
    dx,dy,s,r=q; th=np.radians(r); A=s*np.array([[np.cos(th),-np.sin(th)],[np.sin(th),np.cos(th)]])
    tgt=(s0-c)@A.T+c+[dx,dy]
    w2=w@M[:3,:3].T+M[:3,3]; s2=project(w2)*[640,360]; return np.abs(s2-tgt).max()
p740=fit(O['740'],np.zeros(7)); p150=fit(O['150'],np.array([1,0,0,0,0,0,0.]))
GH_ref=g_of(p740); GV_ref=g_of(p150)
P_H=surf_point(GH_ref,IDLE,PIV_H); P_M=surf_point(GV_ref,V,PIV_M)
if __name__=='__main__':
    print('p740',np.round(p740,3),'p150',np.round(p150,3))
    print('P_H',P_H,project(P_H),'P_M',P_M,project(P_M))
    for q in [(10,15,1.17,-5.5),(46,-9,1.03,2.9),(0,0,1.1,8)]:
        for sg in (1,-1): print(q,sg,'H %.2f'%chk(simM(q,P_H,sg),IDLE,P_H,q),'M %.2f'%chk(simM(q,P_M,sg),V,P_M,q))
from scipy.optimize import least_squares
def vis_pts(g,n=500):
    w=GUNV@g[:3,:3].T+g[:3,3]; s=project(w); ok=(-w[:,2]>0.3)&(s[:,0]>0)&(s[:,0]<1)&(s[:,1]>0)&(s[:,1]<1)
    idx=np.nonzero(ok)[0]; idx=idx[np.linspace(0,len(idx)-1,min(n,len(idx))).astype(int)]; return w[idx]
def M_of(x):
    M=np.eye(4); M[:3,:3]=Rot.from_rotvec(x[:3]).as_matrix(); M[:3,3]=x[3:]; return M
def x_of(M): return np.concatenate([Rot.from_matrix(M[:3,:3]).as_rotvec(),M[:3,3]])
_cache={}
def fitM(q,g,P,key):
    if key not in _cache: _cache[key]=vis_pts(g)
    w=_cache[key]; s0=project(w)*[640,360]; c=project(P)[0]*[640,360]
    dx,dy,s,r=q; th=np.radians(r); A=s*np.array([[np.cos(th),-np.sin(th)],[np.sin(th),np.cos(th)]])
    tgt=(s0-c)@A.T+c+[dx,dy]
    def res(x):
        M=M_of(x); w2=w@M[:3,:3].T+M[:3,3]; return (project(w2)*[640,360]-tgt).ravel()
    x=least_squares(res,x_of(simM(q,P))).x; e=np.linalg.norm(res(x).reshape(-1,2),axis=1)
    return M_of(x),np.median(e)
