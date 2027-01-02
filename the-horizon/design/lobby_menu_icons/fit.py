import sys
from PIL import Image
import numpy as np
T=sys.argv[1]
for k in('dna_A','dna_B','dna_C','person'):
    a=Image.open(f'{T}/raw_{k}.png').split()[3];b=a.getbbox();a=a.crop(b);w,h=a.size;s=472/max(w,h)
    a=a.resize((round(w*s),round(h*s)),Image.LANCZOS);o=Image.new('L',(512,512),0);o.paste(a,((512-a.width)//2,(512-a.height)//2))
    r=np.full((512,512,4),255,'u1');r[...,3]=np.asarray(o);Image.fromarray(r).save(f'{k}.png');print(k,a.size)
