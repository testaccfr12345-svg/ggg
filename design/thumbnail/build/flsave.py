import numpy as np,sys
from flout import lay,col
from PIL import Image
n=sys.argv[1]
T,fu=np.load(f'fire/hi_{n}.npy').astype('f4');L=[lay(T,fu,7,1.35,half=h) for h in(0,1)]
for h,(E,H) in enumerate(L):
    c=col(E,H,2.3);c=1-np.exp(-c*.55);a=(np.clip(c,0,1)**(1/2.2)*255).astype('u1');Image.fromarray(a).save(f'fire/lay{h}.png');print(a.shape)
