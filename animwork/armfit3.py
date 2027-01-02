from armfit import *
import itertools
TOP=np.array([0.525,0.603])
def arm_A(d,phi,t,roll):
    H=unproject(TOP,d)
    ph=np.radians(phi); tt=np.radians(t)
    v=np.array([np.cos(ph)*np.sin(tt),-np.sin(ph)*np.sin(tt),np.cos(tt)])
    y=-v; tmp=np.array([0,0,1.]) if abs(y[2])<0.9 else np.array([1.,0,0])
    x=np.cross(y,tmp); x/=np.linalg.norm(x); z=np.cross(x,y)
    R0=np.stack([x,y,z],1); R=R0@Rot.from_euler('y',roll,degrees=True).as_matrix()
    A=np.eye(4); A[:3,:3]=R; A[:3,3]=H-R@np.array([0,L/2,0]); return A
best=(0,None)
for d,phi,t,roll,w in itertools.product([1.55,1.65,1.75],range(80,170,6),range(10,90,6),range(0,90,10),np.arange(0.5,1.8,0.08)):
    v=iou(arm_mask(arm_A(d,phi,t,roll),w))
    if v>best[0]: best=(v,(d,phi,t,roll,w))
print(best)
x=np.array(best[1],float)
r=minimize(lambda x:1-iou(arm_mask(arm_A(*x[:4]),x[4]))+10*max(0,abs(x[0]-1.65)-0.1),x,method='Nelder-Mead',options={'xatol':1e-3,'fatol':1e-4,'initial_simplex':x+np.diag([0.1,4,4,6,0.05])@np.vstack([np.zeros(5),np.eye(5)]).T.T if False else None})
print(1-r.fun,np.round(r.x,3))
A=arm_A(*r.x[:4]); rel=np.linalg.inv(GREF)@A
np.save('armrel.npy',dict(rel=rel,w=r.x[4]),allow_pickle=True)
print('C0',np.round(rel,4).tolist())
m=arm_mask(A,r.x[4]); import cv2
img=np.stack([REF*120,m*120,np.zeros_like(m)],2).astype(np.uint8); cv2.imwrite('out/armfit.png',cv2.resize(img,(640,360),interpolation=cv2.INTER_NEAREST))
