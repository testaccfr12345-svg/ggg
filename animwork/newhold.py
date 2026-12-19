import numpy as np, geom, trfit2
from scipy.spatial.transform import Rotation as Rot, Slerp
from trfit2 import fit, g_of, O
IDLE_OLD=geom.IDLE.copy()
GH=np.load('hold_sil2.npy')
geom.IDLE=GH; trfit2.IDLE=GH; trfit2.Rh=Rot.from_matrix(GH[:3,:3]); trfit2.Ph=GH[:3,3]
trfit2.SL=Slerp([0,1],Rot.concatenate([trfit2.Rh,trfit2.Rv]))
np.save('idle_old.npy',IDLE_OLD)
