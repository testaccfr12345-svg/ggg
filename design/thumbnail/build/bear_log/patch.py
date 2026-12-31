import numpy as np,sys
from PIL import Image
from scipy.ndimage import gaussian_filter as gf
D='/tmp/claude-0/s/349205597810/scratchpad/tn/'
base,new,out,x0,y0=sys.argv[1:4]+[int(q) for q in sys.argv[4:6]]
a=np.asarray(Image.open(D+base).convert('RGB')).astype('f4').copy();h=np.asarray(Image.open(D+new).convert('RGB')).astype('f4');H,W=h.shape[:2];ed=np.zeros((H,W),bool);ed[:22]=ed[-22:]=True;ed[:,:22]=ed[:,-22:]=True
e,x,y=min(((np.abs(a[y:y+H,x:x+W]-h)[ed].mean(),x,y) for x in range(x0-5,x0+6) for y in range(y0-5,y0+6)));print('fits at',x,y,'edge difference %.2f of 255'%e)
m=np.zeros((H,W),'f4');m[14:-14,14:-14]=1;m=gf(m,5)[...,None];a[y:y+H,x:x+W]=a[y:y+H,x:x+W]*(1-m)+h*m;Image.fromarray(np.clip(a+.5,0,255).astype('u1')).save(D+out)
