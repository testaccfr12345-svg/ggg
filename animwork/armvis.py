import numpy as np, cv2, sys
from armtrack import *
def vis(n,x,fc,out=None,G=None):
    im=cv2.resize(img(n),(RW*2,RH*2)); cream,dark=masks(n)
    ov=im.copy(); ov[cv2.resize(cream.astype(np.uint8),(RW*2,RH*2),interpolation=cv2.INTER_NEAREST)>0]=(255,0,255); im=cv2.addWeighted(im,0.6,ov,0.4,0)
    if x is not None:
        mc,mb,ma,_,_=render(x,fc)
        for m,c in ((ma,(0,255,255)),(mc,(0,255,0)),(mb,(0,0,255))):
            cs,_=cv2.findContours(cv2.resize(m.astype(np.uint8),(RW*2,RH*2),interpolation=cv2.INTER_NEAREST),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(im,cs,-1,c,1)
    cv2.putText(im,str(n),(5,40),0,0.8,(0,0,255),2)
    if out: cv2.imwrite(out,im)
    return im
