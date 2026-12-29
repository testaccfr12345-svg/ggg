import sys,glob,re,os
import numpy as np
from PIL import Image
D=sys.argv[1]; fs=sorted((f for f in glob.glob(D+'/**/*.png',recursive=True) if re.search(r'\d\.\d+s?\.png$|\d+\.png$',f)),key=lambda f:float(re.search(r'(\d+\.?\d*)s?\.png$',f)[1]))
a=[np.asarray(Image.open(f).convert('L').resize((160,74)),float) for f in fs]
d=np.array([np.abs(a[i]-a[i-1]).mean() for i in range(1,len(a))])
# a jump = this step is far bigger than the steps around it
out=[]
for i in range(len(d)):
    w=np.r_[d[max(0,i-6):i],d[i+1:i+7]]; m=np.median(w)
    if d[i]>2.5 and d[i]>4*m+1: out.append((i+1,round(d[i],1),round(m,2)))
frozen=int((d<0.001).sum())
print(len(fs),'frames, identical to the one before:',frozen,'jumps:',len(out))
for i,x,m in out[:20]: print(os.path.basename(fs[i]),x,'around it',m)
if out:
    im=[Image.open(fs[j]).convert('RGB').resize((520,240)) for i,_,_ in out[:4] for j in (i-1,i)]
    s=Image.new('RGB',(1040,240*((len(im)+1)//2)))
    for k,x in enumerate(im): s.paste(x,(k%2*520,k//2*240))
    s.save(os.path.dirname(os.path.abspath(__file__))+'/jumps.jpg',quality=85)
