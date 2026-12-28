"""film.py OUT.png shot[@t] ... : storyboard frames. every shot is a function of its own time u = 0..1"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import numpy as np
from geo import *
from cast import *
import sets
V=np.array
SUN=(0.289,0.358,0.888)
def lerp(a,b,u): return tuple(V(a,float)*(1-u)+V(b,float)*u)
def ease(u): return u*u*(3-2*u)
def light(state,g,fl=1.0,lamp=True,torch=None):
    L=[]
    if state=='day': L=[sun(SUN,(3.2,2.25,1.35))]; amb=(.030,.030,.038); fog=((.55,.42,.27),.0022); sky=(2.2,1.75,1.15)
    if state=='dusk': amb=(.045,.062,.11); fog=((.05,.075,.14),.006); sky=(.07,.11,.22)
    if state=='night': L=[spot((0,5,-9),(0,3,30),(9*fl,3.1*fl,.55*fl),70,110,.5,1),point((0,3.2,2.5),(2.4*fl,.85*fl,.16*fl),30,1),point((-34,13,19),(.5,.62,.8),34,0),point((-74,13,19),(.5,.62,.8),34,0)]; amb=(.016,.022,.038); fog=((.045,.032,.034),.013); sky=(.02,.018,.026)
    if state=='dawn': L=[sun((-.3,.8,.5),(.38,.42,.5))]; amb=(.10,.115,.14); fog=((.30,.33,.38),.012); sky=(.36,.40,.46)
    if state=='tonight': amb=(.016,.021,.034); fog=((.026,.031,.044),.009); sky=(.018,.022,.034); L=[point((6,1.3,2.0),(1.5,.85,.3),11,1),spot((16.5,13.4,18.8),(8,0,14),(1.5,1.2,.8),34,110,.5,1),point((-34,13,19),(.7,.6,.45),30,0)]
    if state in('day','dusk') and lamp: c=(2.6,1.7,.85) if state=='dusk' else (1.5,1.0,.55); L.append(point(g.lamp,c,30 if state=='dusk' else 24,1))
    if state=='dusk': L.append(spot((0,8,-8),(0,2,20),(2.6,1.6,.75),46,90,.6,1)); L.append(point((-11.6,3.6,4.5),(.35,.55,.7),13,0)); L.append(point((16.5,12.8,18.8),(1.1,.75,.4),30,0))
    if torch: L.append(spot(torch[0],torch[1],(3.0,2.8,2.45),46,torch[2] if len(torch)>2 else 26,.45,1))
    return dict(lights=L,amb=amb,fog=fog,sky=sky,out={'day':(.75,.68,.58),'dusk':(.03,.045,.09)}.get(state))
def fparm(g,cam,s=1,p=(.95,-1.15,-1.9),r=(76,8,0),torch=True): # own right arm with the torch, placed from the camera
    eye,at=V(cam[0],float),V(cam[1],float); z=eye-at; z/=np.linalg.norm(z); x=np.cross([0,1,0],z); x/=np.linalg.norm(x); C=M4(np.stack([x,np.cross(z,x),z],1),eye); A=C@M4(rot(*r),p)
    g.box((0,0,0),(.62,2.4,.62),SK['you'],M=A,tile=.6,shadow=False)
    if torch: g.cyl((0,-1.35,.12),.13,.9,(36,36,40),M=A,n=12,shadow=False); g.cyl((0,-1.9,.12),.2,.28,(50,50,54),M=A,n=12,r2=.14,shadow=False); g.cyl((0,-2.05,.12),.17,.03,(255,250,235),M=A,n=12,em=3,shadow=False)
    return (A@V([0,-2.1,.12,1]))[:3]

NUT=V([1.55,3.12,-10.0]); EYE=(-.95,4.6,-12.3)
def wrench(g,a,b): # from hand a to nut b
    a,b=V(a,float),V(b,float); d=b-a; n=np.linalg.norm(d); d/=n; up=V([0,1,0]); r=np.cross(up,d); r/=np.linalg.norm(r); R=np.stack([r,np.cross(d,r),d],1); g.box((a+b)/2-d*.25,(.14,.07,n+.5),(176,180,186),shadow=False); g.t[-1]=g.t[-1]; 
def bar(g,a,b,w,h,col,em=0):
    a,b=V(a,float),V(b,float); d=b-a; n=np.linalg.norm(d); d/=n; r=np.cross([0,1,0],d); r/=np.linalg.norm(r)+1e-9; R=np.stack([r,np.cross(d,r),d],1); g.box((0,0,0),(w,h,n),col,M=M4(R,(a+b)/2),tile=9,shadow=False,em=em)
def chain(g,r,sw=0): # on his neck, hangs straight down
    T=r['torso']; k=r['k']; n=(T@V([0,.95*k,-.5*k,1]))[:3]; bend=max(0,-T[1,2]); p=n+V([sw,-.62-.25*bend,-.02-.55*bend]) # bent over it swings free in front of him

    for s in(-1,1): bar(g,(T@V([s*.36*k,1.0*k,-.42*k,1]))[:3],p,.035,.035,(200,190,160))
    g.cyl(p-V([0,.12,0]),.13,.07,(222,176,70),axis='z',n=6,shadow=False,em=.35)
def marcowork(t,sq=0): # bent over the engine, right hand on the wrench
    m=act('62_01',2.4+(t%4),(1.35,-6.95),180,ref=3.0); a=np.sin(t*4.2)*.32; reach(m,'r',(NUT[0]-.95,NUT[1]+.28+.12*np.sin(t*4.2),NUT[2]+.75+a*.4)); reach(m,'l',(2.6,3.35,-8.9)); return m
def S02(u): # your eyes: you hold the light for Marco
    t=u*8; g=sets.setA('day',shutter=5.4); m=marcowork(t if t<4.6 else 4.6); hd=m['head'][:3,3]; k=light('day',g)
    aim=lerp((3.9,2.6,-9.0),tuple(NUT),ease(min(1,max(0,(t-.4)/.6)))) if t<3.2 else lerp(tuple(NUT),tuple(hd+V([0,0,-.3])),ease(min(1,max(0,(t-3.4)/1.6))))
    if t>5: look(m,at=EYE,roll=8)
    draw(g,m,'marco',face='half' if t>5 else 'flat',brow=-6); chain(g,m,.1*np.sin(t*3)); bar(g,hand(m,'r')+V([.1,0,-.1]),NUT,.12,.07,(176,180,186)); cam=(EYE,lerp((1.35,3.5,-9.2),(1.15,3.9,-8.6),ease(u)),62); tip=fparm(g,cam); return g,cam,light('day',g,torch=(tip,aim))
def S03(u): # low in the engine bay, looking up at him
    t=u*4; g=sets.setA('day',shutter=5.4); m=marcowork(.8+t); look(m,at=(1.2,3.2,-10.6) if t<2.2 else (.6,4.4,-13),yaw=0 if t<2.6 else -14); draw(g,m,'marco',brow=-8 if t<2.6 else 7); chain(g,m,.14*np.sin(t*2.6)); bar(g,hand(m,'r'),NUT,.12,.07,(176,180,186)); return g,(lerp((.75,2.95,-11.3),(.8,2.9,-11.1),u),(1.3,4.1,-7.9),44),light('day',g,torch=((-.6,3.9,-11.6),tuple(m['head'][:3,3])))
def S04(u): # under the half open shutter: wheels, then boots
    g=sets.setA('day',shutter=5.4,car=dict(x=lerp((13,),(-.5,),ease(min(1,u*2.2)))[0])); m=marcowork(1); draw(g,m,'marco')
    if u>.5: v=act('104_35',1.2,(-2.6,5.2-u*2.2),188,ref=1.2); draw(g,v,'vargo'); h=stand((-5.6,5.6-u*2.0),180,1.12); draw(g,h,'heavy')
    return g,((-3.8,.55,-10.6),(-1.6,1.55,0),40),light('day',g)
def S05(u): # he covers your light
    g=sets.setA('day',shutter=5.4,car={}); m=act('139_02',2.0,(-1.75,-8.1),184); look(m,at=EYE,pitch=-2); cam=((-.95,4.6,-12.0),(-1.65,4.35,-8.1),58); tip=fparm(g,cam,p=(.9,-1.1,-1.75),r=(78,14,0)); reach(m,'r',lerp((-2.6,2.2,-9.0),tuple(tip+V([-.05,.1,.25])),ease(min(1,u*2.4)))); draw(g,m,'marco',brow=4); chain(g,m); return g,cam,light('day',g,torch=(tip,tuple(m['head'][:3,3])) if u<.35 else None)
def men(g,m=(-.6,-4.6),v=(-6.2,-4.4),h=(-3.5,-1.7),hy=180,vy=90,my=-90,mp=0,vp=-12,mh='139_02',mt=1.4,d=True,vat=(0,4.7,-4.6),mat=(-6.2,4.8,-4.4),hk=1.12):
    o={}
    if m: M=act(mh,mt,m,my); look(M,at=mat,pitch=mp); o['m']=M
    if v: X=act('104_35',1.0,v,vy); look(X,at=vat,pitch=vp); o['v']=X
    if h: H=act('140_06',1.0,h,hy,hk); look(H,at=(0,5,-9),pitch=0); o['h']=H
    if d: D=act('139_02',5.0,(3.0,6.2),200); o['d']=D
    return o
def allin(g,o,ch=True,mf='flat',vf='flat'):
    for k,w in(('m','marco'),('v','vargo'),('h','heavy'),('d','driver')):
        if k in o: draw(g,o[k],w,face=mf if k=='m' else vf if k=='v' else 'flat',brow=dict(m=6,v=-16,h=-8,d=0)[k])
    if ch and 'm' in o: chain(g,o['m'])
def S06(u): # the shutter goes up: light floods in, three shapes
    sh=5.4+5.1*ease(min(1,max(0,(u-.25)/.4))); g=sets.setA('day',shutter=sh,car={}); o=men(g,m=(.9,-5.6),v=(-1.2,2.2),h=(-4.6,1.4),vy=182,my=10,vat=(.9,4.6,-5),mat=(-1.2,4.8,2)); reach(o['h'],'r',(-3.4,min(sh,8.2),.6)); allin(g,o,ch=False); return g,((2.2,1.9,-7.9),(-1.3,4.5,1),52),light('day',g)
def hide(g): 
    for x,w,c in((-9.05,1.7,(16,15,16)),(-4.25,.5,(20,19,22))): g.box((x,5,-22.9),(w,14,.4),c,shadow=False)
    g.box((-6.5,2.2,-22.8),(5,.3,.6),(22,20,20),shadow=False)
def S07(u): # hidden: the master
    g=sets.setA('day',car={}); o=men(g,v=lerp((-5.2,-.8),(-6.2,-4.4),ease(min(1,u*1.4))),h=(-3.4,-1.5),vy=90 if u>.6 else 150); reach(o['m'],'r',(-1.75,2.9,-5.0)); reach(o['m'],'l',(-1.7,2.8,-4.2)); allin(g,o); hide(g); return g,(lerp((-6.65,4.35,-25.2),(-6.6,4.35,-24.7),u),(-3.45,3.9,-4),25),light('day',g)
def env(g,x,z=-4.5,ry=6): g.box((x,3.2,z),(1.05,.05,.62),(214,196,160),r=(0,ry,0),tile=.4); g.box((x+.02,3.23,z),(.6,.01,.06),(40,36,34),r=(0,ry,0),tile=9,shadow=False)
def S08(u): # insert: the envelope
    g=sets.setA('day',car={}); o=men(g,h=None,d=False); p=lerp((-5.0,3.6,-4.7),(-4.25,3.24,-4.6),ease(min(1,u*2.2))); reach(o['v'],'l',p); allin(g,o); env(g,p[0]+.55,-4.55); return g,((-3.35,5.35,-7.4),(-3.85,3.15,-4.5),30),light('day',g)
def S09(u): # Marco, the red crosses behind him
    g=sets.setA('day',car={}); o=men(g,v=None,h=None,mat=(-2.6,3.0,-4.6) if u<.55 else (-4.0,3.2,-4.5)); reach(o['m'],'r',(-1.5,3.35,-5.2)); reach(o['m'],'l',(-1.55,3.3,-4.3)); g.box((-1.55,3.4,-4.8),(.5,.4,.7),(170,150,130),r=(10,20,30)); allin(g,o); return g,(lerp((-5.4,5.0,-4.0),(-5.1,5.0,-4.05),u),(-.6,4.5,-4.72),32),light('day',g)
def S10(u): # insert back: no more fridays
    g=sets.setA('day',car={}); o=men(g,h=None,d=False); x=lerp((-3.3,),(-4.2,),ease(min(1,max(0,(u-.15)/.45))))[0]; reach(o['v'],'l',(-4.95,3.3,-4.7)); reach(o['m'],'r',(x+1.55,3.5,-4.95)); allin(g,o); env(g,x); bar(g,hand(o['m'],'r'),(x+.45,3.27,-4.6),.13,.07,(176,180,186)); return g,((-3.35,5.35,-7.4),(-3.6,3.15,-4.5),30),light('day',g)
def S11(u): # over Marco's shoulder: the brim, then the roof
    g=sets.setA('day',car={}); up=ease(min(1,max(0,(u-.4)/.2))); o=men(g,h=(-9.6,-2.6),hy=130,vp=-13+up*38,d=False); allin(g,o,ch=False); return g,(lerp((2.0,5.15,-6.3),(1.2,5.1,-6.2),u),(-6.2,4.75,-4.4),lerp((27,),(24,),u)[0]),light('day',g)
def S12(u): # low: the big man makes the lamp swing, Vargo walks round the cart
    a=17*np.sin(u*3.6*2*np.pi/2.29) if u>.2 else 0; g=sets.setA('day',car={},lampswing=a); o=men(g,v=lerp((-6.2,-4.6),(-3.9,-6.6),ease(u)),vy=70,h=(-3.5,-2.6),hy=182,m=(-.5,-5.2),my=-100); reach(o['h'],'l',(-3.0,6.9,-4.7) if u<.35 else (-2.2,3.2,-3.2)); allin(g,o); return g,((-3.3,1.15,-11.6),(-3.0,4.75,-3.6),46),light('day',g)
def S13(u): # nose to nose: he lifts the nut
    g=sets.setA('day',car={},lampswing=12*np.sin(u*4.4*2.74+1.2)); o=men(g,v=(-3.55,-6.5),m=(-.55,-6.0),my=-98,h=None,vy=84,mp=6,vp=-7,mat=(-3.5,4.9,-6.5)); n=(o['m']['torso']@V([0,.42,-.75,1]))[:3]; reach(o['v'],'l',n+V([-.12,-.05,-.1])); allin(g,o,ch=False); 
    for s in(-1,1): bar(g,(o['m']['torso']@V([s*.36,1.0,-.42,1]))[:3],n,.035,.035,(200,190,160))
    g.cyl(n,.15,.07,(222,176,70),axis='x',n=6,em=.5); return g,(lerp((-2.0,4.35,-11.3),(-2.02,4.35,-10.9),u),(-2.05,4.3,-6.2),29),light('day',g)
def S14(u): # hidden: he looks at YOU
    g=sets.setA('day',car={},lampswing=12*np.sin(u*5*2.74)); o=men(g,v=(-5.2,-3.2),vy=170 if u<.3 else 196,h=(-8.3,-1.5),hy=150,m=(-.4,-5.4),my=-60,vat=(-6.6,4.4,-24),vp=-14+30*ease(min(1,max(0,(u-.3)/.15))),mat=(-5,4.6,-3)); 
    if u>.72: reach(o['v'],'r',(o['v']['head']@V([.55,.5,-.95,1]))[:3])
    allin(g,o); hide(g); return g,((-6.6,4.35,-24.7),(-5.3,4.55,-3.2),lerp((13.5,),(12,),u)[0]),light('day',g)
def S15(u): # click. only the door is left
    g=sets.setA('day',car={} if u<.7 else dict(x=-14),lampon=False); o=men(g,m=(-1.2,-4.8),my=0,v=lerp((-4.6,-1),(-3.0,5.6),u),vy=10,h=lerp((-9.6,-1.6),(-6.4,4.2),u),hy=20,vat=(-3,4.6,12),mat=(-3,4.6,9),d=False); allin(g,o,ch=False); k=light('day',g,lamp=False); k['amb']=(.012,.012,.018); return g,((-4.6,3.6,-21.5),(-2.4,4.6,0),36),k
def S16(u): # the light is back, his hand is not steady
    t=u*7; g=sets.setA('day',car=None); m=marcowork(.9); look(m,at=NUT if t<4.6 else EYE,roll=0 if t<4.6 else 6); draw(g,m,'marco',brow=6 if t<4.6 else -7); chain(g,m,.05*np.sin(t*3)); bar(g,hand(m,'r'),NUT,.12,.07,(176,180,186)); cam=(EYE,(1.2,3.85,-8.7),58); tip=fparm(g,cam); return g,cam,light('day',g,torch=(tip,tuple(NUT)))
def S17(u): # dusk, from across the street: the last time you see him
    sh=10.5-6*ease(min(1,max(0,(u-.5)/.4))); g=sets.setA('dusk',shutter=sh); m=stand((-.4,-1.8),0); reach(m,'r',(-1.9,6.6,-1.2) if u<.4 else (-1.2,min(6.6,sh),-.9)); draw(g,m,'marco'); return g,((0,4.9,41),(0,7.2,0),34),light('dusk',g)
def S18(u): g=sets.setA('night',shutter=4.5); return g,((0,4.9,41),(0,7.2,0),34),light('night',g)
def S19(u): # the bag
    g=sets.setA('night',shutter=4.5); y=stand((9.2,27.2),205); 
    for q in('torso','head','ra','la'): pass
    draw(g,y,'you'); g.box((7.6,.55,25.2),(1.1,1.2,.8),(176,140,96),r=(0,25,62)); g.cyl((6.6,.24,26.2),.24,.75,(190,40,34),axis='x',n=12,r=(0,40,0)); g.cyl((6.2,.24,24.7),.24,.75,(190,40,34),axis='x',n=12,r=(0,-20,0)); return g,((11.6,.55,30.4),(5.6,1.5,20),44),light('night',g)
def S20(u): # the car passes, you are the small one behind
    x=lerp((3.5,),(-9.5,),u)[0]; g=sets.setA('night',shutter=4.5,car=dict(x=x,z=25.6,lights=True)); y=stand((25,24.5),-90); draw(g,y,'you'); v=stand((x+2.9,25.2),-90); 
    for q in v:
        if q!='k': v[q][1,3]-=1.5
    draw(g,v,'vargo'); L=light('night',g); L['lights'].append(spot((x-8.5,2.2,25.6),(x-30,.5,26),(3,2.8,2.4),50,40)); return g,((-5.5,3.5,31.6),(2.2,3.3,24),46),L
def S21(u): # red or orange
    g=sets.setA('night',shutter=4.5,car=dict(x=-40-u*22,z=22,lights=True)); y=act('139_02',1.0,(13.0,23.4),-68 if u<.5 else -140); look(y,at=(-40,3,22) if u<.35 else (0,4,0)); draw(g,y,'you'); L=light('night',g); L['lights'].append(point((-31-u*22,2.2,22),(2.6,.2,.1),30,0)); return g,((22,3.4,27),(12.6,4.3,23.0),52),L
def S22(u): # too hot
    g=sets.setA('night',shutter=4.5,dead=(3,4,5) if u<.5 else (0,1,3,4,5,7,9)); y=act('104_13',1.2,(1.0,10.4),180,ref=1.2); reach(y,'r',(1.3,5.6,8.2)); draw(g,y,'you'); return g,((-3.2,1.2,20.5),(.2,7.0,0),52),light('night',g)
def S23(u): g=sets.setA('dawn',shutter=4.5); return g,((0,4.9,41),(0,7.2,0),34),light('dawn',g)
NC=V([-.9,.14,-6.9])
def nutchain(g,p,flat=True):
    p=V(p,float); g.cyl(p,.17,.09,(222,176,70),axis='y' if flat else 'z',n=6,em=.45); q=p.copy()
    for i in range(9): n=p+V([.22*np.cos(i*.9+.4)*(1+i*.13),-.05,.2*np.sin(i*.9)*(1+i*.13)]); bar(g,q,n,.04,.04,(176,170,150),em=.12); q=n
def S24(u): # you hold the light. alone
    g=sets.setA('dawn',shutter=4.5); rs=np.random.RandomState(3)
    for i in range(90): x,z=rs.uniform(-6,3),rs.uniform(-9.5,-4); g.box((x,.06,z),(rs.uniform(.1,.9),rs.uniform(.05,.25),rs.uniform(.1,.6)),(34,31,30) if i%3 else (70,66,62),r=(rs.uniform(-20,20),rs.uniform(0,180),0),tile=9)
    nutchain(g,NC); E=(-3.0,4.6,-3.0); cam=(E,lerp((-.2,2.2,-9),tuple(NC),ease(min(1,u*1.3))),58); tip=fparm(g,cam); k=light('dawn',g,torch=(tip,lerp((2.4,2.6,-8.8),tuple(NC),ease(min(1,u*1.25))),20)); k['amb']=(.02,.024,.032); k['lights'][0][7:10]=[.05,.06,.08]; k['fog']=((.05,.055,.065),.02); return g,cam,k
def S25(u): # it comes out of the ash
    g=sets.setA('dawn',shutter=4.5); rs=np.random.RandomState(3)
    for i in range(90): x,z=rs.uniform(-6,3),rs.uniform(-9.5,-4); g.box((x,.06,z),(rs.uniform(.1,.9),rs.uniform(.05,.25),rs.uniform(.1,.6)),(34,31,30) if i%3 else (70,66,62),r=(rs.uniform(-20,20),rs.uniform(0,180),0),tile=9)
    y=1.0+.7*ease(u); A=M4(rot(58,20,0),(-1.5,y+.95,-6.15)); g.box((0,0,0),(1,2,1),SK['you'],M=A,tile=.5); p=(A@V([.1,-1.05,-.3,1]))[:3]; n=p+V([0,-.75,0]); bar(g,p,n,.04,.04,(200,190,160),em=.2); g.cyl(n-V([0,.16,0]),.2,.1,(222,176,70),axis='z',n=6,em=.5,r=(0,30,0)); k=light('dawn',g,torch=((-2.6,3.4,-3.4),tuple(n),30)); k['amb']=(.02,.024,.032); k['fog']=((.05,.055,.065),.02); return g,((-1.1,1.35,-3.6),(-1.25,1.25,-6.4),34),k
def room(g,ph=0,am=1.0): L=[spot((3.2,9.5,-16),(-.5,1,1),(1.4,1.7,2.5),46,60,.5,1),point((6,6,-14),(1.6,.25,.2),22,0)]; L+= [point((1.2,2.5,-2.3),(.9*ph,1.15*ph,1.6*ph),12,1)] if ph else []; return dict(lights=L,amb=(.022*am,.026*am,.04*am),fog=((.02,.024,.036),.012),sky=(.035,.045,.075))
def sitter(): 
    y=act('22_03',3.0,(-1.0,-1.9),180,ref=3.0,lift=False); lo=y['torso'][1,3]
    for q in y:
        if q!='k': y[q][1,3]+=2.25-lo
    return y
def S26(u): # five fridays
    g=sets.setB(phone=False); y=sitter(); draw(g,y,'you',extra='nohood'); k=room(g); k['lights'].append(point((-4.2,6.6,3.6),(1.1,.75,.4),9,0)); return g,(lerp((-2.4,5.7,4.4),(1.4,4.7,5.0),ease(u)),lerp((-7,5.6,1.6),(-.6,3.9,-5),ease(u)),40),k
def S27(u): # the phone wakes up
    g=sets.setB(phone=u>.4); A=M4(rot(-64,-24,0),(.1,3.35,-1.2)); g.box((0,0,0),(1,2,1),SK['you'],M=A,tile=.5); p=(A@V([0,-1.0,.3,1]))[:3]; bar(g,p,p+V([.02,-.6,0]),.035,.035,(200,190,160),em=.15); g.cyl(p+V([.02,-.74,0]),.16,.08,(222,176,70),axis='z',n=6,em=.4); return g,((1.9,3.5,1.6),(.85,2.2,-2.0),32),room(g,1.0 if u>.4 else 0)
def S29(u): # up. the chain goes on
    g=sets.setB(phone=u<.6); y=act('140_06',1.0,(.5,-2.2),180); 
    if u<.6: reach(y,'r',(.95,5.0,-2.9)); reach(y,'l',(.05,5.0,-2.9))
    look(y,pitch=-14 if u<.6 else 0); draw(g,y,'you',extra='nohood' if u<.6 else None); return g,(lerp((.6,3.5,5.4),(.6,3.6,5.0),u),(.45,4.3,-5),40),room(g,1.0 if u<.6 else 0)
SH={k:v for k,v in globals().items() if k[0]=='S' and k[1:].isdigit()}
def frame(name,u,W=660,H=300): g,cam,k=SH[name](u); k=dict(k); return shot(g,cam=cam,W=W,H=H,**k)
if __name__=='__main__':
    J=[a.split('@') for a in sys.argv[2:]]; W,H=660,300; n=2; o=Image.new('RGB',((W+4)*n,(H+4)*((len(J)+n-1)//n)),(60,60,60)); F=ImageFont.truetype(paths.FONT,18)
    for i,j in enumerate(J):
        im=frame(j[0],float(j[1]) if len(j)>1 else 0,W,H); ImageDraw.Draw(im).text((6,2),j[0]+(' '+j[1] if len(j)>1 else ''),fill=(255,220,80),font=F); o.paste(im,((i%n)*(W+4),(i//n)*(H+4)))
    o.save(sys.argv[1]); print(o.size)
