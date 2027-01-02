import cv2,numpy as np,sys
im=cv2.imread('ref/m4.png'); k=1.35016
a=np.array([1310,383])*k; b=np.array([1800,268])*k; 
p=np.array([[2010,318],[2240,262],[2505,198]],float)*k; d=np.polyfit(p[:,0],p[:,1],1); ang=np.degrees(np.arctan(d[0])); 
import math
print('barrel angle',ang)
ang=float(sys.argv[1]) if len(sys.argv)>1 else ang
c=(1690*k,392*k); M=cv2.getRotationMatrix2D(c,ang,1.0); M[0,2]+=300; M[1,2]+=420
R=cv2.warpAffine(im,M,(4100,2300),flags=cv2.INTER_AREA,borderValue=(255,255,255)); cv2.imwrite('ref/level.png',R); np.save('ref/M.npy',M)
q=(M@np.c_[p,np.ones(3)].T).T; print('bore y',q[:,1]); 
f=(M@np.array([1246*k,470*k,1])); print('receiver front x',f)
