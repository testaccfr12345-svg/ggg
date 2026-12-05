import numpy as np, math, random
from PIL import Image, ImageDraw, ImageFont
N=64; D='/home/user/ggg/the-horizon/design/shop_icons/'
OL=(30,22,40)
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
BY=np.tile(B4,(N//4,N//4))
YY,XX=np.indices((N,N))
def M(fn):
    m=Image.new('L',(N,N),0); fn(ImageDraw.Draw(m)); return np.array(m)>0
def sh(m,dy,dx):
    r=np.zeros_like(m)
    ys=slice(max(dy,0),N+min(dy,0)); yd=slice(max(-dy,0),N+min(-dy,0))
    xs=slice(max(dx,0),N+min(dx,0)); xd=slice(max(-dx,0),N+min(-dx,0))
    r[ys,xs]=m[yd,xd]; return r
def dil(m,e=False):
    r=m|sh(m,1,0)|sh(m,-1,0)|sh(m,0,1)|sh(m,0,-1)
    if e: r|=sh(m,1,1)|sh(m,-1,-1)|sh(m,1,-1)|sh(m,-1,1)
    return r
def dist(m,dy,dx,K=20):
    d=np.full((N,N),K,float)
    for k in range(K,0,-1): d[m&~sh(m,dy*k,dx*k)]=k
    return d
def ramp_px(m,ramp,mode='diag',bias=0.0,amp=0.55):
    n=len(ramp)
    tl=dist(m,1,1); br=dist(m,-1,-1); tp=dist(m,1,0); bt=dist(m,-1,0); lf=dist(m,0,1); rt=dist(m,0,-1)
    td=(tl-.5)/np.maximum(tl+br-1,1); tv=(tp-.5)/np.maximum(tp+bt-1,1); th=(lf-.5)/np.maximum(lf+rt-1,1)
    t={'diag':.45*td+.4*tv+.15*th,'vert':tv,'flat':np.full((N,N),.5)}[mode]
    f=(1-t)*(n-1)+bias+(BY-.5)*amp
    idx=np.clip(np.floor(f+.5),0,n-1).astype(int)
    return idx
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def grad_sky(cols):
    img=np.zeros((N,N,3),np.uint8); n=len(cols)
    f=YY/(N-1)*(n-1)+(BY-.5)*0.9
    idx=np.clip(np.floor(f+.5),0,n-1).astype(int)
    for i,c in enumerate(cols): img[idx==i]=c
    return img
class Icon:
    def __init__(s,sky):
        s.img=grad_sky(sky); s.sub=np.zeros((N,N),bool)
    def put(s,m,c): s.img[m]=c
    def blend(s,m,c,a):
        s.img[m]=(s.img[m]*(1-a)+np.array(c)*a).astype(np.uint8)
    def part(s,m,ramp,mode='diag',bias=0,outline=True,sub=True,ol=OL,amp=.55):
        if outline:
            o=dil(m)&~m; s.img[o]=ol
            if sub: s.sub|=o
        idx=ramp_px(m,ramp,mode,bias,amp)
        for i,c in enumerate(ramp): s.img[m&(idx==i)]=c
        if sub: s.sub|=m
    def outline(s,m):
        o=dil(m)&~m; s.img[o]=OL; s.sub|=o
    def px(s,pts,c):
        for x,y in pts:
            if 0<=x<N and 0<=y<N: s.img[y,x]=c
    def save(s,name):
        w=dil(dil(s.sub),True)&~s.sub; s.img[w]=(255,255,255)
        rr=M(lambda d:d.rounded_rectangle((0,0,N-1,N-1),7,fill=1))
        er=~dil(~rr); img=s.img.copy(); img[rr&~er]=(20,16,28)
        a=np.where(rr,255,0).astype(np.uint8)
        Image.fromarray(np.dstack([img,a]),'RGBA').resize((512,512),Image.NEAREST).save(D+name+'.png')

R=dict(
grass=[(34,86,62),(50,124,64),(84,166,68),(136,202,78),(190,230,110)],
dirt=[(52,30,42),(88,52,46),(130,80,54),(172,114,70),(204,150,96)],
sand=[(176,136,96),(220,190,130),(240,220,164)],
stone=[(48,50,70),(82,86,104),(124,128,142),(168,172,178),(214,216,214)],
gold=[(110,52,34),(170,96,32),(226,152,38),(250,204,74),(255,240,160)],
wood=[(64,34,40),(108,62,46),(156,100,58),(198,142,80),(228,186,116)],
red=[(84,22,46),(142,36,52),(204,62,58),(238,110,84)],
purp=[(34,22,74),(66,40,128),(108,72,192),(150,118,232),(202,182,255)],
lav=[(84,64,150),(134,114,206),(186,170,240),(230,222,255),(255,255,255)],
leaf=[(22,70,56),(34,112,62),(66,158,66),(116,198,78),(178,232,116)],
cream=[(150,120,96),(204,184,150),(236,224,196),(252,246,230)],
cloud=[(160,186,232),(204,220,246),(238,244,252),(255,255,255)],
iron=[(40,40,58),(80,82,100),(130,134,150),(190,196,206),(240,242,246)],
)
SKY=[(70,128,222),(92,154,236),(122,182,244),(162,210,250),(200,232,255)]
DUSK=[(28,22,70),(56,38,104),(106,58,128),(170,88,130),(230,136,120)]
NIGHT=[(16,12,44),(30,20,72),(52,32,106),(80,50,140),(110,72,170)]
SUN=[(246,120,86),(250,150,92),(252,182,110),(254,212,140),(255,236,180)]
CL=R['cloud']
def cloud(ic,blobs):
    m=M(lambda d:[d.ellipse((x-r,y-r,x+r,y+r),fill=1) for x,y,r in blobs])
    ic.part(m,CL,'vert',bias=-.4,outline=True,sub=False,ol=(150,176,226),amp=.4)
def stars(ic,pts,c=(255,244,196)):
    for x,y,big in pts:
        ic.px([(x,y)],(255,255,255))
        if big: ic.px([(x+1,y),(x-1,y),(x,y+1),(x,y-1)],c)
def sea(ic,top=50):
    for y in range(top,N):
        for x in range(N):
            c=(52,112,200) if y>top+1 else (96,164,236)
            if y==top: c=(150,206,248)
            if y>top+1 and ((x*7+y*13)%17==0): c=(100,166,236)
            ic.img[y,x]=c
    for y in range(top+3,N,3):
        for x in range(N):
            if (x+y*5)%14<3: ic.img[y,x]=(80,148,226)
def foam(ic,cx,y,w):
    m=M(lambda d:d.ellipse((cx-w-4,y-3,cx+w+4,y+3),fill=1))
    e=m&~sh(m,0,0); fm=m&((BY>.35)|~dil(~m))
    ic.put(m&(BY>.45),(220,238,252)); ic.put(m&~dil(~m)&(BY>.2),(255,255,255))
def sea_island(ic,cx,ty,w,h=6,depth=6):
    foam(ic,cx,ty+depth+h-2,w)
    side=M(lambda d:[d.ellipse((cx-w,ty-h+k,cx+w,ty+h+k),fill=1) for k in range(depth+1)])
    top=M(lambda d:d.ellipse((cx-w,ty-h,cx+w,ty+h),fill=1))
    ic.part(side|top,R['dirt'],'diag',outline=True)
    sand=M(lambda d:d.ellipse((cx-w,ty-h+2,cx+w,ty+h+2),fill=1))&~sh(top,-0,0)
    ic.part(sand|top,R['sand'],'flat',outline=False)
    ic.part(top,R['grass'],'diag',outline=False,bias=-.2)
    random.seed(cx*7+ty)
    for i in range(10):
        x=random.randint(cx-w+3,cx+w-3)
        yb=ty+int(h*math.sqrt(max(0,1-((x-cx)/w)**2)))
        ic.px([(x,yb),(x,yb+1)],R['grass'][2])
    for i in range(7):
        x=random.randint(cx-w+4,cx+w-4); y=random.randint(ty-h+2,ty+h-3)
        if top[y,x]: ic.px([(x,y),(x-1,y-1)],R['grass'][4]); ic.px([(x+1,y-1)],R['grass'][3])
    for i in range(6):
        x=random.randint(cx-w+3,cx+w-3); y=ty+h+random.randint(1,depth)
        if side[y,x] and not top[y,x] and not sand[y,x]: ic.px([(x,y)],R['dirt'][0])
    ic.outline(side|top)
    return top
def float_island(ic,cx,ty,w,h=4,depth=None):
    depth=depth or int(w*1.1)
    top=M(lambda d:d.ellipse((cx-w,ty-h,cx+w,ty+h),fill=1))
    cone=M(lambda d:d.polygon([(cx-w,ty),(cx+w,ty),(cx+w//2,ty+depth*2//3),(cx+2,ty+depth),(cx-1,ty+depth),(cx-w//2,ty+depth*2//3)],fill=1))
    ic.part(cone|top,R['dirt'],'diag')
    rim=M(lambda d:d.ellipse((cx-w,ty-h+2,cx+w,ty+h+2),fill=1))
    ic.part(rim|top,R['grass'],'flat',outline=False,bias=.6)
    ic.part(top,R['grass'],'diag',outline=False,bias=-.2)
    random.seed(cx+ty*3)
    for i in range(6):
        x=random.randint(cx-w+3,cx+w-3); y=random.randint(ty+h+2,ty+depth*2//3)
        if cone[y,x] and cone[y+1,x]: ic.px([(x,y),(x+1,y)],R['dirt'][0]); ic.px([(x,y-1)],R['dirt'][3])
    for i in range(5):
        x=random.randint(cx-w+3,cx+w-3); y=random.randint(ty-h+1,ty+h-2)
        if top[y,x]: ic.px([(x,y),(x-1,y-1)],R['grass'][4])
    ic.outline(cone|top)
def tree(ic,x,y,s=1):
    ic.part(M(lambda d:d.rectangle((x-1,y-4*s,x+1,y),fill=1)),R['wood'],'diag')
    ic.part(M(lambda d:(d.ellipse((x-5*s,y-12*s,x+5*s,y-3*s),fill=1),d.ellipse((x-3*s,y-15*s,x+3*s,y-8*s),fill=1))),R['leaf'],'diag')
FONT={'2':['111','001','111','100','111'],'x':['000','101','010','101','000'],
'A':['010','101','111','101','101'],'U':['101','101','101','101','111'],'T':['111','010','010','010','010'],'O':['111','101','101','101','111']}
def text(ic,s,x,y,c,sc=1,hi=None):
    for ch in s:
        g=FONT[ch]
        for j,row in enumerate(g):
            for i,b in enumerate(row):
                if b=='1':
                    if hi: ic.img[y+j*sc+sc:y+j*sc+2*sc,x+i*sc:x+i*sc+sc]=hi
        for j,row in enumerate(g):
            for i,b in enumerate(row):
                if b=='1': ic.img[y+j*sc:y+j*sc+sc,x+i*sc:x+i*sc+sc]=c
        x+=(len(g[0])+1)*sc
def badge(ic,cx,cy,r,s,sc=2):
    ic.part(M(lambda d:d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=1)),R['gold'],'diag')
    ic.part(M(lambda d:d.ellipse((cx-r+3,cy-r+3,cx+r-3,cy+r-3),fill=1)),R['gold'][1:4][::-1][::-1],'diag',outline=False,bias=.4)
    w=(sum(len(FONT[c][0])+1 for c in s)-1)*sc
    text(ic,s,cx-w//2+1,cy-5*sc//2,OL,sc,hi=R['gold'][4])
def cube(ic,cx,cy,s,top,side,kind=''):
    T=M(lambda d:d.polygon([(cx,cy-s//2),(cx+s,cy),(cx,cy+s//2),(cx-s,cy)],fill=1))
    L=M(lambda d:d.polygon([(cx-s,cy),(cx,cy+s//2),(cx,cy+s//2+s),(cx-s,cy+s)],fill=1))&~T
    Rr=M(lambda d:d.polygon([(cx+s,cy),(cx,cy+s//2),(cx,cy+s//2+s),(cx+s,cy+s)],fill=1))&~T&~L
    ic.part(L,side,'flat',bias=0,outline=False); ic.part(Rr,side,'flat',bias=1.2,outline=False); ic.part(T,top,'flat',bias=-1.2,outline=False)
    if kind=='grass':
        for x in range(cx-s,cx+s+1):
            for k in range(2+(x%3==0)):
                yy=(cy+abs(x-cx)//2 if True else 0)
                y=cy+ (s//2 - abs(x-cx)//2) +k
                if (L|Rr)[y,x]: ic.img[y,x]=R['grass'][2 if x<cx else 1]
    if kind=='stone':
        ic.px([(cx-s+2,cy+3),(cx-s+3,cy+3),(cx+3,cy+5),(cx+2,cy+6),(cx-2,cy-1)],R['stone'][1])
    if kind=='gold':
        ic.px([(cx-s+2,cy+s-1),(cx-s+3,cy+s-2),(cx-s+4,cy+s-3)],R['gold'][4])
    ic.outline(T|L|Rr); return T|L|Rr
def sparkle(ic,x,y,r=2,c=(255,250,220)):
    pts=[(x,y)]+[(x+k,y) for k in range(-r,r+1)]+[(x,y+k) for k in range(-r,r+1)]
    ic.px(pts,c); ic.px([(x,y)],(255,255,255))

# ---------- Creative World
ic=Icon(SKY); cloud(ic,[(6,14,6),(14,10,7),(22,14,5),(12,16,5)]); cloud(ic,[(50,30,4),(56,28,5),(61,31,4)])
stars(ic,[(40,6,1),(58,14,1),(4,32,0)]); sea(ic,52)
top=sea_island(ic,30,44,24,6,5)
ic.part(M(lambda d:d.rectangle((14,30,30,43),fill=1)),R['wood'],'flat',bias=-.3)
for y in range(33,43,3): ic.px([(x,y) for x in range(15,30)],R['wood'][1])
ic.part(M(lambda d:d.rectangle((20,36,24,43),fill=1)),[(40,26,40),(60,36,46)],'flat')
ic.part(M(lambda d:d.polygon([(11,31),(22,21),(33,31)],fill=1)),R['red'],'diag')
ic.part(M(lambda d:d.rectangle((26,32,29,35),fill=1)),[(120,190,240),(170,220,250)],'diag',outline=True)
cube(ic,46,14,7,R['grass'],R['dirt'],'grass'); cube(ic,33,8,5,R['stone'],R['stone'],'stone'); cube(ic,55,30,4,R['gold'],R['gold'],'gold')
h=M(lambda d:d.line((38,52,50,34),fill=1,width=3)); ic.part(h,R['wood'],'diag')
ic.part(M(lambda d:d.polygon([(44,32),(53,27),(57,34),(48,39)],fill=1)),R['iron'],'diag')
sparkle(ic,24,12); sparkle(ic,58,44,1)
ic.save('creative')

# ---------- Death Beacon
ic=Icon(DUSK); stars(ic,[(6,6,1),(52,8,1),(12,22,0),(58,24,1),(4,40,0),(56,40,0),(20,4,0)])
cloud(ic,[(4,44,4),(10,46,4)]); sea(ic,52)
for w,a in ((9,.25),(7,.45),(5,.7),(3,.95)):
    m=M(lambda d:d.rectangle((32-w,0,31+w,38),fill=1))
    ic.blend(m&(BY<a+.25),(255,236,176),min(1,a+.1))
ic.put(M(lambda d:d.rectangle((30,0,33,38),fill=1)),(255,252,236))
sea_island(ic,32,46,24,6,4)
ic.blend(M(lambda d:d.ellipse((14,40,50,50),fill=1))&(BY<.6),(255,232,150),.55)
g=M(lambda d:(d.ellipse((21,17,43,37),fill=1),d.rectangle((21,27,43,46),fill=1)))
ic.part(g,R['stone'],'diag')
ic.part(M(lambda d:d.rectangle((19,44,45,47),fill=1)),R['stone'],'vert',bias=.5)
cr=M(lambda d:(d.rectangle((31,22,33,38),fill=1),d.rectangle((26,26,38,28),fill=1)))
ic.put(sh(cr,1,1)&g,R['stone'][4]); ic.put(cr,R['stone'][0])
ic.px([(23,40),(24,41),(25,40),(40,30),(41,31),(23,33)],R['grass'][2]); ic.px([(22,41),(24,42),(41,32)],R['grass'][1])
for x,y in ((28,10),(36,6),(34,14),(29,2)): ic.px([(x,y)],(255,255,255))
ic.save('beacon')

# ---------- Infinite Worlds
ic=Icon(SKY); cloud(ic,[(4,36,5),(10,38,4)]); cloud(ic,[(54,52,5),(60,50,5),(48,54,4)]); cloud(ic,[(56,22,3),(60,21,4)])
stars(ic,[(6,8,1),(58,6,1),(50,32,0),(8,52,0)])
float_island(ic,16,44,11); tree(ic,14,44)
float_island(ic,48,40,12); tree(ic,51,40,1)
float_island(ic,32,26,10); tree(ic,30,26)
inf=M(lambda d:(d.ellipse((15,2,32,15),outline=1,width=4),d.ellipse((31,2,48,15),outline=1,width=4)))
ic.part(inf,R['gold'],'diag')
sparkle(ic,10,20); sparkle(ic,54,14,1)
ic.save('worlds')

# ---------- 2 Genetics
ic=Icon(NIGHT); stars(ic,[(6,8,1),(56,40,1),(8,48,0),(52,58,0),(14,28,0),(58,28,0),(6,60,1)])
ic.blend(M(lambda d:d.ellipse((6,6,58,58),fill=1))&(BY<.5),(150,100,230),.35)
pts=[(y,math.sin(y*.15-.2)) for y in range(5,60)]
def strand(sign,front,ramp):
    return M(lambda d:[d.ellipse((32+sign*12*s-2,y-2,32+sign*12*s+2,y+2),fill=1) for y,s in pts if ((math.cos(y*.15-.2)*sign)>0)==front])
ic.part(strand(1,False,0),R['purp'],'diag',bias=.8); ic.part(strand(-1,False,0),R['lav'],'diag',bias=1.4)
for j,y in enumerate(range(8,58,5)):
    a=math.sin(y*.15-.2)
    if abs(a)<.3: continue
    x1,x2=sorted((32+12*a,32-12*a)); xm=(x1+x2)/2
    ic.part(M(lambda d:d.line((x1,y,xm,y),fill=1,width=2)),R['gold'],'vert',bias=.3)
    ic.part(M(lambda d:d.line((xm+1,y,x2,y),fill=1,width=2)),[(110,30,70),(196,60,110),(246,110,150),(255,180,200)],'vert',bias=.3)
ic.part(strand(1,True,0),R['purp'],'diag'); ic.part(strand(-1,True,0),R['lav'],'diag')
badge(ic,50,13,11,'2'); sparkle(ic,10,18); sparkle(ic,54,50,1)
ic.save('dna')

# ---------- Genetics Book
ic=Icon(NIGHT); stars(ic,[(5,6,1),(58,10,1),(6,56,0),(58,56,1),(56,30,0),(4,30,0)])
ic.blend(M(lambda d:d.ellipse((4,4,60,60),fill=1))&(BY<.5),(150,100,230),.35)
CV=[(16,9),(46,6),(48,50),(18,53)]
pg=M(lambda d:d.polygon([(x+3,y+3) for x,y in CV],fill=1)); ic.part(pg,R['cream'],'vert')
for k in (1,3): ic.px([(x,int(53+k-(x-18)*3/30)) for x in range(20,51)],R['cream'][0])
cv=M(lambda d:d.polygon(CV,fill=1))
ic.part(cv,R['purp'],'diag',bias=-.3)
sp=M(lambda d:d.polygon([(13,10),(18,9),(20,53),(15,55)],fill=1)); ic.part(sp,R['purp'],'diag',bias=1.2)
for y in (16,30,44): ic.px([(15+(y-10)//9+i,y) for i in range(4)],R['gold'][3])
fr=M(lambda d:d.ellipse((23,16,45,40),outline=1,width=2)); ic.part(fr,R['gold'],'diag',outline=False)
for y in range(18,39):
    s=math.sin(y*.32)
    for sg,c in ((1,R['lav'][3]),(-1,R['gold'][3])):
        x=int(round(34+sg*5*s)); ic.px([(x,y),(x+1,y)],c if (math.cos(y*.32)*sg>0) else lerp(c,R['purp'][1],.5))
for y in range(20,38,4): ic.px([(x,y) for x in range(int(34-5*abs(math.sin(y*.32)))+1,int(35+5*abs(math.sin(y*.32))))],R['gold'][2])
for x,y in ((17,10),(46,5),(50,46),(20,52)): pass
ic.part(M(lambda d:d.polygon([(40,51),(44,50),(45,61),(43,59),(41,61)],fill=1)),R['red'],'diag')
sparkle(ic,52,18); sparkle(ic,10,40,1)
ic.save('book')

# ---------- Auto spin
ic=Icon(SUN); cloud(ic,[(6,52,5),(12,54,5),(18,56,4)]); cloud(ic,[(52,8,4),(58,7,5)])
stars(ic,[(8,8,1),(56,56,1),(58,24,0)])
ar=M(lambda d:(d.arc((6,6,58,58),205,300,fill=1,width=5),d.arc((6,6,58,58),25,120,fill=1,width=5)))
for a in (300,120):
    t=math.radians(a); ex,ey=32+24*math.cos(t),32+24*math.sin(t); tx,ty=-math.sin(t),math.cos(t)
    ar|=M(lambda d:d.polygon([(ex+tx*8,ey+ty*8),(ex+math.cos(t)*6,ey+math.sin(t)*6),(ex-math.cos(t)*6,ey-math.sin(t)*6)],fill=1))
ic.part(ar,[(196,150,120),(236,212,180),(252,242,222),(255,255,255)],'diag',bias=-.4)
ic.part(M(lambda d:d.ellipse((14,14,50,50),fill=1)),R['gold'],'diag')
inner=M(lambda d:d.ellipse((19,19,45,45),fill=1)); ring=dil(inner)&~inner
ic.put(ring&(YY+XX<64),R['gold'][1]); ic.put(ring&(YY+XX>=64),R['gold'][4])
ic.part(inner,R['gold'],'diag',outline=False,bias=.5)
text(ic,'AUTO',24,29,R['gold'][0],1,hi=R['gold'][4])
ic.px([(20,26),(21,24),(22,22),(23,21)],(255,255,240))
sparkle(ic,52,44); sparkle(ic,12,22,1)
ic.save('spin')

# ---------- 2x Luck
ic=Icon(SKY); cloud(ic,[(6,12,5),(13,9,6),(20,12,4)]); cloud(ic,[(54,30,4),(60,28,5)])
stars(ic,[(56,8,1),(4,32,0),(40,4,1)])
hill=M(lambda d:d.ellipse((-14,48,78,96),fill=1)); ic.part(hill,R['grass'],'vert',outline=True,sub=False,bias=-.4)
random.seed(4)
for i in range(14):
    x=random.randint(2,61); y=random.randint(50,62)
    if hill[y,x] and hill[y-1,x]: ic.px([(x,y),(x+1,y-1),(x-1,y-1)],R['grass'][4] if i%2 else R['grass'][1])
st=M(lambda d:d.line((31,30,33,40,37,50,42,58),fill=1,width=3,joint='curve')); ic.part(st,R['leaf'],'diag')
cx,cy=30,25
for dx,dy in ((0,-1),(1,0),(0,1),(-1,0)):
    px_,py_=-dy,dx; c1=(cx+dx*10+px_*5,cy+dy*10+py_*5); c2=(cx+dx*10-px_*5,cy+dy*10-py_*5)
    lm=M(lambda d:(d.ellipse((c1[0]-6,c1[1]-6,c1[0]+6,c1[1]+6),fill=1),d.ellipse((c2[0]-6,c2[1]-6,c2[0]+6,c2[1]+6),fill=1),d.polygon([(cx+dx,cy+dy),(c1[0]+dx*3+px_*5,c1[1]+dy*3+py_*5),(c2[0]+dx*3-px_*5,c2[1]+dy*3-py_*5)],fill=1)))
    ic.part(lm,R['leaf'],'diag')
    vein=M(lambda d:d.line((cx+dx*3,cy+dy*3,cx+dx*13,cy+dy*13),fill=1,width=1))&lm
    ic.put(vein,R['leaf'][4])
    hl=M(lambda d:d.ellipse((c1[0]-3+dx-1,c1[1]-3-1,c1[0]-1,c1[1]-1),fill=1))&lm
    ic.put(hl&(BY<.5),R['leaf'][4])
ic.part(M(lambda d:d.ellipse((cx-2,cy-2,cx+2,cy+2),fill=1)),R['leaf'],'diag',bias=1)
badge(ic,50,50,12,'2x'); sparkle(ic,10,40); sparkle(ic,52,14,1)
ic.save('luck')

# ---------- Starter Kit
ic=Icon(SKY); cloud(ic,[(6,10,5),(13,7,6),(20,10,4)]); cloud(ic,[(56,40,4),(61,38,5)])
stars(ic,[(58,6,1),(4,36,1),(34,4,0)])
ground=M(lambda d:d.ellipse((-6,50,70,80),fill=1)); ic.part(ground,R['grass'],'vert',sub=False,bias=-.4)
bl=M(lambda d:d.polygon([(15,2),(19,6),(26,26),(21,28),(15,8)],fill=1)); ic.part(bl,R['iron'],'diag',bias=-.6)
ic.px([(16+k*7//22,5+k) for k in range(0,20)],R['iron'][4])
ic.part(M(lambda d:d.line((16,30,30,25),fill=1,width=3)),R['gold'],'diag')
ic.part(M(lambda d:d.line((44,30,49,10),fill=1,width=3)),R['wood'],'diag')
ic.part(M(lambda d:d.arc((34,5,62,25),195,345,fill=1,width=4)),R['stone'],'diag')
body=M(lambda d:d.rectangle((9,34,55,57),fill=1)); ic.part(body,R['wood'],'vert',bias=-.2)
for y in (41,49): ic.px([(x,y) for x in range(10,55)],R['wood'][0])
for y in (42,50): ic.px([(x,y) for x in range(10,55)],R['wood'][3])
lid=M(lambda d:d.rounded_rectangle((8,23,56,35),5,fill=1)); ic.part(lid,R['wood'],'vert',bias=-.6)
ic.px([(x,28) for x in range(10,55)],R['wood'][2])
for bx in (13,46):
    b=M(lambda d:d.rectangle((bx,23,bx+4,57),fill=1)); ic.part(b,R['iron'],'diag')
    ic.px([(bx+2,27),(bx+2,39),(bx+2,53)],R['iron'][4]); ic.px([(bx+2,28),(bx+2,40),(bx+2,54)],R['iron'][0])
lk=M(lambda d:d.rounded_rectangle((27,31,37,41),2,fill=1)); ic.part(lk,R['gold'],'diag')
ic.px([(32,34),(32,35),(31,36),(32,36),(33,36),(32,37)],OL)
sparkle(ic,40,20); sparkle(ic,6,48,1)
ic.save('kit')

names=[('creative','Creative World'),('beacon','Death Beacon'),('worlds','Infinite Worlds'),('dna','2 Genetics'),('book','Genetics Book'),('spin','Auto spin'),('luck','2x Luck'),('kit','Starter Kit')]
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',26)
pv=Image.new('RGB',(4*300+40,2*330+40),(16,21,19)); d=ImageDraw.Draw(pv)
for i,(k,n) in enumerate(names):
    x=20+(i%4)*300;y=20+(i//4)*330
    d.text((x+8,y+4),n,fill=(237,232,220),font=f)
    im=Image.open(D+k+'.png').resize((272,272),Image.NEAREST); pv.paste(im,(x+4,y+44),im)
pv.save(D+'preview.png')
