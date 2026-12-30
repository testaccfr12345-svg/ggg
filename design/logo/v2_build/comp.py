import cv2,numpy as np
o=cv2.imread('old.png').astype('f4')/255;N=1024
S=cv2.imread('S.png',-1).astype('f4')/255;a=S[...,3:];pm=np.dstack([S[...,:3]*a,a]);pm=cv2.resize(pm,(N,N),interpolation=cv2.INTER_AREA);al=pm[...,3:]
B=cv2.imread('B.png',-1).astype('f4')/65535;C=cv2.imread('C.png',-1).astype('f4')/65535
R=np.clip(cv2.GaussianBlur(B.mean(2),(0,0),.8)/np.maximum(cv2.GaussianBlur(C.mean(2),(0,0),.8),1e-4),0,1)
yy,xx=np.mgrid[0:N,0:N].astype('f4')
def zone(pts,f):
    m=np.zeros((N,N),'f4');cv2.fillPoly(m,[np.array(pts,'i4')],1.);return np.clip(cv2.GaussianBlur(m,(0,0),f)*2-.5,0,1)[...,None]
# clean wall patch from the right side, brightness matched
Z=zone([(508,-30),(600,-30),(600,70),(612,130),(634,185),(637,250),(614,290),(607,330),(607,450),(486,450),(485,352),(457,340),(457,298),(472,268),(484,195),(500,60)],3)
sh=np.float32([[1,0,-190],[0,1,0]]);src=cv2.warpAffine(o,sh,(N,N),borderMode=cv2.BORDER_REFLECT)
def low(im,m):
    w=(1-m)[...,0]*(im.mean(2)>.05);k=lambda q:cv2.GaussianBlur(q,(0,0),45);return np.dstack([k(im[...,i]*w)/np.maximum(k(w),1e-3) for i in range(3)])
g=np.clip(low(o,Z)/np.maximum(low(src,np.zeros_like(Z)),1e-3),.6,1.6);plate=o*(1-Z)+np.clip(src*g,0,1)*Z
cv2.imwrite('plate0.png',plate*255)
# leftovers of the old shaft next to the new one
E0=494.
mx=cv2.remap(plate,np.where(xx>E0,2*E0-xx,xx),yy,cv2.INTER_LINEAR)
lf=(np.clip((xx-E0+3)/3,0,1)*np.clip((516-xx)/4,0,1)*np.clip((yy-446)/6,0,1))[...,None];plate=plate*(1-lf)+mx*lf
E1=np.interp(yy[:,0],[0,556,566,745,752,892,900,1023],[566,566,554,552,554,554,550,546])[:,None]
rf=(np.clip((E1-xx)/3,0,1)*np.clip((xx-520)/4,0,1)*np.clip((yy-440)/6,0,1))[...,None];plate=plate*(1-rf)+np.array([.004,.006,.012],'f4')*rf
lin=lambda x:np.where(x<.04045,x/12.92,((x+.055)/1.055)**2.4);enc=lambda x:np.where(x<.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055)
r=np.clip((R-.06)/.94,0,1)**1.25;r=.012+.988*r
k=np.clip((yy-450)/12,0,1);k=k*k*(3-2*k);r=r*(1-k)+k
out=enc(lin(np.clip(plate,0,1))*r[...,None])*(1-al)+pm[...,:3]
z=np.clip(out,0,1)*255;cv2.imwrite('zoom.png',np.hstack([cv2.resize(z[y:y+342,430:690],(780,1026),interpolation=cv2.INTER_CUBIC) for y in(0,341,682)]))
cv2.imwrite('new.png',np.clip(out,0,1)*255);cv2.imwrite('R.png',R*255)
cv2.imwrite('chk.png',np.hstack([cv2.resize(cv2.imread(f),(640,640),interpolation=cv2.INTER_AREA) for f in('plate0.png','R.png')]))
