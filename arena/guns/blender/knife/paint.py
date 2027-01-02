"""paints colour, roughness, metal and height from the measured maps (all in mm)"""
import numpy as np,cv2,time
from scipy.ndimage import map_coordinates,gaussian_filter
T0=time.time(); rng=np.random.default_rng(7); N=2048
P=np.load('out/map_POS.npy'); ID=np.rint(np.load('out/map_ID.npy')).astype(np.int8); up=lambda a:cv2.resize(a,(N,N),interpolation=cv2.INTER_LINEAR)
AO,C1,C2=[up(np.load('out/map_%s.npy'%k)) for k in('AO','C1','C2')]
M=ID>0; p=P[M]; idm=ID[M]; ao=np.clip(AO[M],0,1); w1=np.clip((1-C1[M])*9,0,1); w2=np.clip((1-C2[M])*4.5,0,1); x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]
ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def noise(sc,seed,st=(1,1,1)):
    g=np.random.default_rng(seed).random((48,48,48)).astype(np.float32); q=np.stack([x*sc*st[0]+3,y*sc*st[1]+500,z*sc*st[2]+60]); return map_coordinates(g,q,order=1,mode='grid-wrap')
def fbm(sc,seed,o=4,st=(1,1,1)): return sum(noise(sc*2**k,seed+k,st)*.5**k for k in range(o))/sum(.5**k for k in range(o))
# ---------- scratches are drawn on a flat sheet, 14 pixels a millimetre
K=14
def sheet(w,h,sets):
    S=np.zeros((int(h*K),int(w*K)),np.float32); W=S.copy()
    for n,l0,l1,a0,a1,t0,t1,s0,s1,deep in sets:
        for _ in range(n):
            L=rng.uniform(l0,l1)*K; a=np.radians(rng.normal(a0,a1)); cx,cy=rng.uniform(0,S.shape[1]),rng.uniform(0,S.shape[0]); b=rng.normal(0,.018); pts=[]
            for t in np.linspace(-.5,.5,9): pts.append((cx+L*t*np.cos(a+b*t*3),cy+L*t*np.sin(a+b*t*3)))
            T=np.zeros((1,1)); th=max(1,int(round(rng.uniform(t0,t1)*K))); v=rng.uniform(s0,s1); tgt=W if deep else S
            q=(np.array(pts)*16).astype(np.int32)
            for i in range(8):
                f=np.sin((i+.7)/8.4*np.pi)**.6*v; cv2.line(tgt,tuple(int(c) for c in q[i]),tuple(int(c) for c in q[i+1]),float(max(f,.0)),th,cv2.LINE_AA,4)
    return cv2.GaussianBlur(S,(3,3),.6),cv2.GaussianBlur(W,(3,3),.5)
def pick(S,u,v): return map_coordinates(S,[v*K,u*K],order=1,mode='nearest')
fineB,deepB=sheet(220,40,[(1700,1.5,11,0,13,.045,.075,.08,.40,0),(420,.8,5,60,60,.045,.075,.08,.30,0),(26,4,17,1,7,.045,.075,.30,.75,1),(22,1,4.5,35,45,.05,.08,.35,.8,1),(5,12,26,3,3,.06,.09,.5,.8,1)])
honeB,_=sheet(220,40,[(5200,1.2,3.2,97,8,.05,.08,.25,.9,0)])
C=np.zeros((len(x),3),np.float32); R=np.zeros(len(x),np.float32); ME=np.zeros(len(x),np.float32); HT=np.zeros(len(x),np.float32)
steel=np.array([.56,.56,.575],np.float32); rust=np.array([.20,.10,.05],np.float32)
def mix(a,b,t): t=t[:,None] if t.ndim==1 else t; return a*(1-t)+b*t
# ================= blade
m=(idm==1)|(idm==2); u,v=y+275,z+20; s=pick(fineB,u,v); d=pick(deepB,u,v); h=pick(honeB,u,v)
big=fbm(.05,1); mid=fbm(.35,11); fin=fbm(1.6,21,3); br=noise(.9,31,(1,.05,2.2)); br2=noise(2.4,35,(1,.04,1.6))
edge=np.clip((.86-x)/.16,0,1)*(z<1.2)*(y<-87.2)                              # the ground edge itself
edge=np.clip(edge+(ss(.86,1.5,1.9-x+0*x)*0),0,1)
wear=ss(.46,.74,w1*.80+w2*.30+(mid-.5)*.9+(fin-.5)*.5)                      # coating gone on the ridges
tip=ss(-258,-272,y)*ss(.40,.66,mid*.6+fin*.4+.12*w2); near=np.clip(1-(np.clip(x-.86,0,9))/.17,0,1)*(z<1.2)*(y<-87.2)
rub=ss(.50,.66,noise(.06,41,(1,.22,1.6))*.62+fin*.38)*ss(-85,-115,y)*.30      # rubbed by the sheath
bare=np.clip(np.maximum.reduce([edge,wear*.95,tip*.85,d*(.55+.6*fin),near*ss(.40,.85,fin+.25*mid)*.65]),0,1)
coat=np.array([.047,.048,.052],np.float32)*(1+(big-.5)*.55+(mid-.5)*.45+(fin-.5)*.35+(br-.5)*.42)[:,None]
c=mix(coat,np.array([.135,.135,.143],np.float32)[None],np.clip(rub+s*.60,0,1)); st=steel[None]*(.80+.30*br2+.25*(fin-.5))[:,None]*(1-.18*h*edge)[:,None]
c=mix(c,st,bare); pit=ss(.76,.84,fbm(.8,51,3))*ss(.5,.62,big)*(1-edge)*.35; c=mix(c,rust[None]*(.6+.5*fin)[:,None],pit*.55)
r=.50+(big-.5)*.18+(fin-.5)*.16-s*.10-rub*.10; r=r*(1-bare)+(.27+.14*(br2-.5)+.10*(fin-.5)+.07*h)*bare+pit*.25; smear=ss(.56,.70,fbm(.09,61,3)); r-=smear*.07*(1-bare)
C[m]=(c*(.62+.38*ao)[:,None])[m]; R[m]=r[m]; ME[m]=np.clip(.55+.45*bare-.4*pit,0,1)[m]; HT[m]=(-.020*s-.045*d-.022*wear-.030*pit+.010*(br-.5)+.012*(fin-.5)-.016*h*edge)[m]
# ================= grip: diamonds on the ribs, dust in the valleys
m=idm==4; B=lambda px:(px-874)*.1021; th=np.arctan2(x/.80,z); uu=th*16.0/np.pi*1.0; ribs=[(262,432),(476,612),(660,800),(840,980),(1020,1166),(1222,1384)]
top=np.zeros_like(x)
for a,b in ribs: top=np.maximum(top,ss(B(a)+1.5,B(a)+2.3,y)*(1-ss(B(b)-2.3,B(b)-1.5,y)))
per=1.75; nu=22; a1=th*nu; b1=y*np.pi/per; dia=np.abs(np.sin((a1+b1)/1.0*.5+.0))*np.abs(np.sin((a1-b1)/1.0*.5)); dia=np.clip(dia*1.25,0,1)**.75
fin=fbm(1.3,71,3); mid=fbm(.22,75); wr=ss(.50,.78,w2*.8+(mid-.5)*.9+(fin-.5)*.4); dust=ss(.38,.85,(1-ao)*1.25+(mid-.5)*.5)*.75+top*(1-dia)**2*.55*ss(.35,.65,mid)
c=np.array([.040,.040,.041],np.float32)*(1+(fin-.5)*.5+(mid-.5)*.4)[:,None]; c=c*(1+top*(dia-.45)*.85)[:,None]; c=mix(c,np.array([.120,.119,.118],np.float32)[None],np.clip(wr*.7+top*ss(.80,1,dia)*ss(.45,.7,mid)*.55,0,1)); c=mix(c,np.array([.135,.112,.082],np.float32)[None],np.clip(dust,0,1)*.62)
C[m]=(c*(.55+.45*ao)[:,None])[m]; R[m]=(.70+(fin-.5)*.2-wr*.12-top*ss(.75,1,dia)*.14+dust*.15)[m]; HT[m]=(top*dia*.42+(fin-.5)*.07)[m]
# ================= guard, cap, latch, screw
fineG,deepG=sheet(70,70,[(900,1,7,20,60,.045,.075,.1,.40,0),(26,1.5,7,60,50,.05,.09,.35,.8,1)])
for k,base,ed,met in((3,(.066,.066,.070),1.15,.7),(5,(.040,.040,.042),.85,.35),(6,(.30,.30,.31),.6,1.0)):
    m=idm==k; uv=(z+34+y*.35*(k==3)+24*(k==3),(x+y*.8+62 if k==3 else y*.6+x*.5-25)+8); s=pick(fineG,*uv); d=pick(deepG,*uv); fin=fbm(1.4,81+k,3); mid=fbm(.3,91+k); wr=ss(.40,.72,(w1*.7+w2*.5)*ed+(mid-.5)*.8+(fin-.5)*.45); bare=np.clip(np.maximum(wr*.92,d*.7*(k!=5)),0,1)
    c=np.array(base,np.float32)*(1+(mid-.5)*.55+(fin-.5)*.4)[:,None]; c=mix(c,np.array([.15,.15,.157],np.float32)[None],np.clip(s*.7,0,1)); tgt=steel if k!=5 else np.array([.14,.14,.145],np.float32); c=mix(c,tgt[None]*(.8+.4*fin)[:,None],bare); du=ss(.45,.9,(1-ao)*1.3)*.5; c=mix(c,np.array([.10,.082,.06],np.float32)[None],du)
    C[m]=(c*(.60+.40*ao)[:,None])[m]; R[m]=(.47+(fin-.5)*.2+(mid-.5)*.12-.17*bare-.05*s+du*.2)[m]; ME[m]=np.clip(met+(1-met)*bare*(k!=5)-du*.5,0,1)[m]; HT[m]=(-.02*s-.05*d-.02*wr+.03*(fin-.5))[m]
def full(v,ch=1):
    a=np.zeros((N,N,ch),np.float32); a[M]=v.reshape(-1,ch); w=M.astype(np.float32)
    for it in range(5): # colour runs over the island borders, so no seams
        k=(9,9); q=cv2.blur(a*w[...,None],k).reshape(N,N,ch); s_=cv2.blur(w,k); f=(w<.5)&(s_>1e-4); a[f]=(q/np.maximum(s_,1e-6)[...,None])[f]; w[f]=1
    return a
srgb=lambda v:np.where(v<=.0031308,v*12.92,1.055*np.clip(v,1e-6,1)**(1/2.4)-.055)
def save(n,a): a=cv2.resize(a,(1024,1024),interpolation=cv2.INTER_AREA); a=np.flipud(a); cv2.imwrite('out/'+n,(np.clip(a,0,1)*255+.5).astype(np.uint8)[...,::-1] if a.ndim==3 and a.shape[2]==3 else (np.clip(a,0,1)*255+.5).astype(np.uint8))
save('Knife_C.png',srgb(cv2.resize(full(np.clip(C,0,1),3),(1024,1024),interpolation=cv2.INTER_AREA))); save('Knife_R.png',full(np.clip(R,.08,.95))[...,0]); save('Knife_M.png',full(np.clip(ME,0,1))[...,0]); np.save('out/height.npy',full(HT)[...,0]); print('painted',round(time.time()-T0,1),'edge texels',int((edge>.5).sum()))
