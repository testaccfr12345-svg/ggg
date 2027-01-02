import cv2, numpy as np, json, sys
V='/tmp/claude-0/s/616169558719/scratchpad/vid3/fb/%04d.jpg'
def load(n):
    return cv2.imread(V%(n+1))
def mask_of(img):
    g=cv2.cvtColor(img,cv2.COLOR_BGR2GRAY)
    b,gc,r=[img[...,i].astype(int) for i in range(3)]
    m=((g<85)&(np.abs(b-r)<45)).astype(np.uint8)
    m[:30]=0; m[:, -70:]=0
    m=cv2.dilate(m,np.ones((7,7),np.uint8))
    return m
def track(ref, frames):
    T=load(ref); Tg=cv2.GaussianBlur(cv2.cvtColor(T,cv2.COLOR_BGR2GRAY),(5,5),0).astype(np.float32)
    M=mask_of(T)
    out={}
    for start_dir in (1,-1):
        W=np.eye(2,3,dtype=np.float32)
        seq=[n for n in frames if (n>=ref if start_dir==1 else n<ref)]
        if start_dir==-1: seq=seq[::-1]
        for n in seq:
            I=cv2.GaussianBlur(cv2.cvtColor(load(n),cv2.COLOR_BGR2GRAY),(5,5),0).astype(np.float32)
            try:
                cc,W=cv2.findTransformECC(Tg,I,W,cv2.MOTION_AFFINE,(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,200,1e-6),M,5)
            except cv2.error:
                cc=-1
            out[n]=(W.tolist(),float(cc))
    return out
if __name__=='__main__':
    ref=int(sys.argv[1]); a,b=int(sys.argv[2]),int(sys.argv[3])
    r=track(ref,list(range(a,b)))
    json.dump(r,open(sys.argv[4],'w'))
    for n in sorted(r):
        W,cc=r[n]; W=np.array(W)
        sc=np.sqrt(abs(np.linalg.det(W[:,:2]))); rot=np.degrees(np.arctan2(W[1,0],W[0,0]))
        print(n,'tx %.2f ty %.2f sc %.4f rot %.2f cc %.3f'%(W[0,2],W[1,2],sc,rot,cc))
