"""sets.py: set A = Marco's shop, yard and street. set B = the back room. +z = street, x right seen from the street."""
from geo import *
CON=(118,112,104); BRK=(112,62,50); ASP=(58,60,66); STL=(120,124,130); DARK=(30,30,34)
def pickup(g,x=2.4,nose=-8.6,col=(74,122,118),burnt=False):
    if burnt: col=(44,38,36)
    z=lambda d:nose-d; tr=(150,150,150) if not burnt else (60,52,48)
    for s in(-1,1): g.box((x+s*3.05,2.75,z(2.6)),(.9,2.9,5.2),col); g.box((x+s*3.05,4.22,z(2.6)),(.96,.12,5.2),col)
    g.box((x,2.6,z(.35)),(5.2,2.4,.7),(60,60,62) if not burnt else (30,26,25)); g.box((x,3.98,z(.4)),(7,.42,.8),col); g.box((x,1.55,z(-.2)),(7.4,.7,.6),tr)
    for s in(-1,1): g.cyl((x+s*2.75,3.0,z(-.05)),.55,.2,(230,226,210) if not burnt else (40,36,34),axis='z',n=14)
    g.box((x,2.6,z(2.9)),(5.3,.5,4.6),(38,36,36)); g.box((x,3.25,z(2.9)),(2.3,1.25,3.0),(96,96,98) if not burnt else (50,44,42)); g.box((x,3.98,z(2.8)),(1.5,.3,2.2),(150,60,44) if not burnt else (52,42,38)); g.cyl((x+.1,4.05,z(1.5)),.7,.3,(40,40,42),n=14); g.box((x-1.75,3.3,z(1.6)),(.9,.9,1.1),(30,32,40)); g.box((x+1.8,3.35,z(3.5)),(.8,1.0,1.2),(48,48,52))
    g.box((x,3.0,z(8.1)),(7,2.9,6.0),col); g.box((x,5.7,z(8.4)),(6.3,2.3,4.6),col); g.box((x,5.7,z(6.0)),(5.7,1.8,.3),(28,36,42)); 
    for s in(-1,1): g.box((x+s*3.17,5.75,z(8.3)),(.08,1.6,3.6),(28,36,42))
    g.box((x,2.2,z(14.2)),(7,1.0,6.4),col)
    for s in(-1,1): g.box((x+s*3.3,3.4,z(14.2)),(.4,1.9,6.4),col); 
    g.box((x,3.4,z(17.2)),(7,1.9,.4),col)
    for d in(3.0,14.0):
        for s in(-1,1): g.cyl((x+s*3.15,1.3,z(d)),1.3,.95,(20,20,22),axis='x',n=16); g.cyl((x+s*3.66,1.3,z(d)),.6,.06,(150,150,150),axis='x',n=12)
def blackcar(g,x=-.5,z=10.6,yaw=0,lights=False,win=True):
    """length along x, nose to -x"""
    A=M4(rot(0,yaw,0),(x,0,z)); P=(16,16,20); c=lambda p,s,col=P,**k:g.box(p,s,col,M=A,tile=1.5,sp=k.pop('sp',.6),**k)
    c((0,1.95,0),(17,1.9,6.5)); c((-5.6,2.95,0),(5.6,.35,6.1)); c((6.4,2.95,0),(4,.4,6.1))
    if win: c((.9,3.9,0),(8.2,1.75,5.7),(18,20,25))
    else:
        c((.9,3.6,-2.75),(8.2,1.2,.1),(12,14,18)); c((.9,3.05,0),(8.2,.1,5.7),(14,14,16)); c((3.6,3.7,0),(.5,1.4,4.6),(30,24,22))
        for q in(-3.0,-.75,1.35,4.9): c((q,3.95,2.8),(.22,1.8,.14))
    c((.9,4.86,0),(7.6,.22,5.7))
    for s in(-1,1):
        if win or s<0: c((.9,3.85,s*2.9),(3.5,1.2,.06),(9,11,15),sp=1); c((-2.6,3.75,s*2.88),(2.2,1.1,.06),(9,11,15),sp=1); c((3.1,3.9,s*2.93),(.18,1.75,.05))
        c((0,2.45,s*3.27),(16.4,.09,.05),(170,170,172))
    c((-4.35,3.75,0),(.6,1.5,5.2),(9,11,15),r=(0,0,-38),sp=1); c((-8.6,1.95,0),(.2,.9,4.4),(120,120,124)); c((8.55,2.4,0),(.12,.5,5.9),(60,8,8))
    for s in(-1,1):
        c((-8.62,2.25,s*2.55),(.12,.6,1.1),(255,240,210),em=3 if lights else 0,sp=0); c((8.62,2.4,s*2.3),(.12,.5,1.5),(255,40,24) if lights else (110,14,12),em=2.2 if lights else 0,sp=0)
        for d in(-5.4,5.2): g.cyl((d,1.2,s*2.95),1.2,.8,(14,14,16),axis='z',n=18,M=A); g.cyl((d,1.2,s*3.37),.72,.05,(120,122,126),axis='z',n=14,M=A)
def knife(g,A,k=1.0): # Marco's shop knife as in takedown.md 13, scale 1.5: 1.85 long. handle +z, tip -z, edge -y
    b=lambda c,z_,col,**w: g.box(np.array(c)*k,np.array(z_)*k,col,M=A,tile=.5,shadow=False,**w)
    b((0,.015,-.42),(.032,.215,.84),(74,72,70)); b((0,-.055,-.42),(.026,.085,.84),(196,198,200)); b((0,.005,-.90),(.028,.150,.13),(120,120,120)); b((0,-.02,-1.00),(.022,.075,.09),(196,198,200)); b((0,0,.02),(.12,.33,.055),(176,136,72)); b((0,0,.32),(.135,.175,.56),(72,44,28)); b((0,0,.32),(.142,.03,.56),(120,60,36)); b((0,0,.70),(.155,.20,.22),(17,17,19)); b((0,0,.79),(.13,.165,.06),(30,30,33))
def cart(g,x=-2.6,z=-4.4,burnt=False):
    knife(g,M4(rot(0,205,90),(x+.92,3.115,z-.22))) # his shop knife, the taped end toward us
    g.cyl((x+.7,3.12,z+.6),.17,.04,(180,180,186),n=12,shadow=False); g.box((x+.95,3.11,z+.55),(.34,.04,.1),(190,170,90),r=(0,20,0),tile=9,shadow=False) # the shop keys
    for i in range(5): g.cyl((x-1.35+i*.27,3.16,z+.75),.1,.16,(150,152,158),n=8,shadow=False)
    c=(168,40,30) if not burnt else (58,40,36); g.box((x,1.75,z),(3.2,2.3,2.0),c); g.box((x,3.0,z),(3.4,.14,2.2),STL if not burnt else (70,64,60)); 
    for y in(1.05,1.65,2.25): g.box((x,y+.25,z-1.02),(3.0,.05,.04),(90,18,14)); 
    for a in(-1,1):
        for b in(-1,1): g.cyl((x+a*1.3,.3,z+b*.75),.3,.2,(20,20,22),axis='x',n=10)
    for a in(-1,1): g.box((x+a*1.72,3.2,z),(.06,.35,2.2),STL); g.box((x,3.2,z+a*1.1),(3.4,.35,.06),STL) if a>0 else None
SIGN={'M':'10001 11011 10101 10001 10001','A':'01110 10001 11111 10001 10001','R':'11110 10001 11110 10010 10001','C':'01111 10000 10000 10000 01111','O':'01110 10001 10001 10001 01110',"'":'00100 00100 00000 00000 00000','S':'01111 10000 01110 00001 11110','U':'10001 10001 10001 10001 01110','T':'11111 00100 00100 00100 00100',' ':'00000 00000 00000 00000 00000'}
def sign(g,on=1.0,col=(255,226,170),dead=()):
    x0=-6.1; tl=np.tan(np.radians(2.5)) # he hung it crooked
    i0=len(g.t)
    
    for i,ch in enumerate("MARCO'S AUTO"):
        w=1.36
        for r,row in enumerate(SIGN[ch].split()):
            for c,b in enumerate(row):
                if b=='1': g.box((x0+i*w+c*.22,12.35-r*.36-(x0+i*w+c*.22-1.95)*tl,7.4),(.23,.37,.2),col if on and i not in dead else (70,66,60),em=on if i not in dead else 0,tile=9,shadow=False)
    g.skip.append((i0,len(g.t))); g.sign=(on,tuple(col),tuple(dead))
X0,X1,DEEP,OPW,OPH=-8.05,11.95,26.0,6.55,8.6 # the real shop of the map: world = local + (18.05, 0, -60)
def setA(state='day',shutter=8.6,car=None,truck=True,lampswing=0,cartOn=True,lampon=True,dead=(3,9),fire=1.0,pole=True):
    g=Geo(); br=state in('dawn','tonight'); cartOn=cartOn and state in('day','dusk'); wl=(132,122,108) if not br else (38,34,32); fl=(104,100,96) if not br else (46,42,40); cx,w=(X0+X1)/2,X1-X0; shutter=min(shutter,OPH)
    wet=state in('night','dawn','tonight'); W=lambda k:k if wet else (.18 if state in('day','dusk') else 0)
    g.box((cx,-.5,-DEEP/2),(w,1,DEEP),fl,tile=1.0); g.box((cx,5,-DEEP-.5),(w,10,1),wl); g.box((X0-.5,5,-DEEP/2),(1,10,DEEP),wl); g.box((X1+.5,5,-DEEP/2),(1,10,DEEP),wl); g.box((cx,10.4,-DEEP/2),(w,.8,DEEP),(60,58,56))
    for z in(-5.9,-14,-21): g.box((cx,9.7,z),(w,.6,.5),(52,50,50))
    fc=(120,72,58) if not br else (70,52,46); g.box(((X0-OPW)/2,5,-.5),(-OPW-X0,10,1),fc); g.box(((OPW+6.85)/2,5,-.5),(6.85-OPW,10,1),fc); g.box((11.15,5,-.5),(1.6,10,1),fc); g.box((8.6,8.6,-.5),(3.5,2.8,1),fc); g.box((0,(OPH+10)/2,-.5),(2*OPW,10-OPH,1),fc); g.box((cx,20,-.5),(w,20,1),fc,tile=2.5)
    g.box((8.6,3.6,-.6),(3.5,7.2,.3),(64,78,84) if not br else (52,46,42)); 
    if br: 
        for i in range(4 if state=='tonight' else 0): g.box((8.6,1.3+i*1.5,.2),(4.4,1.0,.16),(128,108,80),r=(0,0,(-3,4,-2,3)[i]))
        for x,wd,h,y in((0,13.4,6.5,11.8),(1.5,10,9,14.5),(8.6,4.2,5,9.6)): g.box((x,y,.02),(wd,h,.03),(20,17,16),tile=2,shadow=False)
    for y in(13.5,19.5,25.5):
        for x in(-5,0,5,9.5): g.box((x,y,.05),(2.6,3.6,.12),(30,34,42),tile=9,shadow=False)
    # awning and the crooked sign on its front edge
    g.box((cx,10.3,3.6),(21,.16,7.4),(44,60,58) if not br else (30,30,30),r=(13,0,0),tile=1.8)
    sign(g,on=dict(day=.0,dusk=1.0,night=1.0,dawn=0,tonight=0)[state],col=(255,226,170) if state!='day' else (230,224,206),dead=() if state!='night' else dead)
    # sidewalk, kerb, road, far side
    g.box((-20,-.5,7.6),(180,1,15.2),(104,102,98) if state in('day','dawn') else (74,76,82),tile=1.5,sp=W(.5)); g.box((-20,-.4,15.4),(180,.95,.5),(120,118,112),tile=2,sp=W(.4)); g.box((-20,-1.1,30.3),(180,1,29.4),ASP,tile=1.8,sp=W(.8)); g.box((-20,-.5,52.5),(180,1,15),(92,92,92),tile=2.2,sp=W(.4))
    for x in range(-108,66,9): g.box((x,-.59,30),(3.6,.03,.3),(190,170,90),tile=9)
    for x,wd,h,c in((-18,20,30,(112,70,58)),(-38,20,30,(150,140,120)),(-60,24,28,(100,88,80)),(-85,26,24,(104,70,58)),(22,20,30,(150,142,124)),(42,20,30,(150,140,120))): g.box((x,h/2,-8),(wd,h,16),c,tile=3)
    for x,wd,h,c in((-35.5,21,40,(112,66,54)),(-60,28,30,(120,112,104)),(-88,28,34,(104,70,60)),(14.5,51,30,(150,140,122)),(52,24,30,(110,104,98))): g.box((x,h/2,68),(wd,h,16),c,tile=3,shadow=False)
    g.box((-18,17,150),(16,34,4),(60,56,56),tile=6,shadow=False)
    rs=np.random.RandomState(4)
    for zz,rng in((.12,range(-96,-9,6)),(59.9,list(range(-96,-26,6))+list(range(-7,62,6)))):
        for x in rng:
            for y in(5.5,14,21):
                on=state in('night','dusk','tonight') and rs.rand()<.26; g.box((x,y,zz),(2.4,3.4,.12),(255,206,130) if on else (30,34,42),em=.85 if on else 0,tile=9,shadow=False)
    if state in('night','dusk','tonight'): g.box((-23,14,62),(.5,9,2.2),(255,58,44),em=1.8,tile=9,shadow=False)
    for x,z,s_ in(((14.0,16.2,1),) if pole else ())+((-44,44.4,-1),(-82,16.2,1)): g.cyl((x,10,z),.2,21,(40,40,44),n=8); g.box((x,20.6,z+s_*2.4),(.4,.25,5),(40,40,44)); on=state in('night','dusk','tonight'); g.box((x,20.4,z+s_*4.6),(.7,.16,1.4),(255,214,150) if on else (200,200,196),em=1.6 if on else 0,tile=9,shadow=False)
    # shutter, built of slats
    n=int(round((OPH-shutter)/.43))
    for i in range(n): b_=state=='dawn' and i in(n-1,n-2,n-4); g.box((0,OPH-.215-i*.43-(.10 if b_ else 0),-.75+(.12 if b_ else 0)),(2*OPW,.40,.16),(112,116,122) if not br else (62,56,54),tile=2.5,r=(0,0,(1.6,-1.0,0,.9)[n-1-i]) if b_ else (0,0,0))
    g.box((0,9.3,-1.5),(2*OPW+.6,1.2,1.3),(90,92,98))
    if truck: q=Geo(); pickup(q,burnt=br); merge(g,q,.76,(2.4,0,-8.6))
    if cartOn: cart(g,x=-3.4,burnt=br)
    # left wall: board with tools. right: bench. back: shelf, tyres. column with the calendar
    g.box((X0+.08,5.6,-7.5),(.14,3.6,8),(150,120,80) if not br else (36,30,27)); 
    for i in range(9): g.box((X0+.24,5.2+(i%3)*.8,-10.9+i*.85),(.1,.9,.16),(60,62,68) if i%2 else (150,40,30),tile=9)
    wd=(122,90,58) if not br else (40,32,28); g.box((10.5,3.0,-13.5),(2.8,.3,9),wd); g.box((10.7,1.4,-13.5),(2.2,.2,8.6),wd); g.box((11.2,3.7,-11),(1.0,.8,1.8),(40,42,46))
    for z in(-9.3,-17.7): g.box((9.3,1.5,z),(.3,3,.3),(50,70,100))
    for i in range(4): g.cyl((-7.0,.36+i*.7,-22.9),1.0,.66,(22,22,24),n=16)
    for x in(-4.3,4.6): g.box((x,4.9,-25.2),(.25,9.8,.25),(56,66,92))
    for y in(2.4,5.2,8.0): g.box((.15,y,-25.2),(8.9,.18,1.4),(70,74,84))
    g.box((8.4,5,-5.9),(1.6,10,1.6),(96,92,84) if not br else (44,40,38)); g.box((7.57,5.2,-5.9),(.05,2.2,1.5),(236,230,214) if not br else (60,50,44),tile=9,shadow=False)
    if not br:
        for r_ in range(5):
            for c_ in range(7): g.box((7.53,5.62-r_*.33,-6.5+c_*.19),(.04,.06,.09),(120,116,108),tile=9,shadow=False)
            if r_<4:
                for q in(45,-45): g.box((7.51,5.62-r_*.33,-5.55),(.05,.3,.06),(200,40,28),r=(q,0,0),tile=9,shadow=False)
        g.box((7.53,6.05,-5.9),(.04,.3,1.4),(60,70,90),tile=9,shadow=False)
    if state=='night':
        rs2=np.random.RandomState(9)
        for i in range(40):
            x=rs2.uniform(X0+1,X1-1); z=rs2.uniform(-25,-13); h=rs2.uniform(3.5,8.5)*fire; g.box((x,h/2,z),(rs2.uniform(1,3),h,.2),(255,int(rs2.uniform(90,190)),int(rs2.uniform(10,60))),em=rs2.uniform(.9,2.4)*fire,tile=9,shadow=False)
        for i in range(n): g.box((0,OPH-.43-i*.43,-.65),(2*OPW-.3,.05,.05),(255,150,50),em=1.6*fire,tile=9,shadow=False)
    if state=='dawn': g.box((-3.4,.015,-4.4),(3.1,.02,1.9),(128,122,114),tile=.6,shadow=False)
    if state=='tonight':
        for i,(x,h) in enumerate(((7.6,.7),(8.0,.45),(9.2,.6),(9.8,.35))): g.cyl((x,h/2,1.5+i%2*.3),.14,h,(226,216,190),n=10); g.box((x,h+.14,1.5+i%2*.3),(.09,.22,.09),(255,200,90),em=2.4,tile=9,shadow=False)
        g.box((-3.05,.9,.05),(.7,.8,.35),(200,186,130),tile=9,sp=.6)
    L=M4(rot(0,0,lampswing),(-3.4,9.6,-5.2)); g.cyl((0,-1.2,0),.05,2.4,(20,20,22),M=L,n=6); g.cyl((0,-2.6,0),1.0,.65,(52,70,60),M=L,n=16,r2=.25,shadow=False); g.cyl((0,-2.9,0),.38,.28,(255,224,160),M=L,n=12,em=2.2 if lampon and state in('day','dusk') else 0,shadow=False)
    g.lamp=(L@np.array([0,-3.05,0,1]))[:3]
    if car is not None: q=Geo(); a=dict(car); X,Z,Yw=a.pop('x',-.5),a.pop('z',10.2),a.pop('yaw',0); Y=a.pop('y',0); blackcar(q,0,0,0,**a); merge(g,q,.9,(0,0,0),M4(rot(0,Yw,0),(X,Y,Z)))
    return g
def setB(phone=True,door=0):
    g=Geo(); w=(92,84,76); g.box((0,-.5,0),(14,1,12),(70,60,52)); g.box((0,4.5,-6.5),(14,9,1),w) if False else None
    g.box((-4.6,4.5,-6.25),(4.8,9,.5),w); g.box((5.0,4.5,-6.25),(4.0,9,.5),w); g.box((.4,1.4,-6.25),(5.2,2.8,.5),w); g.box((.4,8.0,-6.25),(5.2,2.0,.5),w)
    g.box((-7.25,4.5,0),(.5,9,12),w); g.box((7.25,4.5,0),(.5,9,12),w); g.box((0,9.25,0),(14,.5,12),(54,50,48)); 
    for x in(-2.2,.4,3.0): g.box((x,4.9,-6.2),(.16,4.2,.2),(40,36,34)); 
    g.box((.4,4.9,-6.2),(5.2,.16,.2),(40,36,34))
    g.box((-3.4,.55,-3.6),(6.2,1.1,3.4),(86,92,104)); g.box((-5.9,1.25,-3.6),(1.1,.4,2.6),(186,182,172)); g.box((-2.6,1.16,-3.4),(4.2,.14,3.3),(62,70,60))
    g.box((1.2,.95,-2.6),(1.9,1.9,1.9),(126,96,60)); g.box((1.2,1.93,-2.35),(.42,.05,.8),(20,20,24)); 
    if phone: g.box((1.2,1.965,-2.35),(.36,.02,.72),(210,230,255),em=2.0,tile=9,shadow=False)
    g.cyl((.65,2.2,-3.05),.2,.55,(200,196,188),n=10)
    # wall with papers (left wall)
    g.box((-6.96,5.6,1.8),(.04,2.6,1.9),(226,218,198),tile=9); g.box((-6.96,5.5,-.6),(.04,2.0,2.6),(206,202,190),tile=9); g.box((-6.95,5.9,-.6),(.05,.35,2.2),(40,38,36),tile=9); g.box((-6.96,5.7,4.0),(.04,1.7,1.5),(150,120,90),tile=9)
    return g
