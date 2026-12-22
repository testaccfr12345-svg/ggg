"""clipview.py out W gun:kind:t1,t2,..  [more] : pictures of the first draw (kind first, time from the draw) or the inspect (kind look, time from the button). add @A to the gun for the new hold"""
import sys,holdlab as H,view as V,suite
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
exec(open('h_final.py').read())
def go(a):
    g,kind,ts=a.split(':'); hold=g.endswith('@A'); g=g.replace('@A',''); ts=[float(x) for x in ts.split(',')]; o=PICK.get({'USPSD':'USP','GOLD':'DEAGLE'}.get(g,g),{}).get('A',{}) if hold else {}
    ev=[[0.1,'equip',suite.GUNS[g]['tool']]]+([[1.6,'inspect']] if kind=='look' else []); t0=1.6 if kind=='look' else .1
    d=H.run(g,'c'+kind+('A' if hold else '')+str(int(ts[0]*100)),o,ev,t0+max(ts)+.1); return [H.hud(V.render(d,min(d['frames'],key=lambda f:abs(f['t']-t0-t)),W,int(W*414/896)),'%s %.2f'%(g,t),False) for t in ts]
OUT,W=sys.argv[1],int(sys.argv[2])
if __name__=='__main__':
    with ThreadPoolExecutor(4) as ex: R=list(ex.map(go,sys.argv[3:]))
    n=max(len(r) for r in R); h=R[0][0].height; o=Image.new('RGB',(W*n,h*len(R)),(12,13,16))
    for j,r in enumerate(R):
        for i,im in enumerate(r): o.paste(im,(i*W,j*h))
    o.save(OUT); print(o.size)
