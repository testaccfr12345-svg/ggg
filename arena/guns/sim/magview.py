"""magview.py out W crop gun:hold:t1,... : close look at the reload start"""
import sys,holdlab as H,view as V,suite
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
exec(open('h_final.py').read()); OUT,W=sys.argv[1],int(sys.argv[2]); C=[float(x) for x in sys.argv[3].split(',')]
def go(a):
    g,h,ts=a.split(':'); ts=[float(x) for x in ts.split(',')]; d=H.run(g,'mv'+h+str(int(ts[0]*100)),PICK.get(g,{}).get(h,{}),[[0.1,'equip',suite.GUNS[g]['tool']],[1.6,'fire_down'],[1.63,'fire_up'],[2.5,'reload']],2.5+max(ts)+.1); r=[]
    for t in ts:
        w=int(W/(C[2]-C[0])); f=min(d['frames'],key=lambda f:abs(f['t']-2.5-t)); im=V.render(d,f,w,int(w*414/896)).convert('RGB'); im=im.crop((int(C[0]*im.width),int(C[1]*im.height),int(C[0]*im.width)+W,int(C[3]*im.height))); ImageDraw.Draw(im).text((5,4),'%s %.2f'%(g,t),fill=(255,220,80),font=V.font(14)); r.append(im)
    return r
with ThreadPoolExecutor(4) as ex: R=list(ex.map(go,sys.argv[4:]))
h=R[0][0].height; n=max(map(len,R)); o=Image.new('RGB',((W+3)*n,(h+3)*len(R)))
for j,r in enumerate(R):
    for i,im in enumerate(r): o.paste(im,(i*(W+3),j*(h+3)))
o.save(OUT); print(o.size)
