"""fxburst.py out W gun:old|new ... : one second of full auto (or quick taps), then quiet: does the smoke pile up, what does the barrel do after"""
import sys,numpy as np,suite,fxview as F,view as V,fxstrip as S
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
F.NIGHT=np.array([.50,.52,.58]); TS=[0,.1,.2,.4,.7,.95,1.1,1.3,1.5,1.8,2.2,2.7]
def row(a):
    k,w=a.split(':'); g=suite.GUNS[k]; ev=[[0.1,'equip',g['tool']]]
    if k in('AKM','UZI'): ev+=[[1.8,'fire_down'],[2.8,'fire_up']]
    else:
        n,gap=(1,1) if k=='R870' else (3,.45) if k=='DEAGLE' else (5,.22)
        for i in range(n): ev+=[[1.8+i*gap,'fire_down'],[1.83+i*gap,'fire_up']]
    d=S.data(k,w,ev,4.9); t0=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot'][0]; P=F.spawn(d,3); x,y=S.boxof(d,t0,W); hw=.13; hh=hw*896/414*.80; Z=(x-hw,max(0,y-hh*1.15),x+hw,min(1,y+hh*.85)); I=[]
    alive=[sum(1 for p in P if p['t']<=f['t']<p['end'] and p['e']['tex'].endswith('115713613702198')) for f in d['frames']]
    for t in TS:
        fr=min(d['frames'],key=lambda f:abs(f['t']-t0-t)); im=F.frame(d,P,fr,int(W/(2*hw)),True,2,Z).resize((W,int(W*.80)),Image.LANCZOS); ImageDraw.Draw(im).text((3,2),('%s %s '%(k,w) if t==0 else '')+'%.1f'%t,fill=(255,220,80),font=V.font(12)); I.append(im)
    return I,'%s %s: most smoke sprites at once %d'%(k,w,max(alive))
if __name__=='__main__':
    OUT,W=sys.argv[1],int(sys.argv[2])
    with ThreadPoolExecutor(3) as ex: R=list(ex.map(row,sys.argv[3:]))
    h=R[0][0][0].height; o=Image.new('RGB',((W+2)*len(TS),(h+2)*len(R)))
    for j,(r,t) in enumerate(R):
        print(t)
        for i,im in enumerate(r): o.paste(im,(i*(W+2),j*(h+2)))
    o.save(OUT); print(o.size)
