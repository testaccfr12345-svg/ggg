import sys
from PIL import Image,ImageFilter
import numpy as np
P='/tmp/claude-0/s/349205597810/scratchpad/';bg,tt,out,wd,cx,ty=sys.argv[1:7];a=Image.open(P+bg).convert('RGBA');W,H=a.size;t=Image.open(P+tt).convert('RGBA');t=t.crop(t.getbbox());w=int(W*float(wd));t=t.resize((w,int(t.height*w/t.width)),Image.LANCZOS);x=int(W*float(cx)-w/2);y=int(H*float(ty))
q=np.asarray(t).astype('f4');l=q[...,:3].mean(-1,keepdims=True);q[...,:3]=np.clip(l+(q[...,:3]-l)*1.18,0,255);q[...,:3]=np.clip((q[...,:3]/255-.5)*1.14+.5,0,1)*255;t=Image.fromarray(q.astype('u1'),'RGBA')
s=Image.new('RGBA',a.size,(0,0,0,0));k=Image.new('RGBA',t.size,(6,24,48,255));k.putalpha(t.getchannel('A').point(lambda z:int(z*.55)));s.paste(k,(x+int(W*.003),y+int(W*.006)),k);s=s.filter(ImageFilter.GaussianBlur(W*.006));a=Image.alpha_composite(a,s);a.alpha_composite(t,(x,y));a.convert('RGB').save(P+out);print('title box',x/W,y/H,(x+w)/W,(y+t.height)/H)
