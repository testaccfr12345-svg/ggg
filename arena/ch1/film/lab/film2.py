"""film2.py : the whole film as a function of time. python3 film2.py sheet OUT.png S02@1.5 ... | video OUT.mp4 T0 T1 fps | table"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import numpy as np
from geo import *
from cast import *
import sets
from film import light,wrench,bar,chain,SUN,nutchain
V=np.array; TAU=2*np.pi
def cl(x): return min(1.,max(0.,x))
def E(t,a,b): return (lambda u:u*u*(3-2*u))(cl((t-a)/(b-a))) # soft 0..1 between a and b
def L3(a,b,u): return V(a,float)*(1-u)+V(b,float)*u
# name: (seconds, [(t,pos,look,fov)...], handheld gain, roll)
CAM={
'S01':(2.0,[(0,(0,-50,0),(0,-50,-1),40)],0),
'S02':(8.5,[(0,(-.95,4.6,-12.3),(1.35,3.35,-9.3),56),(4.4,(-.95,4.6,-12.3),(1.3,3.5,-9.0),56),(5.6,(-.95,4.6,-12.3),(1.05,4.0,-8.2),54),(8.5,(-.95,4.6,-12.3),(1.05,3.95,-8.3),54)],.45),
'S03':(5.0,[(0,(-.45,3.75,-11.4),(1.15,3.75,-8.2),36),(2.7,(-.43,3.75,-11.3),(1.17,3.76,-8.1),36),(4.1,(-.41,3.85,-11.25),(1.15,4.12,-8.05),36),(5.0,(-.4,3.87,-11.2),(1.15,4.16,-8.0),35)],.15),
'S04':(3.6,[(0,(-.75,.5,-7.4),(-.55,1.25,4),19),(3.6,(-.75,.5,-7.2),(-.35,1.2,4),19)],.12),
'S05':(4.0,[(0,(-.95,4.6,-12.1),(-1.5,4.3,-8.1),54),(4.0,(-.95,4.55,-12.2),(-1.5,4.2,-8.1),54)],.5),
'S06':(3.5,[(0,(-1.5,.6,-3.0),(-1.75,3.7,3),60),(3.5,(-1.5,.6,-2.75),(-1.75,3.9,3),60)],.1),
'S07':(5.0,[(0,(-6.7,4.45,-25.2),(-3.5,3.95,-4),25),(5.0,(-6.65,4.45,-24.8),(-3.6,3.95,-4),24)],.35),
'S08':(3.5,[(0,(-3.35,5.35,-7.4),(-3.75,3.15,-4.5),30),(3.5,(-3.35,5.3,-7.3),(-3.75,3.15,-4.5),29)],.1),
'S09':(4.0,[(0,(-5.3,5.0,-6.7),(-.75,4.5,-5.05),31),(4.0,(-5.1,4.95,-6.65),(-.75,4.5,-5.05),31)],.12),
'S10':(4.0,[(0,(-3.35,5.35,-7.4),(-3.6,3.15,-4.5),30),(4.0,(-3.35,5.35,-7.4),(-3.75,3.15,-4.5),28)],.1),
'S11':(6.0,[(0,(2.1,5.1,-6.5),(-6.2,4.7,-4.4),27),(6.0,(1.0,5.0,-6.25),(-6.2,4.75,-4.4),23)],.1),
'S12':(4.0,[(0,(-3.2,1.1,-11.9),(-2.9,4.6,-3.6),46),(4.0,(-3.0,1.1,-11.7),(-2.7,4.7,-3.6),46)],.12),
'S13':(4.0,[(0,(-1.5,4.5,-11.6),(-1.95,4.3,-6.2),26),(4.0,(-1.55,4.5,-11.1),(-1.95,4.3,-6.2),26)],.12),
'S14':(5.5,[(0,(-6.65,4.4,-24.8),(-5.2,4.45,-3.2),14),(1.5,(-6.65,4.4,-24.8),(-5.2,4.5,-3.2),14),(5.5,(-6.6,4.4,-24.6),(-5.2,4.6,-3.2),11.5)],.3),
'S15':(5.0,[(0,(-5.4,3.5,-20.5),(-2.6,4.7,0),35),(5.0,(-5.4,3.5,-20.2),(-2.6,4.7,0),34)],.1),
'S16':(8.0,[(0,(-.95,4.6,-12.3),(1.3,3.35,-9.2),52),(4.0,(-.95,4.6,-12.3),(1.3,3.35,-9.2),48),(5.4,(-.95,4.6,-12.3),(1.1,4.0,-8.2),48),(8.0,(-.95,4.6,-12.3),(1.1,4.0,-8.2),46)],.4),
'S17':(5.0,[(0,(.6,4.3,38.2),(.6,6.6,0),26),(5.0,(.6,4.3,39.4),(.6,6.6,0),26)],.2),
'S18':(3.0,[(0,(.6,4.3,39.4),(.6,6.6,0),26),(3.0,(.6,4.3,39.4),(.6,6.6,0),26)],.2),
'S19':(3.0,[(0,(12.4,-.05,31.0),(6.4,1.2,18),42),(3.0,(12.4,-.05,31.0),(6.2,1.25,18),42)],.1),
'S20':(4.0,[(0,(-5.4,3.0,31.8),(4.4,2.8,24),44),(1.4,(-5.4,3.0,31.8),(1.6,2.8,25),44),(4.0,(-5.4,3.0,31.8),(3.0,2.8,24.5),44)],.2),
'S21':(5.0,[(0,(21.5,2.8,27.2),(12.6,3.7,23.0),52),(5.0,(20.9,2.8,26.9),(12.0,3.7,22.6),52)],.3),
'S22':(4.5,[(0,(-3.6,.6,24.5),(.6,6.7,0),48),(4.5,(-3.5,.6,23.6),(.6,7.0,0),48)],.25),
'S23':(3.0,[(0,(.6,4.3,39.4),(.6,6.6,0),26),(3.0,(.6,4.3,39.4),(.6,6.6,0),26)],.2),
'S24':(6.5,[(0,(-1.9,4.6,-3.2),(2.2,3.0,-9.0),56),(1.4,(-1.8,4.6,-2.5),(-3.2,1.2,-5.2),56),(2.2,(-1.8,4.6,-2.5),(-3.2,1.1,-5.1),56),(3.2,(-1.7,4.6,-3.8),(-.7,.2,-7.6),54),(4.2,(-1.6,4.4,-4.0),(.6,.4,-7.4),52),(5.3,(-1.6,4.1,-4.2),(-.75,.15,-6.9),46),(6.5,(-1.55,3.9,-4.3),(-.75,.15,-6.9),42)],.55),
'S25':(4.0,[(0,(-.95,1.3,-4.1),(-.85,.75,-6.9),36),(4.0,(-.95,1.55,-4.2),(-.85,1.35,-6.9),34)],.2),
'S26':(5.5,[(0,(-3.9,5.6,.0),(-7,5.55,-.6),36),(1.6,(-3.9,5.6,.3),(-7,5.55,-.3),36),(3.0,(-3.8,5.6,1.9),(-7,5.6,1.7),36),(5.5,(.7,4.5,5.2),(-.4,3.7,-5),38)],.15),
'S27':(2.5,[(0,(2.2,3.4,1.2),(.95,2.2,-2.1),32),(2.5,(2.15,3.35,1.1),(1.0,2.15,-2.2),31)],.12),
'S28':(7.5,[(0,(-1.0,4.3,-1.7),(-.75,3.55,-3.2),36)],.25),
'S29':(5.0,[(0,(.6,3.4,5.4),(.45,4.2,-5),40),(5.0,(.6,3.5,5.0),(.45,4.3,-5),40)],.15),
'S30':(5.5,[(0,(.6,4.3,39.4),(.6,6.6,0),26),(1.6,(.6,4.3,39.4),(.6,6.6,0),26),(5.5,(-4.55,4.5,8.0),(-3.05,3.0,0),70)],.2)}
ORDER=list(CAM); START={}; _t=0
GAP={'S23':.7,'S26':.5}
for _n in ORDER: _t+=GAP.get(_n,0); START[_n]=round(_t,3); _t+=CAM[_n][0]
TOTAL=round(_t,2)
SUB=[(1.0,2.4,'MARCO','Light.'),('S02',5.5,7.7,'MARCO',"Hold it still."),('S05',1.2,3.8,'MARCO','Lights off, little brother.'),('S08',1.0,3.4,'',"It's Friday, Marco."),('S09',.6,3.2,'MARCO','I know what day it is.'),('S10',1.6,3.9,'MARCO','No more Fridays.'),('S11',2.6,4.0,'','Old building.'),('S11',4.4,5.9,'','Old wires.'),('S16',3.2,5.0,'MARCO','Get us some food.'),('S16',5.9,7.8,'MARCO','Take your time.'),('S24',3.7,5.3,'~','Hold it still.'),('S26',.5,3.4,'#','THREE FRIDAYS LATER')]
def subs(T):
    for q in SUB:
        a,b,w,x=(q if not isinstance(q[0],str) else (START[q[0]]+q[1],START[q[0]]+q[2],q[3],q[4]))
        if a<=T<b: return w,x
def hh(t,g,seed): # real hand held camera (Unity 'normal mild'), degrees
    s=seed*1.7; p=1.26*np.sin(TAU*.15*t+s)+.72*np.sin(TAU*.8*t+s*2.1)+.18*np.sin(TAU*1.2*t+s*3.3); y=.9*np.sin(TAU*.1*t+s*1.3)+.36*np.sin(TAU*.75*t+s*.7)+.144*np.sin(TAU*1.5*t+s*2.7); return p*g,y*g
def camat(n,t):
    d,K,g=CAM[n]; i=max([k for k in range(len(K)) if K[k][0]<=t+1e-6] or [0])
    if i>=len(K)-1: a=K[-1]; pos,lk,f=V(a[1],float),V(a[2],float),a[3]
    else:
        a,b=K[i],K[i+1]; u=(t-a[0])/(b[0]-a[0]); u=u if len(K)==2 else u*u*(3-2*u); pos,lk,f=L3(a[1],b[1],u),L3(a[2],b[2],u),a[3]*(1-u)+b[3]*u
    p,y=hh(START[n]+t,g,ORDER.index(n)); r=np.linalg.norm(lk-pos); z=(lk-pos)/r; R=rot(0,y,0); z=R@z; ax=np.cross(z,[0,1,0]); ax/=np.linalg.norm(ax); q=np.radians(p); z=z*np.cos(q)+np.cross(ax,z)*np.sin(q); return (pos,pos+z*r,f)
def fp(g,cam,aim,h=(.6,-.62,-1.5),torch=True,on=True,col=None): # his own arm exactly like in the game: 0.348 x 2.157, fist at (0.6,-0.62,-1.5). returns the torch tip
    eye,at=V(cam[0],float),V(cam[1],float); z=eye-at; z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); C=np.stack([x,np.cross(z,x),z],1); H=eye+C@V(h); d=C@V([.42,-.95,1.15]); d/=np.linalg.norm(d); r=np.cross([0,1,0],d); r/=np.linalg.norm(r); R=np.stack([r,np.cross(d,r),d],1); g.box((0,0,0),(.348,.361,2.157),SK['you'],M=M4(R,H+d*1.0785),tile=.4,shadow=False)
    if not torch: return H
    H=H+C@V([-.01,.2,.06]); f=V(aim,float)-H; f/=np.linalg.norm(f); r=np.cross([0,1,0],f); r/=np.linalg.norm(r); R=np.stack([r,np.cross(f,r),f],1); A=M4(R,H); g.cyl((0,0,.0),.052,.46,(34,34,38),axis='z',M=A,n=12,shadow=False); g.cyl((0,0,.27),.082,.12,(50,50,54),axis='z',M=A,n=14,shadow=False); g.cyl((0,0,.333),.07,.015,(255,250,235) if on else (90,90,90),axis='z',M=A,n=14,em=3 if on else 0,shadow=False); return H+f*.36
NUT=V([1.5,3.02,-10.15]); EYE=V([-.95,4.6,-12.3])
def work(t,rattle=0,grip=0): # Marco bent over the engine. the hand is pinned to the wrench, the body is 62_01
    m=act('62_01',4.8+min(8.0,t),(1.3,-6.95),180,ref=3.0); a=np.sin(t*4.2)*.30 if not rattle else 0; j=.035*np.sin(t*TAU*9)*rattle; reach(m,'r',(NUT[0]-.95,NUT[1]+.42+.1*np.sin(t*4.2)+j,NUT[2]+.95+a*.4+j)); reach(m,'l',L3((2.55,3.2,-8.9),(NUT[0]-.5,NUT[1]+.45,NUT[2]+1.0),grip)); return m
def tool(g,m,p=None): bar(g,hand(m,'r')+V([.05,-.02,-.05]),NUT if p is None else p,.12,.07,(176,180,186))
def S01(t): return Geo(),dict(lights=[],amb=(0,0,0),sky=(0,0,0),fog=None),None
def S02(t):
    g=sets.setA('day',shutter=5.4); w=t if t<4.6 else 4.6; m=work(w); hd=m['head'][:3,3]
    lookw(m,E(t,4.75,5.3)*(1-E(t,7.6,8.2)),at=EYE,roll=8); hd=m['head'][:3,3]
    T_=m['torso']; n_=(T_@V([0,.95,-.5,1]))[:3]; b_=max(0,-T_[1,2]); pend=n_+V([.12*np.sin(t*2.9),-.74-.25*b_,-.02-.55*b_]); aim=L3((4.2,2.9,-9.2),NUT,E(t,.35,.85)); aim=L3(aim,pend,E(t,2.9,3.5)); aim=L3(aim,hd+V([-.3,.1,-.4]),E(t,4.2,4.8)); aim=L3(aim,NUT,E(t,7.3,7.9))
    draw(g,m,'marco',face='narrow' if 4.9<=t<5.6 else 'soft' if 5.6<=t<7.9 else 'open',brow=0); chain(g,m,.12*np.sin(t*2.9)); tool(g,m); cam=camat('S02',t); tip=fp(g,cam,aim); k=light('day',g,torch=(tip,tuple(aim),22)); return g,k,cam
def S03(t): # he cuts a zip tie, puts the knife down in front of us, then the light changes
    g=sets.setA('day',shutter=5.4,car=dict(x=13-9*E(t,2.8,5.0)) if t>2.8 else None); m=work(1.2+min(t,1.0)*.3); m=mix(m,still('139_02',t*.3,(1.2,-6.75),188,a=.6),E(t,2.8,4.0)*.55); lookw(m,1,at=(.4,3.2,-11)); lookw(m,E(t,3.1,3.8),at=(.4,4.3,-12),yaw=-14) # the engine outside: he comes up from his work, slowly
    c=V([1.0,3.05,-9.9]); rest=V([.30,3.33,-9.72]); K=L3(L3(c+V([.1,-.12,.1]),c+V([-.25,.55,.35]),E(t,.55,.75)),rest,E(t,1.2,1.8)); reachw(m,'r',K+V([.42,.10,.42]),1-E(t,1.95,2.6)); reachw(m,'l',V([2.0,3.2,-9.3]),1)
    draw(g,m,'marco',brow=0 if t<3.2 else 8,face='flat' if not 3.05<t<3.2 else 'shut'); chain(g,m,.14*np.sin(t*2.9)); q=E(t,1.2,1.7); sets.knife(g,M4(rot(14*(1-q),70-6*q,-35-55*q),K))
    g.cyl((1.6,3.0,-10.3),.09,2.0,(24,24,26),axis='x',n=8,shadow=False); cam=camat('S03',t); return g,light('day',g,torch=((-.7,4.0,-11.7),tuple(m['head'][:3,3]),26)),cam
def door(g,a): # rear right door of the car standing at x -0.5: hinge at its front edge, opens toward us
    h=V([.72,0,7.26]); A=M4(rot(0,a,0),h); g.box((1.6,1.85,0),(3.2,2.2,.16),(16,16,20),M=A,tile=1.2,sp=.6); g.box((1.6,3.55,0),(3.0,1.2,.08),(9,11,15),M=A,tile=1.2,sp=1); g.box((1.6,2.3,-.1),(3.1,.08,.05),(170,170,172),M=A,tile=3)
def S04(t): # wheels. silence. a door. his boots
    g=sets.setA('day',shutter=5.4,car=dict(x=11-11.5*(1-(1-cl(t/1.5))**2.2))); m=work(1.0); draw(g,m,'marco')
    if t>1.95: door(g,62*E(t,2.0,2.5))
    if t>=2.5:
        v=still('82_08',0,(1.75,7.0),250,a=1); up=lambda a:.95*(1-cl((t-a)/.13)**2)
        for q in v:
            if q!='k': v[q][1,3]+=up(2.95) if q!='rl' else up(2.6)
        draw(g,v,'vargo')
    return g,light('day',g),camat('S04',t)
def S05(t): # he covers your light. behind him they come
    g=sets.setA('day',shutter=5.4,car={}); m=act('139_02',1.2+t*.5,(-1.55,-8.0),182); look(m,at=EYE,pitch=-3*E(t,2.2,2.6)+3*E(t,2.6,3.0)); cam=camat('S05',t); aim=m['head'][:3,3]; on=t<1.1; dn_=E(t,1.35,2.0); tip=fp(g,cam,aim-V([0,2.2*dn_,0]),h=(.6-.05*dn_,-.62-1.1*dn_,-1.5),on=on); reach(m,'r',L3(L3((-2.6,2.2,-9.0),tip+V([0,.05,.3]),E(t,.5,1.1)),(-2.75,2.1,-8.6),E(t,1.9,2.6))); draw(g,m,'marco',brow=5,face='shut' if 1.9<t<2.02 else 'flat'); chain(g,m)
    door(g,62*(1-E(t,.75,1.0))) if t<1.0 else None
    v=mix(still('82_08',t*.5,(2.1,5.75),225,a=1),mix(arrive('16_34~calm',(-1.0,3.4),232,t,3.1),still('82_08',t*.5,(-1.0,3.4),184,a=1),E(t,2.7,3.6)),E(t,.2,.7)); look(v,at=(1.2,4.4,-9),pitch=-10); draw(g,v,'vargo',brow=-16); h=mix(still('140_06',t*.3,(-3.2,6.4),196,1.12,a=0),mix(arrive('16_33~calm',(-4.4,2.4),196,t,3.5,1.12,.85),still('140_06',t*.3,(-4.4,2.4),182,1.12,a=0),E(t,3.0,3.8)),E(t,.5,1.0)); look(h,at=(-1,4.4,-9)); draw(g,h,'heavy',brow=-8)
    return g,light('day',g,torch=(tip,tuple(aim),24) if on else None),cam
def walk(n,t0,p0,p1,u,dur,k=1.0): # a real walk laid on a straight line: the clip gives the steps, the line gives the way. u = 0..1
    c,b=body(n); d=V(p1,float)-V(p0,float); L=np.linalg.norm(d); yaw=np.degrees(np.arctan2(d[0],d[1])); i,j=int(t0*c['fps']),int((t0+dur)*c['fps']); sp=np.linalg.norm((b['hips'][min(j,c['T']-1)]-b['hips'][i])[[0,2]])*k/dur; t=t0+u*L/max(sp,.3); e=act(n,t,tuple(V(p0,float)+d*u),yaw,k,ref=t); f0=-b['torso'][i:j,:,2].mean(0); f1=-b['torso'][min(int(t*c['fps']),c['T']-1)][:,2]; a=np.degrees(np.arctan2(f1[0],f1[2])-np.arctan2(f0[0],f0[2])); a=(a+180)%360-180; return act(n,t,tuple(V(p0,float)+d*u),yaw+a,k,ref=t) # his chest swings around the way he goes
def path(n,t,p,yaw,ref): # like act, but yaw = where he runs to, not where his chest looks
    c,b=body(n); h=b['hips']; i=int(ref*c['fps']); j=min(c['T']-1,i+int(.9*c['fps'])); d=h[j]-h[i]; k=-b['torso'][i][:,2]; off=np.degrees(np.arctan2(k[0],k[2])-np.arctan2(d[0],d[2])); return act(n,t,p,yaw+off,ref=ref)
def run(t,p,yaw): return leave('127_04~run',p,yaw,t,1.0,1.0,1.30) # leans first, one step, then he really runs (one take, no join)
def dn(r,y=-.6): # onto the road
    for q in r:
        if q!='k': r[q][1,3]+=y
    return r
def still(n,t,p,yaw,k=1.0,a=.0,**kw): # a standing man who breathes: 6 s of a real one, to and fro
    q=t%12; q=q if q<6 else 12-q; return act(n,a+q,p,yaw,k,ref=a+3,**kw)
def S06(t):
    sh=5.4+3.2*(1-(1-cl((t-.70)/.42))**2); g=sets.setA('day',shutter=sh,car={}); v=still('82_08',t*.5,(-1.0,3.4),180,a=1); look(v,at=(1.2,4.4,-9),pitch=-10); h=still('140_06',t*.3,(-4.4,2.4),182,1.12,a=0); look(h,at=(-1,4.4,-9)); 
    reachw(h,'l',(-3.2,min(sh,7.7)+.05,.1),1-E(t,1.75,2.5))
    d=still('139_02',t,(2.9,6.0),185); draw(g,d,'driver'); draw(g,v,'vargo',brow=-16); draw(g,h,'heavy',brow=-8); return g,light('day',g),camat('S06',t)
def edge(g,n,t): # dark shelf parts right in front of the camera: you hide
    c=camat(n,t); eye,at=c[0],c[1]; z=(at-eye)/np.linalg.norm(at-eye); x=np.cross(z,[0,1,0]); x/=np.linalg.norm(x); w=np.tan(np.radians(c[2]/2))*2.2*1.6; 
    for s,k in((-1,.80),(1,.70)): p=eye+z*1.6+x*s*w*(k+.5); a=np.degrees(np.arctan2(-z[0],-z[2])); g.box(p,(w,6,.05),(13,12,13),r=(0,a,0),tile=9,shadow=False)
def S07(t):
    g=sets.setA('day',car={}); v=mix(mix(arrive('16_34~calm',(-6.0,-4.3),200,t,2.3),act('69_18~calm',cl((t-1.9)/2.6)*2.05,(-6.0,-4.3),200,ref=0),E(t,1.7,2.2)),still('82_08',t*.5,(-6.0,-4.4),96,a=1),E(t,3.7,4.6)); look(v,at=(-.6,4.6,-4.8),pitch=-9); m=act('62_01',14.4+min(3.4,t*1.35),(-.55,-4.75),-60-30*E(t,.5,1.8),ref=17.8); look(m,at=(-5,4.6,-3)); 
    reachw(m,'r',(-1.55,2.95,-5.1),E(t,1.7,2.4)); reachw(m,'l',(-1.5,2.9,-4.3),E(t,1.9,2.6))
    h=mix(arrive('16_33~calm',(-3.4,-1.5),188,t,3.3,1.12,.80),still('140_06',t*.3,(-3.4,-1.5),182,1.12),E(t,2.7,3.6)); look(h,at=(-3,4.6,-12)); draw(g,m,'marco',brow=5); chain(g,m); draw(g,v,'vargo',brow=-16); draw(g,h,'heavy',brow=-8); d=still('139_02',t,(3.4,6.0),200); draw(g,d,'driver'); edge(g,'S07',t); return g,light('day',g),camat('S07',t)
def envl(g,x,z=-4.5,ry=6): g.box((x,3.2,z),(1.05,.05,.62),(214,196,160),r=(0,ry,0),tile=.4); [g.box((x-.25+i*.22,3.235,z-.02),(.05,.01,.3),(40,36,34),r=(0,ry,0),tile=9,shadow=False) for i in range(3)]
def vm(t,vy=90): v=still('82_08',t*.4,(-6.0,-4.4),vy,a=1); return v
def S08(t):
    g=sets.setA('day',car={}); v=vm(t); look(v,at=(-.6,4.6,-4.6),pitch=-12); p=L3((-5.3,4.2,-4.9),(-4.45,3.42,-4.6),E(t,.1,.75)); tap=0
    if t>.9: p=L3(p,(-4.75,3.45,-4.95),E(t,.9,1.3)); tap=.13*max(0,np.sin(TAU*(t-1.6)/.42)) if 1.6<t<2.9 else 0
    reach(v,'l',p+V([0,tap,0])); draw(g,v,'vargo'); m=act('139_02',1.4,(-.55,-4.75),-90); draw(g,m,'marco'); envl(g,-4.0 if t>.75 else p[0]+.5); return g,light('day',g),camat('S08',t)
def S09(t):
    g=sets.setA('day',car={}); m=act('139_02',1.0+t*.6,(-.55,-4.75),-96); look(m,at=(-2.4,3.2,-4.9) if t<1.9 else L3((-2.4,3.2,-4.9),(-4.3,3.2,-4.7),E(t,1.9,2.3))); a=t*TAU*1.1 if t<2.4 else 2.4*TAU*1.1; reach(m,'r',(-1.5+.12*np.sin(a),2.72+.1*np.cos(a),-5.05)); reach(m,'l',(-1.45-.12*np.sin(a),2.68-.1*np.cos(a),-4.4)); g.box((-1.5,2.78,-4.72),(.5,.4,.6),(170,150,130),r=(10+20*np.sin(a),20,30)); draw(g,m,'marco',brow=7,face='shut' if 2.3<t<2.42 else 'flat'); chain(g,m); return g,light('day',g),camat('S09',t)
def S10(t):
    g=sets.setA('day',car={}); x=-3.0-1.15*E(t,.9,2.1); v=vm(t); look(v,at=(-.6,4.6,-4.6),pitch=-12); reach(v,'l',(-4.95,3.45,-4.85)); m=act('139_02',1.4+t*.2,(-.55,-4.75),-90); look(m,at=(-4,3.3,-4.5)); reach(m,'r',(x+1.55+.35*(1-E(t,.1,.7)),3.5+.5*(1-E(t,.1,.7)),-4.95)); draw(g,v,'vargo'); draw(g,m,'marco'); envl(g,x); tool(g,m,V([x+.45,3.27+.5*(1-E(t,.1,.6)),-4.6])); return g,light('day',g),camat('S10',t)
def S11(t):
    g=sets.setA('day',car={}); up=E(t,1.7,2.5); v=vm(t); look(v,at=(-.6,4.7,-4.7),pitch=-14+44*up-20*E(t,4.9,5.4)); m=act('139_02',1.4,(-.55,-4.75),-90); look(m,at=(-6,4.8,-4.4)); draw(g,m,'marco'); draw(g,v,'vargo',brow=-16); return g,light('day',g),camat('S11',t)
def swing(t,a=15): return -a*np.sin(TAU*t/1.85)*np.exp(-t*.05) if t>0 else 0 # 3.05 studs = 0.85 m of cord
def S12(t):
    g=sets.setA('day',car={},lampswing=swing(t-1.0)); w=cl((t-.8)/2.6); v=mix(mix(still('82_08',t*.4,(-6.0,-4.5),92,a=1),arrive('16_34~calm',(-3.9,-6.2),129,t,3.7,1.0,.72),E(t,.6,1.25)),still('82_08',t*.4,(-3.9,-6.2),84,a=1),E(t,2.7,3.7)); look(v,at=(-.6,4.7,-5.4),pitch=-10); m=still('139_02',t*.6,(-.5,-5.5),-90-18*E(t,1.5,3.0)); look(m,at=v['head'][:3,3]); h=still('140_06',t*.3,(-3.4,-2.7),182,1.12); look(h,at=L3((-3.4,6.6,-6),(-2.6,3.0,-10),E(t,1.15,1.9))); 
    reachw(h,'r',L3((-2.25,6.7,-4.6),(-3.3,6.6,-4.6),E(t,.85,1.1)),E(t,.3,.85)*(1-E(t,1.15,1.9)))
    draw(g,m,'marco',brow=6); chain(g,m); draw(g,v,'vargo',brow=-16); draw(g,h,'heavy',brow=-8); return g,light('day',g),camat('S12',t)
def S13(t):
    g=sets.setA('day',car={},lampswing=swing(t+3.0)); v=still('82_08',t*.3,(-3.5,-6.35),112,a=1); look(v,at=(-.6,4.0,-6.2),pitch=-6); m=still('139_02',t*.5,(-.55,-6.1),-98); look(m,at=(-3.5,4.9,-6.6),pitch=7*E(t,1.4,1.9)); T=m['torso']; rest=(T@V([0,.35,-.62,1]))[:3]; up=(T@V([0,.62,-.95,1]))[:3]; q=E(t,.9,1.6)*(1-E(t,3.0,3.12)); n=L3(rest,up,q); reach(v,'r',L3((-3.1,2.4,-5.4),n+V([-.24,-.16,0]),E(t,.3,1.0)) if t<3.05 else L3(up+V([-.26,-.16,0]),(-3.1,2.6,-5.2),E(t,3.05,3.7))); draw(g,m,'marco',brow=7); draw(g,v,'vargo',brow=-16)
    for s in(-1,1): bar(g,(T@V([s*.36,1.0,-.42,1]))[:3],n,.035,.035,(200,190,160))
    g.cyl(n,.15,.07,(222,176,70),axis='x',n=6,em=.5); return g,light('day',g),camat('S13',t)
def S14(t):
    g=sets.setA('day',car={},lampswing=swing(t+7.0)); k=E(t,1.1,1.9); v=mix(act('39_11~calm',1.75+t*1.02,(-4.85,-6.1),4,ref=1.75),still('82_08',t*.3,(-5.1,-3.1),186,a=1),E(t,2.2,3.1))
    c=np.degrees(np.arctan2(-v['torso'][0,2],-v['torso'][2,2])); c=c if c<60 else c-360; hy=np.radians(c+np.clip(-173-c,-75,75)); hp=v['head'][:3,3] # the head goes first, never more than 75 degrees before the chest
    lookw(v,E(t,1.55,2.05),at=(hp[0]+22*np.sin(hy),4.4,hp[2]+22*np.cos(hy)),pitch=-15+22*E(t,2.35,2.75)-24*E(t,4.95,5.35))
    h=still('140_06',t*.3,(-9.3,-1.9),160,1.12); m=act('139_02',2.8,(-.6,-5.6),-60); draw(g,m,'marco'); draw(g,v,'vargo',brow=-16); draw(g,h,'heavy',brow=-8); edge(g,'S14',t); k=light('day',g); bo=.22+1.5*max(0,-swing(t+7.0)/15.)*E(t,1.9,2.6); k['lights'].append(point((-4.75,3.35,-5.3),(bo,.80*bo,.55*bo),9,0)); return g,k,camat('S14',t) # the lamp jumps off the steel top into his eyes, from below
def S15(t):
    x=-.5-22*E(t,3.4,6.5); on=t<.45; g=sets.setA('day',car=dict(x=x,lights=t>3),lampon=on,lampswing=swing(t+12.5)); m=still('139_02',t*.4,(-1.5,-4.9),5); look(m,at=(-6,4.6,12)); draw(g,m,'marco')
    if t<3.3: v=leave('16_31~calm',(-4.4,-.9),6,t+.35,1.0,1.0,.55); draw(g,v,'vargo'); h=mix(still('140_06',t*.3,(-6.3,-1.3),14,1.12,a=0),leave('35_01~calm',(-6.3,-1.3),14,t-.7,1.12,.85,.35),E(t,.6,1.0)); reachw(h,'r',(-7.9,4.4,-1.6),(1-E(t,.55,1.15))*E(t,-.4,.35)); draw(g,h,'heavy') # his hand on the main switch
    k=light('day',g,lamp=on); 
    if not on: k['amb']=(.010,.010,.016)
    return g,k,camat('S15',t)
def S16(t): # the wrench rattles on the nut until his other hand holds it still
    g=sets.setA('day',car=None); m=work(1.0,rattle=E(t,.9,1.2)*(1-E(t,2.35,2.6)),grip=E(t,1.85,2.45)); 
    up=mix(m,still('139_02',t*.4,(1.2,-6.75),188,a=.6),E(t,4.2,5.1)*.62); reachw(up,'r',(.35,2.2,-7.9),E(t,4.1,4.8)); reachw(up,'l',L3((NUT[0]-.35,NUT[1]+.42,NUT[2]+1.05),(-.1,2.35,-8.3),E(t,4.25,5.0)),1); m=up # he straightens up, the wrench stays on the nut
    lookw(m,E(t,4.5,5.15),at=EYE,roll=6)
    draw(g,m,'marco',brow=7 if t<5.6 else -8,face='shut' if 4.95<t<5.08 or 5.6<t<5.72 else 'flat'); chain(g,m,.05*np.sin(t*2.9)); bar(g,hand(m,'r') if t<2.4 else V([NUT[0]-.4,NUT[1]+.4,NUT[2]+1.0]),NUT,.12,.07,(176,180,186)); cam=camat('S16',t); tip=fp(g,cam,NUT if t<4.6 else L3(NUT,(.9,2.9,-9.4),E(t,4.6,5.2))); k=light('day',g,torch=(tip,tuple(NUT),22)); k['lights'].append(point((1.0,3.55,-9.6),(.80,.72,.60),7,0)); return g,k,cam # the torch jumps off the bright metal onto his face
def S17(t):
    sh=8.6-4.1*E(t,2.4,3.6); g=sets.setA('dusk',shutter=sh); m=still('139_02',t*.5,(-.4,-1.6),0); look(m,at=(0,4.9,30),roll=5); up=E(t,.35,.95)*(1-E(t,1.35,1.95)); reach(m,'r',L3(L3((-1.9,2.3,-1.3),(-2.15,5.15,-.75),up),(-1.4,min(6.5,sh+.1),-.7),E(t,1.75,2.4))); draw(g,m,'marco'); return g,light('dusk',g),camat('S17',t)
def fl(t): return 1+.22*np.sin(TAU*.87*t)+.12*np.sin(TAU*2.9*t+1)+.08*np.sin(TAU*6.1*t+2)
def S18(t): g=sets.setA('night',shutter=4.5,fire=fl(t)); return g,light('night',g,fl=fl(t)),camat('S18',t)
def S19(t):
    g=sets.setA('night',shutter=4.5,fire=fl(t)); y=mix(mix(arrive('16_34~calm',(8.7,27.6),205,t,1.2),still('82_08',t*.5,(8.7,27.6),205,a=1),E(t,.8,1.4)),run(t-1.55,(8.7,27.6),200),E(t,1.6,2.0)); dn(y); draw(g,y,'you',extra='nohood'); f=E(t,.75,1.05); f=cl((t-.75)/.28)**2; b=L3((9.9,2.1,26.2),(9.9,-.18,26.2),f); g.box(b,(1.1,1.25,.8),(176,140,96),r=(0,25,72*f)); 
    for s in(0,1):
        q=cl((t-1.05)/1.2); q=1-(1-q)**2; p=L3((9.8,-.36,26.0),(9.1+s*1.1,-.36,24.0-s*1.2),q); 
        if t>1.05: g.cyl(p,.24,.7,(196,44,36),axis='x',n=12,r=(0,60-s*70,0))
    return g,light('night',g,fl=fl(t)),camat('S19',t)
def S20(t):
    x=12-7.2*t if t<4 else 0; x=8.5-5.6*t; g=sets.setA('night',shutter=4.5,fire=fl(t),car=dict(x=x,y=-.6,z=25.4,lights=True,win=False)); y=dn(still('140_06',t*.3,(24,24.5),-90)); draw(g,y,'you',extra='nohood'); v=still('82_08',1.0,(x+2.3,26.0),-90,a=1); 
    for q in v:
        if q!='k': v[q][1,3]-=1.9
    draw(g,v,'vargo'); k=light('night',g,fl=fl(t)); k['lights']+=[spot((x-7,2.2,25.4),(x-30,.5,26),(3,2.8,2.4),50,40),point((-2.5,7,34),(.5,.6,.8),22,0),spot((x+2.0,4.4,18.5),(x+2.3,3.7,26),(2.6*fl(t),.95*fl(t),.2),12,50,.5,0),point((22.5,10,20),(.9,.62,.34),18,0)]; return g,k,camat('S20',t)
def S21(t):
    g=sets.setA('night',pole=False,shutter=4.5,fire=fl(t),car=dict(x=-26-t*13,y=-.6,z=22,lights=True)); hx=E(t,1.5,2.1); y=mix(still('139_02',t*.5,(12.9,23.3),-68-60*E(t,1.9,2.75)),run(t-2.60,(12.9,23.3),-142),E(t,2.55,3.15)); dn(y); lookw(y,1-E(t,2.7,3.3),at=L3((-40,3.5,22),(0,4.5,0),hx)); draw(g,y,'you',extra='nohood'); k=light('night',g,fl=fl(t)); k['lights'].append(point((-17-t*13,2.2,22),(2.8,.2,.1),30,0)); return g,k,camat('S21',t)
def S22(t):
    n=int(cl((t-2.0)/1.9)*12); dead=tuple(({3,9}|set([5,0,8,2,11,6,1,10,4,7][:n])) ); g=sets.setA('night',shutter=4.5,dead=dead,fire=fl(t)); y=mix(arrive('143_02~run',(.4,7.0),180,t,2.35),still('139_02',t*.5,(.4,7.0+1.6*E(t,1.0,1.9)),180),E(t,.85,1.55)); sh=E(t,.85,1.35)
    T=y['torso']; reachw(y,'r',(1.5,5.9,T[2,3]-1.35),sh); reachw(y,'l',(-.2,5.1,T[2,3]-1.7),E(t,.98,1.5)); lookw(y,sh,at=(-1.5,3.5,0),pitch=-8)
    draw(g,y,'you',extra='nohood'); return g,light('night',g,fl=fl(t)),camat('S22',t)
def S23(t): g=sets.setA('dawn',shutter=4.5); k=light('dawn',g); k['fog']=((.33,.36,.40),.0032); k['sky']=(.50,.55,.60); return g,k,camat('S23',t)
NC=V([-.75,.14,-6.9])
def ash(g):
    rs=np.random.RandomState(3)
    for i in range(110): x,z=rs.uniform(-6,3),rs.uniform(-9.5,-4); g.box((x,.06,z),(rs.uniform(.1,.9),rs.uniform(.05,.25),rs.uniform(.1,.6)),(40,37,35) if i%3 else (84,80,76),r=(rs.uniform(-20,20),rs.uniform(0,180),0),tile=9,shadow=False)
def dk(g,tip,aim,ang=20,on=True):
    k=light('dawn',g,torch=(tip,tuple(aim),ang) if on else None); k['amb']=(.013,.016,.022) if on else (.004,.005,.008); k['lights'][0]=sun((-.3,.8,.5),(.10,.12,.15)); k['fog']=((.035,.04,.05),.018); 
    if on: k['lights'][-1][7:10]=[17,16.2,14.4]
    return k
def S24(t):
    g=sets.setA('dawn',shutter=4.5); ash(g); nutchain(g,NC); cam=camat('S24',t); tr=.12*(1-E(t,4.9,5.6)); A=[(0,(2.4,2.9,-8.8)),(1.4,(-3.7,.03,-4.7)),(2.2,(-3.1,.03,-4.2)),(3.2,(-.7,.1,-7.2)),(4.2,(1.5,.1,-7.8)),(5.2,tuple(NC)),(6.6,tuple(NC))]; i=max(j for j in range(7) if A[j][0]<=t+1e-6); aim=L3(A[i][1],A[min(6,i+1)][1],E(t,A[i][0],A[min(6,i+1)][0]) if i<6 else 1)+V([tr*np.sin(t*TAU*4.3),0,tr*np.sin(t*TAU*5.2)]); tip=fp(g,cam,aim); return g,dk(g,tip,aim),cam
def S25(t):
    on=t<3.45; g=sets.setA('dawn',shutter=4.5); ash(g); y=.75+1.15*E(t,.9,2.4); H=V([-1.15,y+.25,-6.55]); S=H+V([-1.2,1.35,1.4]); d=(H-S)/np.linalg.norm(H-S); r=np.cross([0,1,0],d); r/=np.linalg.norm(r); R=np.stack([r,np.cross(d,r),d],1); g.box((0,0,0),(.95,.95,2.0),SK['you'],M=M4(R,H-d*.85),tile=.4,shadow=False); p=H+d*.05+V([.1,-.35,0]); sw=.1*np.sin(t*4.4)*E(t,.9,1.4); n=p+V([sw,-.62*E(t,.5,1.4)-.1,0]); 
    for s in(-1,1): bar(g,p+V([s*.13,.05,0]),n,.035,.035,(200,190,160),em=.25)
    g.cyl(n,.2,.1,(222,176,70),axis='z',n=6,em=.55,r=(0,40*np.sin(t*2),0)); k=dk(g,(-1.9,3.2,-3.2),n,30,on); return g,k,camat('S25',t)
def rl(g,ph=0): 
    q=[spot((3.2,9.5,-16),(-.5,1,1),(1.6,1.9,2.8),46,60,.5,1),point((6,6,-14),(1.6,.25,.2),22,0)]; q+=[point((1.2,2.6,-2.3),(.9*ph,1.15*ph,1.6*ph),12,1)] if ph else []; return dict(lights=q,amb=(.020,.024,.038),fog=((.02,.024,.036),.010),sky=(.05,.065,.105))
def sit(t):
    y=act('22_03',1.6+t*.5,(-1.0,-1.9),180,ref=3.0,lift=False); lo=act('22_03',3.0,(0,0),180,ref=3.0,lift=False)['torso'][1,3]
    for q in y:
        if q!='k': y[q][1,3]+=2.25-lo
    return y
def S26(t):
    g=sets.setB(phone=False); y=sit(t); draw(g,y,'you',extra='nohood'); k=rl(g); k['lights'].append(point((-4.6,7.2,1.4),(1.5,1.0,.55),9,0)); return g,k,camat('S26',t)
def S27(t):
    on=t>.7; g=sets.setB(phone=on); H=V([.0,3.0,-1.5]); S=H+V([-.8,1.7,.4]); d=(H-S)/np.linalg.norm(H-S); r=np.cross([0,1,0],d); r/=np.linalg.norm(r); R=np.stack([r,np.cross(d,r),d],1); g.box((0,0,0),(.95,.95,2.0),SK['you'],M=M4(R,H-d*.85),tile=.4,shadow=False); p=H+V([.1,-.4,0]); sw=.12*np.sin(t*4.0)*(1 if t<.9 else np.exp(-(t-.9)*4)); n=p+V([sw,-.7,0]); 
    for s in(-1,1): bar(g,p+V([s*.13,.05,0]),n,.035,.035,(200,190,160),em=.15)
    g.cyl(n,.19,.09,(222,176,70),axis='z',n=6,em=.4); return g,rl(g,(.75+.25*np.sin(t*30)) if on else 0),camat('S27',t)
HP=V([0,-.44,-1.40]) # middle of the phone in S28, from the eye
def S28(t):
    g=Geo(); k=dict(lights=[point((0,.25,-.45),(.42,.48,.62),5,0),point((-3,2.2,-6),(.10,.12,.18),14,0)],amb=(.05,.06,.09),fog=None,sky=(.012,.014,.022)); br=.004*np.sin(2*np.pi*.25*t); P=HP+V([0,br,0]); R=rot(-6,0,0)
    g.box((0,0,0),(.80,1.66,.08),(23,23,26),M=M4(R,P),tile=9,shadow=False); g.box((0,0,.042),(.76,1.58,.004),(10,11,15),M=M4(R,P),em=.5,tile=9,shadow=False)
    d=V([-.55,-1.0,.75]); d/=np.linalg.norm(d); r=np.cross([0,1,0],d); r/=np.linalg.norm(r); E0=P+R@V([-.42,.08,-.22]); g.box((0,0,0),(.348,.361,2.157),SK['you'],M=M4(np.stack([r,np.cross(d,r),d],1),E0+d*1.08),tile=.4,shadow=False)
    return g,k,(V([0,0,0]),V([0,0,-1]),36)
def canvas(x,y,W,H,t): # a point of the 360 x 748 screen of the phone -> pixel of the picture
    P=HP+V([0,.004*np.sin(2*np.pi*.25*t),0]); q=P+rot(-6,0,0)@V([(x/360-.5)*.76,(.5-y/748)*1.58,.045]); s=H/2/np.tan(np.radians(18)); return W/2+q[0]/-q[2]*s,H/2-q[1]/-q[2]*s
def S29(t):
    g=sets.setB(phone=t<3.6); y=still('140_06',t*.4,(.5,-2.2),180,a=.0); up=E(t,.5,1.3)*(1-E(t,2.4,3.0)); a=hand(y,'r'),hand(y,'l'); h=y['head'][:3,3]; reach(y,'r',L3(a[0],(h[0]+.55,h[1]+.75-.55*E(t,1.4,2.3),h[2]-.75),up)); reach(y,'l',L3(a[1],(h[0]-.55,h[1]+.75-.55*E(t,1.4,2.3),h[2]-.75),up)); up2=E(t,3.1,3.5)*(1-E(t,3.9,4.3)); 
    if up2>0: reach(y,'r',L3(hand(y,'r'),(h[0]+.6,h[1]+.9,h[2]+.2),up2)); reach(y,'l',L3(hand(y,'l'),(h[0]-.6,h[1]+.9,h[2]+.2),up2))
    look(y,pitch=-16*E(t,.5,1.2)+16*E(t,2.4,2.9)); draw(g,y,'you',extra='nohood' if t<3.7 else None); return g,rl(g,1.0 if t<3.6 else 0),camat('S29',t)
def phone(g,p,R,k=1.0,on=1.0): A=M4(R,p); g.box((0,0,0),(.36*k,.74*k,.05*k),(16,16,20),M=A,tile=9,shadow=False); g.box((0,0,.028*k),(.33*k,.68*k,.01*k),(200,220,255),M=A,em=on,tile=9,shadow=False)
def S30(t): # the same picture for the last time, then into your eyes. the end = the first picture of the game
    g=sets.setA('tonight',shutter=0.0,truck=False); cam=camat('S30',t); eye,at=V(cam[0]),V(cam[1]); far=np.linalg.norm(eye-V([-4.55,4.5,8.0])); k=light('tonight',g)
    if far>2.6: y=still('140_06',t*.35,(-4.55,8.3),169,a=0); lookw(y,1,at=(-4.9,2.6,6.4)); reachw(y,'l',(-5.3,3.35,6.75),1); draw(g,y,'you'); phone(g,V([-5.25,3.55,6.7]),rot(-35,169,0)@rot(0,180,0),1.0,1.2); k['lights'].append(point((-5.2,3.9,6.9),(.5,.62,.85),7,0))
    else:
        z=(eye-at)/np.linalg.norm(eye-at); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); C=np.stack([x,np.cross(z,x),z],1); H=eye+C@(V([-.42,-.10,-1.55])+V([-.42,-.45,-.22])); d=C@V([-.55,-1.0,.75]); d/=np.linalg.norm(d); r=np.cross([0,1,0],d); r/=np.linalg.norm(r); g.box((0,0,0),(.348,.361,2.157),SK['you'],M=M4(np.stack([r,np.cross(d,r),d],1),H+d*1.08),tile=.4,shadow=False); Pq=eye+C@V([-.42,-.10,-1.55]); Rq=C@rot(-6,4,0); g.box((0,0,0),(.80,1.66,.08),(23,23,26),M=M4(Rq,Pq),tile=9,shadow=False); g.box((0,0,.042),(.76,1.58,.004),(24,26,34),M=M4(Rq,Pq),em=.8,tile=9,shadow=False); k['lights'].append(point(Pq+C@V([0,.1,.5]),(.12,.15,.21),2.5,0))
    return g,k,cam
SH={k:v for k,v in globals().items() if k[0]=='S' and k[1:].isdigit()}
FINE=.11 # longest edge of a face triangle in shots that are not in the list of frame()
F1=ImageFont.truetype(paths.FONT,17); F2=ImageFont.truetype(paths.FONT,13); F3=ImageFont.truetype(paths.FONT,24)
def frame(n,t,W=660,H=300,text=True):
    if n=='S01': im=Image.new('RGB',(W,H),(0,0,0))
    else:
        import heads; heads.RES[0]=dict(S02=.036,S03=.030,S05=.038,S06=.050,S07=.07,S09=.030,S11=.030,S12=.045,S13=.028,S14=.032,S15=.09,S16=.034,S20=.06).get(n,FINE)*(1 if W<800 else .5)
        g,k,cam=SH[n](t); im=shot(g,k['lights'],cam,W=W,H=H,amb=k['amb'],fog=k['fog'],sky=k['sky'],out_=k.get('out'))
    d=ImageDraw.Draw(im)
    if n=='S28': 
        bub=(42,42,45); s=H/300; ft=ImageFont.truetype(paths.FONT,max(8,int(19*s))); fs=ImageFont.truetype(paths.FONT,max(7,int(15*s)))
        c=lambda x,y: canvas(x,y,W,H,t)
        def b(y0,y1,w,words):
            d.rounded_rectangle([*c(18,y0),*c(18+w,y1)],radius=int(12*s),fill=bub)
            for i,l in enumerate(words): X,Y=c(34,y0+13+i*40); d.text((X,Y),l,fill=(233,230,225),font=ft)
        X,Y=c(180,16); d.text((X-d.textlength('22:41',font=fs)/2,Y),'22:41',fill=(143,138,131),font=fs); X,Y=c(180,48); d.text((X-d.textlength('Unknown',font=fs)/2,Y),'Unknown',fill=(233,230,225),font=fs); d.line([*c(12,92),*c(348,92)],fill=(48,48,52))
        if t>.6: b(108,212,250,['I know who','killed Marco.'])
        if 2.9<t<4.4:
            d.rounded_rectangle([*c(18,224),*c(108,270)],radius=int(11*s),fill=bub)
            for i in range(3): X,Y=c(42+i*21,247); q=2.2*s; d.ellipse([X-q,Y-q,X+q,Y+q],fill=(200,198,194) if int(t/.35)%3==i else (96,95,93))
        if t>=4.4: b(224,328,250,['I can help you','get him.'])
    q=subs(START[n]+t) if text else None
    if q:
        w,x=q; f=F3 if w=='#' else F1; tw=d.textlength(x,font=f); y=H-46 if w!='#' else H//2-16
        if w and w not in '~#': d.text((W/2-d.textlength(w,font=F2)/2,y-18),w,fill=(216,69,42),font=F2)
        for o in((1,1),(-1,1),(1,-1),(0,2)): d.text((W/2-tw/2+o[0],y+o[1]),x,fill=(0,0,0),font=f)
        d.text((W/2-tw/2,y),x,fill=(233,230,225) if w!='~' else (150,146,140),font=f)
    return im
def at(T):
    for n in ORDER:
        if START[n]<=T<START[n]+CAM[n][0]: return n,T-START[n]
    return None,0
if __name__=='__main__':
    if sys.argv[1]=='table': 
        for n in ORDER: print(n,START[n],CAM[n][0])
        print('TOTAL',TOTAL)
    if sys.argv[1]=='sheet':
        J=[a.split('@') for a in sys.argv[3:]]; W,H=440,200; n=3; o=Image.new('RGB',((W+4)*n,(H+4)*((len(J)+n-1)//n)),(60,60,60))
        for i,j in enumerate(J): im=frame(j[0],float(j[1]) if len(j)>1 else 0,660,300).resize((W,H),Image.LANCZOS); ImageDraw.Draw(im).text((5,1),j[0]+' '+(j[1] if len(j)>1 else ''),fill=(255,220,80),font=F2); o.paste(im,((i%n)*(W+4),(i//n)*(H+4)))
        o.save(sys.argv[2]); print(o.size)
    if sys.argv[1]=='video':
        import subprocess; T0,T1,fps=float(sys.argv[3]),float(sys.argv[4]),int(sys.argv[5]); W,H=660,300; p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r',str(fps),'-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','23','-preset','veryfast',sys.argv[2]],stdin=subprocess.PIPE)
        for i in range(int(round((T1-T0)*fps))):
            T=T0+i/fps; n,t=at(T); im=Image.new('RGB',(W,H),(0,0,0)) if n is None else frame(n,t,W,H); p.stdin.write(im.tobytes())
        p.stdin.close(); p.wait()
