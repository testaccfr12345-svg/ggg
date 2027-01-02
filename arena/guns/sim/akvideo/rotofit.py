"""rotofit.py : his video -> poses of MY rifle and magazine. Pixels measured in the 1792 wide recording, crosshair = 0,0; tau = seconds after the left hand leaves the gun.
gun points: F front sight tip, R end of the rear sight, C rear end of the top cover, S front of the stock (left side); magazine corners: tf tb = top (lips) front/back, bf bb = bottom front/back"""
import numpy as np,json
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Ro
FPX=414/np.tan(np.radians(35))
GP=dict(F=(-.015,.30,-1.61),R=(-.015,.34,-.56),C=(-.015,.335,-.02),S=(-.06,.20,.09),gt=(-.01,.12,-.47),gb=(-.01,.12,-.30),bf=(-.01,-.225,-.675),bb=(-.01,-.37,-.58))
W=dict(F=1.,R=.8,C=1.,S=.5,gt=.7,gb=.5,bf=.8,bb=.8)
GUN={ # tau: points
.2:dict(F=(62,-50),R=(160,26),S=(390,316),C=(356,206),gt=(94,164),bf=(4,240),bb=(-10,316),gb=(98,275)),
.267:dict(F=(67,-52),R=(179,19),S=(398,371),C=(375,240),gt=(95,144),bf=(3,206),bb=(-29,286),gb=(89,254)),
.3:dict(F=(70,-52),R=(174,19),S=(394,378),C=(367,240),gt=(91,144),bf=(-1,206)),
.367:dict(F=(70,-45),R=(165,20),S=(395,365),C=(385,255),gt=(88,142),bf=(0,215)),
.5:dict(F=(72,-45),R=(160,15),S=(380,360),C=(380,250),gt=(88,140),bf=(3,210)),
.517:dict(F=(89,-45),R=(163,-1),S=(342,350),C=(321,219)),
.533:dict(F=(85,-54),R=(161,-1),S=(334,344),C=(327,212)),
.55:dict(F=(91,-50),R=(167,-4),S=(330,344),C=(318,212)),
.567:dict(F=(87,-63),R=(172,-4),S=(328,341),C=(314,212)),
.583:dict(F=(92,-63),R=(172,-4),S=(347,337),C=(327,206)),
.6:dict(F=(95,-67),R=(185,-8),S=(360,344),C=(340,208)),
.633:dict(F=(87,-70),R=(190,-15),S=(374,364),C=(356,212)),
.667:dict(F=(90,-74),R=(196,-22),S=(375,385)),
.7:dict(F=(91,-77),R=(192,-29)),
.767:dict(F=(84,-67),R=(181,-1),S=(387,399)),
.833:dict(F=(65,-29),R=(168,12),S=(403,392),C=(361,268)),
.867:dict(F=(63,-36),R=(169,10),S=(422,399)),
.9:dict(F=(59,-36),R=(170,33),S=(432,392),C=(397,281)),
.933:dict(F=(51,-45),R=(161,37),S=(423,401),C=(396,277)),
.967:dict(F=(56,-45),R=(174,43),C=(408,281)),
1.0:dict(F=(48,-38),R=(169,40),C=(404,302),gt=(77,137),gb=(59,240)),
1.067:dict(F=(51,-59),R=(171,19),C=(410,309),gt=(78,141),gb=(65,240)),
1.133:dict(F=(54,-70),R=(185,19),C=(415,309),gt=(91,127),gb=(70,226)),
1.2:dict(F=(60,-75),R=(187,25),C=(400,285),gt=(90,108),gb=(75,215)),
1.3:dict(F=(52,-67),R=(176,6),C=(363,261),gt=(87,116),gb=(66,206)),
1.317:dict(F=(51,-67),R=(175,6),C=(363,261)),
1.333:dict(F=(56,-63),R=(160,6),S=(371,399),gt=(77,123),gb=(70,219)),
1.35:dict(F=(56,-56),R=(160,12),S=(370,392),C=(349,275),gt=(87,130),gb=(80,240)),
1.367:dict(F=(51,-54),R=(161,19),S=(379,392),C=(347,268),gt=(78,123),gb=(78,247),bf=(16,171),bb=(3,247)),
1.4:dict(F=(45,-54),R=(160,26),S=(401,385),C=(394,275),gt=(87,116),gb=(81,254),bf=(8,185),bb=(-6,272)),
1.467:dict(F=(62,-75),R=(172,20),S=(395,370),C=(378,255),gt=(92,118),gb=(85,230),bf=(8,180),bb=(4,256)),
1.533:dict(F=(56,-70),R=(160,-11),S=(370,350),C=(363,240),gt=(94,130),gb=(90,229),bf=(7,196),bb=(-3,254)),
1.583:dict(F=(58,-73),R=(150,-1),S=(354,371),bf=(10,199),bb=(7,270)),
1.617:dict(F=(54,-73),R=(143,3),S=(353,385),bf=(22,206),bb=(12,275)),
1.65:dict(F=(48,-73),R=(135,6),bf=(35,236),bb=(48,300)),
}
G0=np.array([[0.993,0.108,0.045,0.323],[-0.108,0.994,-0.018,-0.531],[-0.047,0.013,0.999,-0.573],[0,0,0,1.]])
def px(q): z=np.minimum(q[:,2],-.05); return np.stack([FPX*q[:,0]/-z,-FPX*q[:,1]/-z],1)
def mat(x): m=np.eye(4); m[:3,:3]=Ro.from_rotvec(x[3:]).as_matrix(); m[:3,3]=x[:3]; return m
def yxz(R): e=Ro.from_matrix(R).as_euler('YXZ',degrees=True); return np.array([e[1],e[0],e[2]])
def fitgun(smooth=1.0,steps=((.5,.517),(.517,.533),(1.333,1.35),(1.35,1.367)),verbose=True):
    T=sorted(GUN); n=len(T); x0=np.tile(np.concatenate([G0[:3,3],Ro.from_matrix(G0[:3,:3]@Ro.from_euler('YXZ',[3,14,-30],degrees=True).as_matrix()).as_rotvec()]),(n,1))
    A=[np.array([GP[k] for k in GUN[t]]) for t in T]; B=[np.array(list(GUN[t].values()),float) for t in T]; w=[np.array([W[k] for k in GUN[t]]) for t in T]
    def res(v):
        x=v.reshape(n,6); o=[]
        for i in range(n): m=mat(x[i]); o.append(((px(A[i]@m[:3,:3].T+m[:3,3])-B[i])*w[i][:,None]).ravel())
        for i in range(n-1):
            dt=T[i+1]-T[i]; k=smooth*(.35 if (T[i],T[i+1]) in steps else 1)/np.sqrt(max(dt,.016)/.03); d=(x[i+1]-x[i])*np.array([90]*3+[55]*3); o.append(d*k)
        o.append((x[:,2]-G0[2,3]).ravel()*6) # depth is only weakly seen
        return np.concatenate(o)
    s=least_squares(res,x0.ravel(),loss='soft_l1',f_scale=15,max_nfev=60); x=s.x.reshape(n,6); out={}
    for i,t in enumerate(T):
        m=mat(x[i]); e=np.linalg.norm(px(A[i]@m[:3,:3].T+m[:3,3])-B[i],axis=1); out[t]=m
        if verbose: rel=np.linalg.inv(G0)[:3,:3]@m[:3,:3]; print('%.3f'%t,'turn (pitch yaw roll)',np.round(yxz(rel),1),'pos',np.round(m[:3,3]-G0[:3,3],3),'px off mean %.0f max %.0f'%(e.mean(),e.max()))
    return out
if __name__=='__main__': o=fitgun(); json.dump({str(k):v.tolist() for k,v in o.items()},open('rotogun.json','w'))
