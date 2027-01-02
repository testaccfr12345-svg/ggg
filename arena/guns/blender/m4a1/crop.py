"""crop.py out y0 y1 z0 z1 zoom : region in mm (y forward positive from receiver front, z up from bore) with grid"""
import cv2,sys,numpy as np
X0,Z0=[float(v) for v in open('/tmp/claude-0/s/616169558719/scratchpad/m4/ref/origin.txt').read().split()]; S=.2222
o=sys.argv[1]; a,b,c,d,zm=map(float,sys.argv[2:7]); R=cv2.imread('/tmp/claude-0/s/616169558719/scratchpad/m4/ref/level.png')
x0,x1=int(X0+a/S),int(X0+b/S); y0,y1=int(Z0-d/S),int(Z0-c/S); I=R[max(0,y0):y1,max(0,x0):x1]; I=cv2.resize(I,None,fx=zm,fy=zm,interpolation=cv2.INTER_CUBIC); I=cv2.convertScaleAbs(I,alpha=1.35,beta=22); T=I.copy()
stp=5 if (b-a)<=130 else 10
for v in np.arange(np.ceil(a/stp)*stp,b+.1,stp):
    x=int((X0+v/S-max(0,x0))*zm); big=abs(v%(stp*2))<1e-6; cv2.line(T,(x,0),(x,I.shape[0]),(0,0,255) if big else (255,140,0),1); 
    if big: cv2.putText(T,'%g'%v,(x+2,14),0,.45,(0,0,200),1)
for v in np.arange(np.ceil(c/stp)*stp,d+.1,stp):
    y=int((Z0-v/S-max(0,y0))*zm); big=abs(v%(stp*2))<1e-6; cv2.line(T,(0,y),(I.shape[1],y),(0,0,255) if big else (255,140,0),1)
    if big: cv2.putText(T,'%g'%v,(2,y-2),0,.45,(0,0,200),1)
cv2.imwrite(o,cv2.addWeighted(I,.62,T,.38,0),[1,92]); print(I.shape)
