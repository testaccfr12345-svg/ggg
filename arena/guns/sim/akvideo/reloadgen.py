"""reloadgen.py : from the solved video (rotogun2.json) to keys for AKClient. Clock of the script T = 1.15 * tau (TUNE.speed = 1.15), so all numbers in the script stay on the old clock"""
import numpy as np,json,sys
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Ro
from rotofit import GP,FPX,mat,yxz,GUN
SP=1.15; F1=FPX; Z=json.load(open('rotogun2.json')); F0=Z['f']; GV={float(k):np.array(v) for k,v in Z['m'].items()}
# --- facts of my rig (gun space, camera at 0, looking to -z), read from the lab by facts()
def facts():
    import strip as TT,suite,view as V
    r=TT.run(suite.REPO+'/guns',False,.4,tag='geo'); f=min(r['frames'],key=lambda f:abs(f['t']-1.2)); st=r['statics']; M=lambda c:(lambda R,p:np.block([[R,p[:,None]],[np.zeros((1,3)),np.ones((1,1))]]))(*[np.array(x,float) for x in V.cf(c)])
    ids={st[i-1]['name']:M(c) for i,c in f['parts']+f['hid']}; cam=M(f['cam']) if len(f['cam'])>3 else None; G=ids['Gun']; I=np.linalg.inv(G); return G,I@ids['Mag'],I@ids['LeftArm'],I@ids['RightArm']
KP=np.array([GP['F'],GP['R'],GP['C'],GP['gt'],GP['gb'],GP['bf'],GP['bb'],(0,-.15,.03),(-.06,.2,.09)])
def pj(q,f): z=np.minimum(q[:,2],-.05); return np.stack([f*q[:,0]/-z,-f*q[:,1]/-z],1)
def tomine(m): # same picture through my lens
    t=pj(KP@m[:3,:3].T+m[:3,3],F0); x0=np.concatenate([m[:3,3]*[1,1,F1/F0],Ro.from_matrix(m[:3,:3]).as_rotvec()])
    def res(x): q=mat(x); u=pj(KP@q[:3,:3].T+q[:3,3],F1); return np.concatenate([(u-t).ravel()/6,(x-x0)*np.array([18]*3+[14]*3)])
    s=least_squares(res,x0); return mat(s.x),np.linalg.norm(pj(KP@mat(s.x)[:3,:3].T+s.x[:3],F1)-t,axis=1)
if __name__=='__main__':
    G,M,LA,RA=facts(); np.savez('facts.npz',G=G,M=M,LA=LA,RA=RA); print('gun rest',np.round(G,3).tolist(),'\nmag in gun',np.round(M,3).tolist(),'\nleft arm in gun',np.round(LA,3).tolist())
    for t in sorted(GV):
        m,e=tomine(GV[t]); rel=np.linalg.inv(G)[:3,:3]@m[:3,:3]; print('%.3f'%t,'turn',np.round(yxz(rel),1),'pos off rest',np.round(m[:3,3]-G[:3,3],3),'px %.0f'%e.mean())
