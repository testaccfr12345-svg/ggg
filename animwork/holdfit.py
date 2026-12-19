import numpy as np, cv2
from scipy.optimize import minimize
from scipy.spatial.transform import Rotation as Rot
from geom import GUNV, project
from lmfit import LM
RW,RH=320,180
REFG=np.array([(0.545,0.53),(0.555,0.555),(0.605,0.565),(0.61,0.60),(0.70,0.72),(0.75,0.79),(0.80,0.86),(0.845,1.0),(0.56,1.0),(0.575,0.80),(0.565,0.70),(0.555,0.60)])
ARM=np.array([(0.50,0.614),(0.55,0.592),(0.56,0.627),(0.5725,0.742),(0.5825,0.84),(0.57,0.964),(0.5625,1.0),(0.3875,1.0),(0.40,0.955),(0.4325,0.849),(0.465,0.734)])
def rast(p):
    m=np.zeros((RH,RW),np.uint8); cv2.fillPoly(m,[np.round(p*[RW,RH]).astype(np.int32)],1); return m
REF=rast(REFG); EXC=rast(ARM); VALID=(1-EXC).astype(bool)
P=GUNV[::max(1,len(GUNV)//25000)]
K=np.ones((5,5),np.uint8)
def sil(G):
    w=P@G[:3,:3].T+G[:3,3]; w=w[w[:,2]<-0.1]; s=project(w)*[RW,RH]; ok=(s[:,0]>=0)&(s[:,0]<RW)&(s[:,1]>=0)&(s[:,1]<RH); s=s[ok].astype(int)
    m=np.zeros((RH,RW),np.uint8); m[s[:,1],s[:,0]]=1; return cv2.morphologyEx(m,cv2.MORPH_CLOSE,K)
def G_of(x,G0):
    G=G0.copy(); G[:3,:3]=Rot.from_rotvec(x[:3]).as_matrix()@G0[:3,:3]; G[:3,3]=G0[:3,3]+x[3:]; return G
G0=np.load('hold_new.npy')
def cost(x):
    m=sil(G_of(x,G0)).astype(bool); r=REF.astype(bool)
    i=(m&r&VALID).sum(); u=((m|r)&VALID).sum()
    f=project(G_of(x,G0)[:3,:3]@LM['F']+G_of(x,G0)[:3,3])[0]
    return 1-i/u+3*np.linalg.norm(f-[0.545,0.532])
x=np.zeros(6); print('init',cost(x))
for it in range(3):
    r=minimize(cost,x,method='Powell',options={'xtol':1e-4,'ftol':1e-5,'maxfev':5000}); x=r.x; print(it,r.fun,np.round(x,3))
G=G_of(x,G0); np.save('hold_sil.npy',G); print(np.round(G,3))
im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/0741.jpg'),(RW*2,RH*2))
for M,col in ((sil(G0),(0,0,255)),(sil(G),(0,255,0))):
    c,_=cv2.findContours(cv2.resize(M,(RW*2,RH*2),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,c,-1,col,1)
cv2.polylines(im,[np.round(REFG*[RW*2,RH*2]).astype(np.int32)],True,(255,0,255),1)
cv2.imwrite('out/holdfit.png',im)
