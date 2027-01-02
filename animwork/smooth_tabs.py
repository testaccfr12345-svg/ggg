import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as Rot
def smooth(Gs,sig,circ=False):
    Gs=np.array(Gs); R0=Rot.from_matrix(Gs[len(Gs)//2][:3,:3])
    P=Gs[:,:3,3]; rv=(R0.inv()*Rot.from_matrix(Gs[:,:3,:3])).as_rotvec()
    mode='wrap' if circ else 'nearest'
    P2=gaussian_filter1d(P,sig,axis=0,mode=mode); r2=gaussian_filter1d(rv,sig,axis=0,mode=mode)
    out=[]
    for i in range(len(Gs)):
        G=np.eye(4); G[:3,:3]=(R0*Rot.from_rotvec(r2[i])).as_matrix(); G[:3,3]=P2[i]; out.append(G)
    if not circ: out[0]=Gs[0]; out[-1]=Gs[-1]
    return out
