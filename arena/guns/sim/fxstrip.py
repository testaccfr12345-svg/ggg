"""fxstrip.py out W gun:old|new[:seed] ... : one shot, frame by frame around the muzzle (0,1,2,3,5,8,14,24,40 frames), dusk light"""
import sys,os,json,subprocess,numpy as np,suite,fxview as F,view as V,kickcmp as K
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
F.NIGHT=np.array([.50,.52,.58]); FR=[0,1,2,3,5,8,14,24,40]
def data(k,which,ev=None,dur=3.2):
    d=os.path.abspath('../fx/before_wire') if which=='old' else suite.REPO+'/guns'; g=suite.GUNS[k]
    return K.run(k,d,ev or [[0.1,'equip',g['tool']],[1.8,'fire_down'],[1.83,'fire_up']],dur,'fs'+which,True)
def boxof(d,t0,W):
    # crop around the muzzle: where the first flash or smoke is
    e=[x for x in d['fx'] if not x.get('clear') and abs(x['t']-t0)<.03 and x['cf'][2]>-6]; c=np.array(e[0]['cf'][:3]); fr=min(d['frames'],key=lambda f:abs(f['t']-t0+.02)); cp,cr=F.cf(fr['cam']); q=(c-cp)@cr; f=.5/np.tan(np.radians(35)); x=.5+f*q[0]/-q[2]*414/896; y=.5-f*q[1]/-q[2]; return x,y
def row(a):
    p=a.split(':'); k,w=p[0],p[1]; seed=int(p[2]) if len(p)>2 else 1; d=data(k,w); t0=[l[0] for l in d['logs'] if l[1]=='remote' and l[2]=='shot'][0]; P=F.spawn(d,seed); x,y=boxof(d,t0,W); hw=.135 if k in('R870','DEAGLE') else .10; hh=hw*896/414*.86; Z=(x-hw,max(0,y-hh*1.12),x+hw,min(1,y+hh*.88)); I=[]
    for n in FR:
        fr=min(d['frames'],key=lambda f:abs(f['t']-t0-n/60)); im=F.frame(d,P,fr,int(W/(2*hw)),True,2,Z).resize((W,int(W*.86)),Image.LANCZOS); ImageDraw.Draw(im).text((4,2),('%s %s  '%(k,w) if n==0 else '')+'%d'%n,fill=(255,220,80),font=V.font(13)); I.append(im)
    return I
if __name__=='__main__':
    OUT,W=sys.argv[1],int(sys.argv[2])
    with ThreadPoolExecutor(3) as ex: R=list(ex.map(row,sys.argv[3:]))
    h=R[0][0].height; o=Image.new('RGB',((W+2)*len(FR),(h+2)*len(R)))
    for j,r in enumerate(R):
        for i,im in enumerate(r): o.paste(im,(i*(W+2),j*(h+2)))
    o.save(OUT); print(o.size)
