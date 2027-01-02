"""film_v2.py : the film with the times of cutscene.md chapter 0 (125.35 s, 29 shots), same names as film2.py, so pack / table / bake_test / sheet run on it.
Every old shot function stays as it is and is asked for its OLD second; camera keys, words and the lamp get the new times. NOT in here: new pictures of S03 S05 S09 S13 S16 S22, the straight chests."""
import sys, film2 as F; from film2 import *
from v2times import NEW,A,LEN,M
OLDCAM,OLDSH,OLDSUB=dict(F.CAM),dict(F.SH),list(F.SUB)
def back(n): # new second of a shot -> its old second
    if n=='S02': return lambda t: t if t<1.38 else t+1.5
    if n=='S04': return lambda t: t+.4
    if n=='S13': return lambda t: t+.8
    if n=='S16': return lambda t: t if t<2.5 else t+.5
    if n=='S24': return lambda t: t if t<2.2 else t+.4
    K={'S26':((0,0),(1.6,1.4),(3.0,2.5),(5.5,4.5)),'S28':((0,0),(.6,.5),(2.9,2.5),(4.4,3.9),(6.2,5.6),(7.5,6.8)),'S29':((0,0),(.5,.2),(1.3,.9),(2.3,1.6),(3.1,1.7),(3.7,2.1),(4.3,2.7),(5.0,3.2)),'S30':((0,0),(1.6,.9),(4.94,4.24),(5.02,4.32),(5.2,4.5),(5.5,4.8))}.get(n)
    return (lambda t: float(np.interp(t,[b for a,b in K],[a for a,b in K]))) if K else (lambda t: t)
BACK={n:back(n) for n,_ in NEW}
def oldcam(n,t): # camera of the old film without hand noise
    d,K,g=OLDCAM[n]; i=max([k for k in range(len(K)) if K[k][0]<=t+1e-6] or [0])
    if i>=len(K)-1: a=K[-1]; return a[1],a[2],a[3]
    a,b=K[i],K[i+1]; u=(t-a[0])/(b[0]-a[0]); u=u if len(K)==2 else u*u*(3-2*u); return tuple(L3(a[1],b[1],u)),tuple(L3(a[2],b[2],u)),a[3]*(1-u)+b[3]*u
CAM={}
for n,l in NEW:
    K=[]
    for k in OLDCAM[n][1]:
        t=M[n](k[0]) if n!='S13' else max(0,k[0]-.8)
        if t is not None and t<l-1e-6: K.append((round(t,3),)+tuple(k[1:]))
    if not K or K[0][0]>0: K.insert(0,(0.,)+oldcam(n,BACK[n](0)))
    if n!='S01': K.append((l,)+oldcam(n,BACK[n](l)))
    CAM[n]=(l,K,OLDCAM[n][2])
ORDER=list(CAM); START=dict(A); TOTAL=125.35
F.CAM,F.ORDER,F.START,F.TOTAL=CAM,ORDER,START,TOTAL
camat=F.camat_new=F.camat # (shot, new second)
F.camat=lambda n,t: camat(n,M[n](min(t,OLDCAM[n][0])) if M[n](min(t,OLDCAM[n][0])) is not None else 0) # the old functions ask with their old second
_sw=F.swing; NOW=['S01',0.]
F.swing=lambda t,a=15: _sw(START[NOW[0]]+NOW[1]-START['S12']-1.0,a) # the lamp hangs on the film clock
def shot_(n):
    def f(t): NOW[:]=[n,t]; return OLDSH[n](BACK[n](t))
    return f
SH={n:shot_(n) for n in ORDER}; F.SH=SH
D_=lambda n,a,b,w,x:(n,a,b,w,x)
SUB=[(1.0,2.4,'MARCO','Light.'),D_('S02',4.0,6.2,'MARCO','Hold it still.'),D_('S05',1.2,3.6,'MARCO','Lights off, little brother.'),D_('S08',1.0,3.4,'',"It's Friday, Marco."),D_('S09',.6,3.2,'MARCO','I know what day it is.'),D_('S10',1.6,3.9,'MARCO','No more Fridays.'),D_('S11',2.6,4.0,'','Old building.'),D_('S11',4.4,5.9,'','Old wires.'),D_('S16',2.7,4.5,'MARCO','Get us some food.'),D_('S16',5.4,7.0,'MARCO','Take your time.'),D_('S24',3.3,4.9,'~','Hold it still.'),D_('S26',.5,3.2,'#','THREE FRIDAYS LATER')]
F.SUB=SUB; frame=F.frame; at=F.at; subs=F.subs
if __name__=='__main__':
    if sys.argv[1]=='table': [print(n,START[n],CAM[n][0],len(CAM[n][1]),'keys') for n in ORDER]
    if sys.argv[1]=='sheet':
        J=[a.split('@') for a in sys.argv[3:]]; W,H=440,200; k=3; o=Image.new('RGB',((W+4)*k,(H+4)*((len(J)+k-1)//k)),(60,60,60))
        for i,j in enumerate(J): im=frame(j[0],float(j[1]),660,300).resize((W,H),Image.LANCZOS); ImageDraw.Draw(im).text((5,1),' '.join(j),fill=(255,220,80),font=F.F2); o.paste(im,((i%k)*(W+4),(i//k)*(H+4)))
        o.save(sys.argv[2])
