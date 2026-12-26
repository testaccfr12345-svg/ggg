import sys,json,subprocess; sys.path.insert(0,'../wall/src')
import OpenEXR,numpy as np,cv2,os
from tone import film,WARM,COLD
from PIL import Image,ImageDraw,ImageFont
cv2.setNumThreads(1); part,parts=int(sys.argv[1]),int(sys.argv[2]); W,H,F=1092,504,30; LW,LH=1200,555; info=json.load(open('lay/info.json')); rng=np.random.default_rng(4); e=lambda x: np.clip(x,0,1)
def load(p):
    if not os.path.exists(p): return None
    f=OpenEXR.File(p).parts[0].channels; k=[x for x in f][0]; x=f[k].pixels if f[k].pixels.ndim==3 else np.stack([f[c].pixels for c in 'RGBA'],-1); return x.astype('f4')
class Spr:
    def __init__(s,i,p):
        a=load('lay/fire_%d_%s.exr'%(i,p)); s.ok=a is not None
        if not s.ok: return
        g=load('lay/gold_%d_%s.exr'%(i,p)); al=a[...,3]; ys,xs=np.nonzero(al>.01); s.x0,s.x1,s.y0,s.y1=max(0,xs.min()-3),min(LW,xs.max()+4),max(0,ys.min()-3),min(LH,ys.max()+4); q=(slice(s.y0,s.y1),slice(s.x0,s.x1)); s.f,s.g,s.a=a[q][...,:3],(g if g is not None else a*0)[q][...,:3],al[q]
MEN=[{p:Spr(i,p) for p in('body','arm','stick')} for i in range(5)]; PIV=[(x*LW,(1-y)*LH) for x,y in info['pivot']]
P=dict(np.load('../quick/plates.npz')); w,h=1180,547; cx,cy=int(P['cx']),int(P['cy']); mask=P['mask']
Y,X=np.mgrid[0:h,0:w].astype('f4'); s=w/1840
C=[(q['x']*s+w/2,q['y']*s+h/2) for q in json.load(open('../wall/tmp/place.json'))] if os.path.exists('../wall/tmp/place.json') else [(q['x'],q['y']) for q in []]
d=np.full((h,w),1e9,'f4'); rt=np.zeros((h,w),'f4')
for a,b in C:
    q=np.hypot(X-a,Y-b); t=np.hypot(a-cx,(b-cy)*1.25)/w*1.75+rng.uniform(-.02,.28); k=q<d; d[k]=q[k]; rt[k]=max(.05,t)
rt=cv2.GaussianBlur(rt,(0,0),2.5); yy=np.nonzero(mask.max(1)>.5)[0]; top,bot=yy.min(),np.nonzero(mask[:,cx-40:cx+40].max(1)>.5)[0].max(); path=np.clip((bot-Y)/(bot-top)+.035*np.sin(X/9)+.02*np.sin(X/4+1),0,1.1)
fl=np.exp(-(((X-w/2)/(w*.40))**2)-(((Y-h*.78)/(h*.62))**2))[...,None].astype('f4'); md=e(cv2.dilate(mask,np.ones((5,5)))*1.2)
fx=np.asarray(Image.open('../fx/fx_c.png').convert('RGBA')).astype('f4')/255; fa=np.asarray(Image.open('../fx/fx_a.png').convert('RGBA')).astype('f4')/255; R=json.load(open('../fx/tmp/rects.json')); FL=[fx[y:y+hh,x:x+ww] for x,y,ww,hh in R['flame']]
print([ (k,len(v)) for k,v in R.items() if isinstance(v,list)][:12]) if part==0 else None
SK=[k for k in R if 'spark' in k or 'strike' in k or 'burst' in k]
def paste(dst,src,x,y,sc,al=1.,rot=0,gain=1.):
    hh,ww=src.shape[:2]; M=cv2.getRotationMatrix2D((ww/2,hh/2),rot,sc); M[0,2]+=x-ww/2; M[1,2]+=y-hh/2; q=cv2.warpAffine(src,M,(W,H),flags=cv2.INTER_LINEAR); a=q[...,3:]*al; return dst*(1-a)+q[...,:3]*gain*a
HIT=5.45; ST=[(2.90,.55,True),(3.50,.9,False),(4.00,.95,False),(4.40,1.0,False),(4.70,1.0,False),(4.92,1.05,False),(HIT,1.6,False)]; FILL=[0,.04,.22,.42,.62,.80,.93,1.12]
def lift(i,t):
    """how high the stick of man i is (0..1), and his dip after the blow"""
    o=[0,.012,-.008,.018,.006][i] if i else -.006; t=t-o; u=0; dip=0
    for k,(ts,pw,solo) in enumerate(ST):
        if solo and i: continue
        prev=ST[k-1][0] if k else -9; gap=ts-max(prev,-9); up=min(.30,gap*.62); hold=.03 if k<6 else .36; hh=(.75 if gap<.35 else 1.)*(1.25 if k==6 else 1)
        a=ts-up-hold-.05
        if a<=t<ts-.05: u=max(u,hh*(1-(1-e((t-a)/up))**2.4)) 
        elif ts-.05<=t<ts: u=max(u,hh*(1-((t-ts+.05)/.05)**2))
        if t>=ts: dip=max(dip,pw*np.exp(-(t-ts)/.10)*e((t-ts)/.02))
    return u,dip
ft=ImageFont.truetype('../PatrickHand-Regular.ttf',66); fn=ImageFont.truetype('../PatrickHand-Regular.ttf',58); wd='LEGENDARY'; tw=sum(ft.getlength(q)+9 for q in wd); LET=[]; x=(W-tw)/2
for q in wd:
    I=Image.new('L',(W,H),0); ImageDraw.Draw(I).text((x,352),q,font=ft,fill=255); LET.append(np.asarray(I,'f4')/255); x+=ft.getlength(q)+9
I=Image.new('L',(W,H),0); ImageDraw.Draw(I).text((W/2,452),'Primal Cry',font=fn,fill=255,anchor='mm'); NM=np.asarray(I,'f4')/255; NS=e(cv2.GaussianBlur(NM,(0,0),4)*1.8)
tex=(.86+.22*cv2.resize(rng.random((30,64)).astype('f4'),(W,H),interpolation=cv2.INTER_CUBIC))[...,None]; nz=[rng.normal(0,.011,(H,W,1)).astype('f4') for _ in range(5)]
ds=lambda a,q: cv2.resize(cv2.GaussianBlur(cv2.resize(a,(a.shape[1]//4,a.shape[0]//4),interpolation=cv2.INTER_AREA),(0,0),q),(a.shape[1],a.shape[0]))
emb=[(rng.uniform(300,W-300),rng.uniform(1.9,8),rng.uniform(40,95),rng.uniform(0,6),rng.uniform(.8,1.8),rng.uniform(.8,1.7)) for _ in range(60)]
grit=[(rng.uniform(30,W-30),ts,rng.uniform(-1,1),rng.uniform(.4,1),pw) for ts,pw,solo in ST for _ in range(16 if solo else int(46*pw))]
DEP=[.35,.6,.6,1.,1.]; OR=[0,1,2,3,4]; FLINT={0:(0,.0,[0,0,0,0,1.0]),1:(.65,.0,[0,1.0,0,.8,0]),2:(1.3,.0,[1,.9,.9,.8,.8])}
Tn=9.0; N=int(Tn*F); a0,a1=N*part//parts,N*(part+1)//parts
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-threads','1','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r',str(F),'-i','-','-c:v','libx264','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','tv%d.mp4'%part],stdin=subprocess.PIPE)
for i in range(a0,a1):
    t=i/F-.6; ex=lambda t0,a,q: a*np.exp(-(t-t0)/q) if t>=t0 else 0
    fr=(e((t-1.75)/.6)**1.6 if t>=1.5 else 0)*(1-.12*(.5+.5*np.sin(t*4.1+1.3*np.sin(t*2.3)))-.06*np.sin(t*23+2*np.sin(t*7)))
    for ts,pw,_ in ST[:-1]: fr*=1+.28*pw*ex(ts,1,.10)
    duck=1-.90*e((t-5.02)/.12); fr=fr*duck if t<HIT else .16+.42*e((t-HIT-.7)/1.4)+.9*np.exp(-(t-HIT)/.16)
    gold=0 if t<HIT else 1.0; fill=0
    for k,(ts,pw,_) in enumerate(ST):
        if t>=ts: fill=FILL[k]+(FILL[k+1]-FILL[k])*e((t-ts)/(.22 if k<6 else .05))**.6
    pul=sum(ex(ts,pw*.9,.16) for ts,pw,_ in ST[:-1])
    zz=.052*e((t+.6)/Tn); ks=sum(ex(ts,pw*(.35 if k<6 else 1.5),.10) for k,(ts,pw,_) in enumerate(ST)); sx=ks*5*np.sin(t*71); sy=ks*6*np.cos(t*83)
    # wall
    wl=(P['cA']+P['cB'])*.5; out=wl*np.array([1,.62,.32],'f4')*fl*(fr*.62+pul*.10*(t<HIT))
    k3=FLINT[2]; out=out+P['cA']*COLD*fl*ex(1.3,.16,.10)
    if fill>0:
        rev=(e((fill-path)/.05)*md)[...,None]; heat=1.0+.9*pul*(t<HIT)+(.06*np.sin((t-HIT)*2.4) if t>=HIT else 0); out=out*(1-rev)+P['gG']*rev*heat
        if t<HIT: out=out+(P['cA']+P['cB'])*ds(rev[...,0],16)[...,None]*(.30+.8*pul)*np.array([1,.55,.2],'f4')*(.25 if t>5.05 else 1)
    if t>=HIT:
        u=t-HIT-rt; wv=(e(u/.10)*(1+1.2*np.exp(-np.clip(u,0,9)/.16))*(1-.3*e((t-HIT-2)/1.5)))[...,None]; out=out+P['H']*wv*.85+P['gG']*(1-md[...,None])*.5; out=out*(1+1.6*np.exp(-(t-HIT)/.05))
    z=(1+zz*.5+ks*.004)*1.06*.88; M=np.float32([[z,0,W/2-z*cx+sx*.5],[0,z,146-z*cy+sy*.5]]); cv=cv2.warpAffine(out,M,(W,H),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT); cv=cv2.GaussianBlur(cv,(0,0),.8)
    warm=np.array([1,.60+.06*min(fr,1),.30+.05*min(fr,1)],'f4')
    for m in OR:
        u,dip=lift(m,t); br=np.sin(t*1.5+m*1.7)*.8; D=DEP[m]; zm=(W/1092)*(1+zz*(.7+.9*D)+ks*.006*D); ox=W/2-zm*LW/2+sx*(.7+.4*D); oy=H-zm*LH*1.0+18*0+sy*(.7+.4*D)+ (H-H)
        fli=ex(FLINT[0][0],FLINT[0][2][m],.07)+ex(FLINT[1][0],FLINT[1][2][m],.09)+ex(FLINT[2][0],FLINT[2][2][m],.17)
        fk=[.62,.62,.62,.95,.95][m]
        for q in('body','arm','stick') if m in(0,) else('body','arm','stick'):
            sp=MEN[m][q]
            if not sp.ok: continue
            dy=dip*3.4+(-u*1.5 if q!='stick' else -u*27); dx=[0,-8,8,-92,92][m]; A=np.float32([[1,0,sp.x0+dx],[0,1,sp.y0+dy+(br*.5 if q!='stick' else 0)]])
            if q=='arm' and u>0:
                an=np.deg2rad(-u*10.5); px,py=PIV[m][0]+dx,PIV[m][1]; ca,sa=np.cos(an),np.sin(an); Q=np.float32([[ca,-sa,px-ca*px+sa*py],[sa,ca,py-sa*px-ca*py]]); A=np.float32([[Q[0,0],Q[0,1],Q[0,0]*A[0,2]+Q[0,1]*A[1,2]+Q[0,2]],[Q[1,0],Q[1,1],Q[1,0]*A[0,2]+Q[1,1]*A[1,2]+Q[1,2]]])
            A=np.float32([[zm*A[0,0],zm*A[0,1],zm*A[0,2]+ox],[zm*A[1,0],zm*A[1,1],zm*A[1,2]+oy]])
            lit=sp.f*(warm*fr*1.05*fk+COLD*fli*.95)+sp.g*np.array([1,.68,.28],'f4')*(gold*.95*(1+1.1*np.exp(-max(0,t-HIT)/.06)) if gold else pul*.10*(fill>0))+sp.a[...,None]*.0025
            ov=cv2.warpAffine(np.dstack([lit,sp.a]),A,(W,H),flags=cv2.INTER_LINEAR); cv=cv*(1-ov[...,3:])+ov[...,:3]
    fm=film(cv) if t>=0 else np.zeros((H,W,3),'f4')
    # flame in front
    lv=(e((t-1.62)/.6)**.7 if t>1.55 else 0)*(1-.55*e((t-5.02)/.12)*(t<HIT))*(1+.75*np.exp(-max(0,t-HIT)/.35)*(t>=HIT))
    if lv>.02:
        for j,(ox,sc,ph,al) in enumerate(((-46,1.02,3,.80),(44,1.10,11,.80),(0,1.34,0,.94))):
            src=FL[(int(t*17)+ph)%len(FL)]; src=src[:,::-1] if j==1 else src; ss=sc*(.35+.65*lv)*(1+.06*np.sin(t*9+j)); fm=paste(fm,src,W/2+ox*(.5+.5*lv)+sx,H+30-104*ss,ss,al*e(lv*2),0,1.)
        gl=np.exp(-(((np.arange(W)-W/2)/330.)**2))[None,:,None]*np.exp(-(((np.arange(H)-H)/170.)**2))[:,None,None]; fm=fm+gl.astype('f4')*np.array([.34,.15,.04],'f4')*min(lv,1.6)*.8
    for (t0,_,_),(x,y,r_,sc) in zip(FLINT.values(),((250,452,(0,0,340,360),.9),(800,455,(0,0,340,360),1.0),(546,440,(655,330,345,300),1.35))):
        q=t-t0
        if 0<=q<.42:
            SR={0:[(0,0,300,300),(340,90,300,210),(690,150,300,150)],.65:[(0,300,340,270),(180,560,250,240),(500,590,200,190)],1.3:[(650,290,340,280),(0,300,340,270),(500,590,200,190),(740,600,230,180)]}[t0]; k=min(len(SR)-1,int(q/.42*len(SR))); a,b,c_,d_=SR[k]; fm=paste(fm,fa[b:b+d_,a:a+c_],x,y+q*60,sc,e((.42-q)/.2),0,1.15)
    lay=np.zeros((H,W,3),'f4')
    if 1.35<t<2.1: cv2.circle(lay,(int(W/2),H-16),3,(1,.45,.1),-1,cv2.LINE_AA)
    for x,t0,v,ph,lf,r in emb:
        q0=t-t0
        if 0<q0<lf: q=np.sin(np.pi*q0/lf); cv2.circle(lay,(int((W/2+(x-W/2)*(.35+.5*q0)+16*np.sin(q0*3+ph))*8),int((H-60-v*q0*3.0)*8)),int(8*r),(q,.55*q,.14*q),-1,cv2.LINE_AA,3)
    for x,t0,vx,s_,pw in grit:
        q0=t-t0
        if 0<=q0<.5: q=(1-q0/.5)*.5*min(1,pw); cv2.circle(lay,(int((x+vx*90*q0)*8),int((H-6-(170*q0-420*q0*q0)*s_*pw)*8)),int(7+5*s_),(q,q*.72,q*.42),-1,cv2.LINE_AA,3)
    fm=fm+lay+cv2.GaussianBlur(lay,(0,0),4)*1.1
    if t>5.72:
        bd=(np.linspace(0,1,H)[:,None,None]**2.2*.62*e((t-5.72)/.2)).astype('f4'); fm=fm*(1-bd); q=np.zeros((H,W),'f4'); ht=np.zeros((H,W),'f4')
        for j,l in enumerate(LET):
            u=t-5.75-j*.040
            if u>0: q=np.maximum(q,l*e(u/.05)); ht=np.maximum(ht,l*np.exp(-u/.10))
        ss=e(ds(q,3)*2.2)[...,None]; fm=fm*(1-ss*.86); q=q[...,None]; fm=fm*(1-q)+q*np.array([.99,.76,.29],'f4')*tex+ht[...,None]*np.array([.6,.5,.35],'f4')
    if t>6.15: a=e((t-6.15)/.35); fm=fm*(1-NS[...,None]*a*.86); fm=fm*(1-NM[...,None]*a)+NM[...,None]*a*.97
    if t>7.95: fm=fm*(1-e((t-7.95)/.42))
    p.stdin.write((np.clip(fm+nz[i%5],0,1)*255).astype(np.uint8).tobytes())
p.stdin.close(); p.wait(); print('ok',part)
