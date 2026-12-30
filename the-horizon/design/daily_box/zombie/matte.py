import sys,numpy as np
from PIL import Image
def cut(d):
    b,w=[np.asarray(Image.open(f'{d}/f-{t}s.png').convert('RGB')).astype(float) for t in (5,8)]
    g=(w-b)[5:25,5:25].mean(); print('bg',g); a=np.clip(1-(w-b).mean(2)/g,0,1); a[a>.93]=1; a[a<.03]=0; c=np.where(a[...,None]>0,b/np.maximum(a[...,None],.03),0)
    return Image.fromarray(np.dstack([np.clip(c,0,255),a*255]).astype(np.uint8),'RGBA')
if __name__=='__main__':
    i=cut(sys.argv[1]); print(i.getchannel('A').getbbox()); i=i.crop(i.getchannel('A').getbbox()); i.save(sys.argv[1]+'_cut.png')
    o=Image.new('RGBA',i.size,(47,56,50,255)); o.alpha_composite(i); o.convert('RGB').save(sys.argv[1]+'_v.png')
