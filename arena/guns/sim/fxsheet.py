"""fxsheet.py out W mode:gun,gun  t1,t2,..  : zoomed rows, one per gun"""
import sys, fxview as F, suite, view as V
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
out,W=sys.argv[1],int(sys.argv[2]); ts=[float(x) for x in sys.argv[4].split(',')]; rows=[(m,g) for part in sys.argv[3].split('/') for m in [part.split(':')[0]] for g in part.split(':')[1].split(',')]; Z=tuple(float(x) for x in sys.argv[5].split(',')) if len(sys.argv)>5 else (0.30,0.20,0.90,1.0); seed=int(sys.argv[6]) if len(sys.argv)>6 else 1
R={}
for g in dict.fromkeys(g for _,g in rows): d=F.run(g,[[0.3,'equip',suite.GUNS[g]['tool']],[1.3,'fire_down'],[1.33,'fire_up']],1.5+max(ts)); R[g]=(d,[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot'][0],F.spawn(d,seed))
def cell(a):
    m,g,t=a; d,s,P=R[g]; fr=min(d['frames'],key=lambda f:abs(f['t']-s-t)); im=F.frame(d,P,fr,int(W/(Z[2]-Z[0])),m=='night',2,Z); ImageDraw.Draw(im).text((6,4),('%s  '%g if t==ts[0] else '')+'%.2f s'%(fr['t']-s),fill=(255,220,80),font=V.font(max(13,W//24))); return im
with ThreadPoolExecutor(4) as ex: C=list(ex.map(cell,[(m,g,t) for m,g in rows for t in ts]))
h=C[0].height; o=Image.new('RGB',(W*len(ts),h*len(rows)))
for i,im in enumerate(C): o.paste(im.resize((W,h)),((i%len(ts))*W,(i//len(ts))*h))
o.save(out); print(o.size)
