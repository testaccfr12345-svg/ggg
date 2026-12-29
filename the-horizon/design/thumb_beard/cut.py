import numpy as np
from PIL import Image,ImageFilter
a=Image.open('lob/h-36s.png').convert('RGB');m=np.asarray(Image.open('lob/h-42s.png').convert('RGB')).astype(float)
r,g,b=m[...,0],m[...,1],m[...,2];s=r+g+b+1e-6
hair=np.clip(r/s*1.02,0,1);bg=np.clip(g/s*1.02,0,1)
al=1-bg
A=np.asarray(a).astype(float)
# despill green
lim=np.maximum(A[...,0],A[...,2]);A[...,1]=np.where((bg>.02)&(A[...,1]>lim),lim,A[...,1])
box=(400,150,2800,1500)
Image.fromarray(np.dstack([A,al*255]).astype('uint8'),'RGBA').crop(box).save('th2/man.png')
Image.fromarray((hair*255).astype('uint8')).crop(box).save('th2/hair.png')
print(Image.open('th2/man.png').size)
