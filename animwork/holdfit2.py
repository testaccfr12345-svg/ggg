from holdfit import *
import itertools
G1=np.load('hold_sil.npy')
def iou(G):
    m=sil(G).astype(bool); r=REF.astype(bool); return (m&r&VALID).sum()/((m|r)&VALID).sum()
def pose(k,ax,ay,az):
    R=Rot.from_euler('xyz',[ax,ay,az],degrees=True).as_matrix()@G1[:3,:3]
    Fw=G1[:3,:3]@LM['F']+G1[:3,3]; Fn=Fw*k
    G=np.eye(4); G[:3,:3]=R; G[:3,3]=Fn-R@LM['F']; return G
best=(0,None)
for k,ax,ay,az in itertools.product([0.6,0.65,0.7,0.75,0.8,0.85,0.9,1.0],range(-16,17,4),range(-16,17,4),range(-16,17,4)):
    Gp=pose(k,ax,ay,az); g=Gp[:3,3]; v=iou(Gp)-(3*np.linalg.norm(project(g)[0]-[0.635,0.985]) if g[2]<-0.05 else 9)
    if v>best[0]: best=(v,(k,ax,ay,az))
print(best)
x=np.array(best[1],float)
def cst(x):
    Gp=pose(*x); g=Gp[:3,3]; return 1-iou(Gp)+(3*np.linalg.norm(project(g)[0]-[0.635,0.985]) if g[2]<-0.05 else 9)
r=minimize(cst,x,method='Nelder-Mead',options={'initial_simplex':[x]+[x+np.eye(4)[i]*[0.05,2,2,2][i] for i in range(4)],'xatol':1e-3,'fatol':1e-4})
print(1-r.fun,r.x); G=pose(*r.x); np.save('hold_sil2.npy',G); print(np.round(G,3).tolist())
im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/0741.jpg'),(RW*2,RH*2))
c,_=cv2.findContours(cv2.resize(sil(G),(RW*2,RH*2),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,c,-1,(0,255,0),1)
cv2.polylines(im,[np.round(REFG*[RW*2,RH*2]).astype(np.int32)],True,(255,0,255),1)
cv2.imwrite('out/holdfit2.png',im)
