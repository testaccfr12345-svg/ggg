import numpy as np, cv2
from scipy.spatial.transform import Rotation as Rot, Slerp
from silpose import sil
from armfit import FACE, project
D=np.load('reload_np.npy',allow_pickle=True).item()
C0A=np.load('arm_new.npy',allow_pickle=True).item()['C0']
s=0.702; AS=[0.495*s,3.072*s,0.514*s]; MS=[0.069,0.55,0.44]
def lerpM(A,B,t):
    R=Slerp([0,1],Rot.from_matrix([A[:3,:3],B[:3,:3]]))(t).as_matrix(); M=np.eye(4); M[:3,:3]=R; M[:3,3]=A[:3,3]*(1-t)+B[:3,3]*t; return M
def box(A,S,im,col,W,H):
    p=(FACE*S)@A[:3,:3].T+A[:3,3]; p=p[p[:,2]<-0.1]
    if len(p)>2:
        h=cv2.convexHull((project(p)*[W,H]).astype(np.float32)); cv2.polylines(im,[np.round(h).astype(np.int32)],True,col,1)
tiles=[]
for i,f in enumerate(D['fr']):
    if (f-566)%6: continue
    W,H=320,180; im=cv2.resize(cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/vid3/fh/%04d.jpg'%(f+1)),(W,H))
    G=D['G'][i]; c,_=cv2.findContours(sil(G).astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,c,-1,(0,255,0),1)
    arm=lerpM(G@C0A,D['ARM'][i],D['AW'][i]); box(arm,AS,im,(0,0,255),W,H); box(D['MAG'][i],MS,im,(255,255,0),W,H)
    cv2.putText(im,str(f),(3,12),0,0.4,(0,255,255),1); tiles.append(im)
while len(tiles)%6: tiles.append(np.zeros_like(tiles[0]))
cv2.imwrite('out/reload_vis.jpg',np.vstack([np.hstack(tiles[k:k+6]) for k in range(0,len(tiles),6)]))
