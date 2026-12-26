import numpy as np, cv2
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from build_anim import *
POLY=np.array([(0.50,0.614),(0.55,0.592),(0.56,0.627),(0.5725,0.742),(0.5825,0.84),(0.57,0.964),(0.5625,1.0),(0.3875,1.0),(0.40,0.955),(0.4325,0.849),(0.465,0.734)])
RW,RH=320,180
def raster(poly):
    m=np.zeros((RH,RW),np.uint8); cv2.fillPoly(m,[np.round(poly*[RW,RH]).astype(np.int32)],1); return m
REF=raster(POLY)
u=np.linspace(-0.5,0.5,9)
FACE=[]
for a in u:
    for b in u:
        for s in (-0.5,0.5):
            FACE+= [(s,a,b),(a,s,b),(a,b,s)]
FACE=np.array(FACE)
def cfm(c):
    M=np.eye(4); M[:3,3]=c[:3]; M[:3,:3]=np.array(c[3:]).reshape(3,3); return M
C0L=cfm([-0.3383350372314453,-0.7062911987304688,0.39975738525390625,0.9554311037063599,0.27859482169151306,-0.09765319526195526,-0.05208803713321686,0.48468607664108276,0.8731359243392944,0.29058223962783813,-0.8291345834732056,0.4775956869125366])
L=3.84
def arm_mask(A,w,dd=None):
    p=FACE*[w,L,dd if dd else w]; p=p@A[:3,:3].T+A[:3,3]; p=p[p[:,2]<-0.05]
    if len(p)<3: return np.zeros((RH,RW),np.uint8)
    s=project(p)*[RW,RH]; h=cv2.convexHull(s.astype(np.float32)); m=np.zeros((RH,RW),np.uint8)
    cv2.fillPoly(m,[np.round(h).astype(np.int32)],1); return m
def iou(m): return (m&REF).sum()/max((m|REF).sum(),1)
GREF=g_of(p740)
def A_of(x):
    rel=np.eye(4); rel[:3,:3]=Rot.from_rotvec(x[:3]).as_matrix(); rel[:3,3]=x[3:6]; return rel
x0=np.concatenate([Rot.from_matrix(C0L[:3,:3]).as_rotvec(),C0L[:3,3],[0.8]])
def cost(x): return 1-iou(arm_mask(GREF@A_of(x),x[6]))
if __name__=='__main__':
    print('init iou',1-cost(x0))
    best=x0
    for it in range(4):
        r=minimize(cost,best,method='Powell',options={'xtol':1e-3,'ftol':1e-4,'maxfev':4000}); best=r.x; print(it,1-r.fun,np.round(best,3))
    np.save('armfit.npy',best)
    A=A_of(best); print('C0',np.round(A,4).tolist(),'w',best[6])
