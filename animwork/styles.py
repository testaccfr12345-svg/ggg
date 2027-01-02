import numpy as np, json
from scipy.spatial.transform import Rotation as Rot
GH=np.load('hold_sil2.npy'); IO=np.load('idle_old.npy'); L=3.072*0.4493
def cfm(c):
    M=np.eye(4); M[:3,3]=c[:3]; M[:3,:3]=np.array(c[3:]).reshape(3,3); return M
HOLDARM=cfm([-0.1288,-0.6068,-1.0924,-0.5976,0.1433,0.7889,-0.2576,0.8974,-0.3582,-0.7593,-0.4173,-0.4993])
def gun(p,yaw,pitch,roll):
    G=np.eye(4); G[:3,:3]=Rot.from_euler('YXZ',[yaw,pitch,roll],degrees=True).as_matrix(); G[:3,3]=p; return G
def arm(G,tip,S):
    T=G[:3,:3]@np.array(tip)+G[:3,3]; Y=T-np.array(S); Y/=np.linalg.norm(Y)
    X=np.cross(Y,[0,0,1.]); X/=np.linalg.norm(X); Z=np.cross(X,Y)
    A=np.eye(4); A[:3,:3]=np.stack([X,Y,Z],1); A[:3,3]=T-Y*L/2; return np.linalg.inv(G)@A
H=(-0.03,0.0,-1.3); SH=(-0.8,-1.7,0.3)
ST=[
 ('1 Current',GH,None),
 ('2 CS classic',gun((0.32,-0.42,-0.62),4,1,-2),(H,SH)),
 ('3 Centered',gun((0.02,-0.5,-0.85),2,3,0),((-0.03,0,-1.3),(-0.6,-1.8,0.3))),
 ('4 High ready',gun((0.2,-0.3,-0.75),3,0,-3),(H,SH)),
 ('5 Canted 25',gun((0.2,-0.38,-0.62),3,0,-25),(H,SH)),
 ('6 Low ready',gun((0.25,-0.56,-0.55),4,-12,-5),(H,SH)),
 ('7 Extended',gun((0.3,-0.38,-0.88),3,0,-3),((-0.03,0,-1.25),(-0.7,-1.6,0.1))),
 ('8 Tucked close',gun((0.24,-0.4,-0.36),6,0,-6),(H,SH)),
 ('9 Side show',gun((0.3,-0.45,-0.62),14,2,-8),(H,SH)),
 ('10 Magwell grip',gun((0.32,-0.42,-0.62),4,1,-2),((0,-0.28,-0.5),(-0.6,-1.7,0.4))),
 ('11 C-clamp',gun((0.32,-0.42,-0.62),4,1,-2),((-0.12,0.12,-1.45),(-1.4,-1.1,0.1))),
 ('12 Wide right',gun((0.46,-0.45,-0.62),8,0,-4),(H,SH)),
]
out=[]
def cfs(M): return [*M[:3,3],*M[:3,:3].ravel()]
for name,G,a in ST:
    A=HOLDARM if a is None else arm(G,*a)
    out.append([name,cfs(G@np.linalg.inv(IO)),cfs(A)])
json.dump(out,open('styles.json','w')); print(len(out))
