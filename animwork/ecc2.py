import cv2, numpy as np, json, sys
from ecc import load, mask_of
ref=int(sys.argv[1]); segs=json.loads(sys.argv[2]); outp=sys.argv[3]
T=load(ref); Tg=cv2.GaussianBlur(cv2.cvtColor(T,cv2.COLOR_BGR2GRAY),(5,5),0).astype(np.float32); M=mask_of(T)
out={}
for a,b,mid in segs:
    for rng in (range(mid,b), range(mid-1,a-1,-1)):
        W=np.eye(2,3,dtype=np.float32)
        if rng.start!=mid: W=np.array(out[str(mid)][0],np.float32)
        for n in rng:
            I=cv2.GaussianBlur(cv2.cvtColor(load(n),cv2.COLOR_BGR2GRAY),(5,5),0).astype(np.float32)
            try: cc,W=cv2.findTransformECC(Tg,I,W,cv2.MOTION_AFFINE,(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,300,1e-7),M,5)
            except cv2.error: cc=-1
            out[str(n)]=(W.tolist(),float(cc))
json.dump(out,open(outp,'w'))
