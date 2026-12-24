import numpy as np
from PIL import Image,ImageFilter
import paint as P
S='/tmp/claude-0/s/616169558719/scratchpad/cre/'
a=Image.open('screen_A.png').convert('RGB');W,H=a.size;y,x=np.mgrid[0:H,0:W].astype(np.float32)
n=P.noise(W,H,16,10,5,77);d=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y));v=d-6-n*34;al=np.clip(v/1.5+.5,0,1);c=np.asarray(a,np.float32);c=P.mix(c,[84,52,30],(1-P.ss(v,0,16))*.6)
Image.fromarray(np.dstack([np.clip(c,0,255),al*255]).astype(np.uint8)).save(S+'ui_A.png');Image.open('screen_B.png').save(S+'ui_B.png')
