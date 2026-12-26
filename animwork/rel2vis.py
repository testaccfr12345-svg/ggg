import numpy as np, cv2, sys
from silpose import sil
from armtrack import rast, FACE, AW_, AD_, L, img, RW, RH
from geom import project
D=np.load(sys.argv[1] if len(sys.argv)>1 else 'reload2_np.npy',allow_pickle=True).item()
fr=list(D['fr'])
def box(M,size): return (FACE*size)@M[:3,:3].T+M[:3,3]
ims=[]
for f in range(572,742,6):
    i=fr.index(f); im=cv2.resize(img(f),(RW*2,RH*2))
    def dc(m,c):
        cs,_=cv2.findContours(cv2.resize(m.astype(np.uint8),(RW*2,RH*2),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,cs,-1,c,2)
    dc(sil(D['G'][i]),(0,255,0))
    A=D['ARM'][f]
    if A is not None: dc(rast(box(A,np.array([AW_,L,AD_])*D.get('K',1))),(0,255,255))
    dc(rast(box(D['MAG'][f],[0.069,0.55,0.44])),(255,0,255))
    a=D['ARM'][f]; mg=D['MAG'][f]
    cv2.putText(im,'%d %.2f %.2f'%(f,-(a[2,3] if a is not None else 0),-mg[2,3]),(5,40),0,0.8,(0,0,255),2)
    ims.append(cv2.resize(im,(400,225)))
while len(ims)%5: ims.append(np.zeros_like(ims[0]))
cv2.imwrite('out/rel2vis.jpg',np.vstack([np.hstack(ims[i:i+5]) for i in range(0,len(ims),5)]))
