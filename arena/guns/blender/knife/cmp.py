import cv2,numpy as np
I=cv2.imread('ref/OKC-3S_bayonet_Ontario.jpg'); s=.0837; X0,Y0=3415.2,1466.7; w,h=1600,560; k=360/1600
M=np.float32([[s/k,0,w/2+(-X0*s+104)/k],[0,s/k,h/2-Y0*s/k]]); I=cv2.warpAffine(I,M,(w,h),flags=cv2.INTER_AREA,borderValue=(255,255,255))
m=cv2.imread('s_cmp.png',cv2.IMREAD_UNCHANGED); al=m[...,3:]/255.; Q=np.clip((m[...,:3]*al*1.15+255*(1-al)),0,255).astype(np.uint8)
W=np.full((1130,1600,3),255,np.uint8); W[:560]=I; W[570:]=Q
for x in range(0,1600,100): cv2.line(W,(x,0),(x,1130),(225,205,170),1)
cv2.imwrite('cmp.jpg',W,[1,92])
