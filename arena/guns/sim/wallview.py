"""wallview.py OUT W GUN d1 d2 ... [fire] : the gun in front of a wall at these distances (studs from the eye), at rest"""
import sys,suite,kickcmp as K,view as V
from PIL import Image,ImageDraw
def run(g,ds,fire=False,dur=1.0):
    T=suite.GUNS[g]['tool']; ev=[[0.1,'equip',T]]; t=2.6; at=[]
    for d in ds:
        ev.append([t,'wall',d,.25]); 
        if fire: ev+=[[t+.75,'fire_down'],[t+.8,'fire_up']]
        at.append(t+(.86 if fire else .9)); t+=dur
    return K.run(g,suite.REPO+'/guns',ev,t+.1,'wv'+('f' if fire else ''),False),at
if __name__=='__main__':
    OUT,W,g=sys.argv[1],int(sys.argv[2]),sys.argv[3]; fire='fire' in sys.argv; ds=[float(x) for x in sys.argv[4:] if x!='fire']; H=int(W*414/896); o=None
    for j,k in enumerate(g.split(',')):
        d,at=run(k,ds,fire); print(k,[l[2][:200] for l in d['logs'] if l[1]=='error'][:2] or 'ok')
        if o is None: o=Image.new('RGB',((W+3)*len(ds),(H+3)*len(g.split(','))))
        for i,t in enumerate(at): im=V.render(d,V.at(d,t),W,H).convert('RGB'); ImageDraw.Draw(im).text((6,4),'%s wall %.1f'%(k,ds[i]),fill=(255,240,90),font=V.font(16),stroke_width=2,stroke_fill=(0,0,0)); o.paste(im,(i*(W+3),j*(H+3)))
    o.save(OUT); print(o.size)
