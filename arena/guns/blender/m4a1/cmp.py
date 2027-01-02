"""photo and model at the same scale, one under the other"""
import cv2,numpy as np,sys
X0,Z0=[float(v) for v in open('ref/origin.txt').read().split()]; S=.2222; R=cv2.imread('ref/level.png'); a,b,c,d=-390,410,-200,120
I=R[int(Z0-d/S):int(Z0-c/S),int(X0+a/S):int(X0+b/S)]; I=cv2.resize(I,(1600,640),interpolation=cv2.INTER_AREA)
m=cv2.imread('s_cmp.png',cv2.IMREAD_UNCHANGED); al=m[...,3:]/255.; M=(m[...,:3]*al+255*(1-al)).astype(np.uint8); M=np.clip(M.astype(float)*1.5+14,0,255).astype(np.uint8)
W=np.full((1290,1600,3),255,np.uint8); W[:640]=I; W[650:]=M; 
for x in range(0,1600,80): cv2.line(W,(x,0),(x,1290),(225,205,170),1)
cv2.imwrite('cmp.jpg',W,[1,92])
