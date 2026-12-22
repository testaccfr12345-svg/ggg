"""rlview.py out W : reloads in the new hold A (tactical and empty), a few moments each"""
import sys,holdlab as H,view as V,suite
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
exec(open('h_final.py').read()); OUT,W=sys.argv[1],int(sys.argv[2]); HOLD=sys.argv[3] if len(sys.argv)>3 else 'A'
def go(a):
    g,empty,ts=a; ev=[[0.1,'equip',suite.GUNS[g]['tool']]]; t0=2.0 if g!='R870' else 2.9
    if empty: ev+=[[1.2,'ammo',1],[1.3,'fire_down'],[1.33,'fire_up']]
    else: ev+=[[1.3,'fire_down'],[1.33,'fire_up']]
    ev+=[[t0,'reload']]; d=H.run(g,'rl%d%s'%(empty,HOLD),PICK[g].get('A' if HOLD=='SG' else HOLD,{}),ev,t0+max(ts)+.1); return [H.hud(V.render(d,min(d['frames'],key=lambda f:abs(f['t']-t0-t)),W,int(W*414/896)),'%s %.2f'%(g,t),False) for t in ts]
T=[('R870',0,(.2,.4,.55,.7,.85,1.0,1.3))] if HOLD=='SG' else [('AKM',0,(.25,.45,.7,1.2,1.5,1.7,2.1)),('USP',0,(.15,.3,.45,.6,.75,.9,1.05)),('DEAGLE',0,(.15,.3,.45,.6,.8,.95,1.1)),('R870',0,(.2,.4,.55,.7,.85,1.0,1.3)),('UZI',0,(.25,.45,.7,1.2,1.6,1.95,2.2))]
with ThreadPoolExecutor(4) as ex: R=list(ex.map(go,T))
h=R[0][0].height; n=len(R[0]); o=Image.new('RGB',(W*n,h*len(R)))
for j,r in enumerate(R):
    for i,im in enumerate(r): o.paste(im,(i*W,j*h))
o.save(OUT); print(o.size)
