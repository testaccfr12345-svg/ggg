import numpy as np, math
from PIL import Image, ImageDraw, ImageFont
N=64; D='/home/user/ggg/the-horizon/design/shop_icons/'
OL=(34,28,46)
def M(fn):
    m=Image.new('L',(N,N),0); fn(ImageDraw.Draw(m)); return np.array(m)>0
def sh(m,dy,dx): return np.roll(m,(dy,dx),axis=(0,1))
def dil(m,eight=False):
    r=m|sh(m,1,0)|sh(m,-1,0)|sh(m,0,1)|sh(m,0,-1)
    if eight: r=r|sh(m,1,1)|sh(m,-1,-1)|sh(m,1,-1)|sh(m,-1,1)
    return r
def mix(c,t,a): return tuple(int(c[i]+(t[i]-c[i])*a) for i in range(3))
class Icon:
    def __init__(s,top,bot,sea=True,clouds=(),stars=()):
        s.img=np.zeros((N,N,3),np.uint8)
        for y in range(N):
            v=y/(N-1)*4
            for x in range(N):
                l=int(v); f=v-l
                if f>0.72 and (x+y)%2==0: l+=1
                s.img[y,x]=mix(top,bot,min(l,4)/4)
        if sea:
            for y in range(52,N):
                for x in range(N):
                    c=(58,128,206) if y>52 else (120,186,240)
                    if y>53 and (x+y*4)%11==0: c=(150,205,245)
                    s.img[y,x]=c
        for cl in clouds:
            m=M(lambda d:[d.ellipse((x-r,y-r,x+r,y+r),fill=1) for x,y,r in cl])
            s.img[m]=(255,255,255); s.img[m&~sh(m,-1,0)]=(206,218,238); s.img[m&~sh(m,-2,0)&~(m&~sh(m,-1,0))]=(226,234,246)
        for x,y in stars:
            for dx,dy in ((0,0),(1,0),(-1,0),(0,1),(0,-1)): s.img[y+dy,x+dx]=(255,246,200)
        s.sub=np.zeros((N,N),bool)
    def bg(s,m,c): s.img[m]=c
    def part(s,m,base,hi=None,lo=None,outline=True,shade=True):
        hi=hi or mix(base,(255,255,240),.38); lo=lo or mix(base,(20,10,40),.32)
        if outline:
            o=dil(m)&~m; s.img[o]=OL; s.sub|=o
        s.img[m]=base
        if shade:
            s.img[m&~sh(m,-1,-1)]=lo; s.img[m&~sh(m,-2,-2)&sh(m,-1,-1)&(m&~sh(m,-1,-1)).any()]=s.img[m&~sh(m,-2,-2)&sh(m,-1,-1)] if False else s.img[m&~sh(m,-2,-2)&sh(m,-1,-1)]
            s.img[m&~sh(m,1,1)]=hi
        s.sub|=m
    def group_outline(s,m):
        o=dil(m)&~m&~s.sub; s.img[o]=OL; s.sub|=o
    def save(s,name):
        w=dil(s.sub)&~s.sub; s.img[w]=(255,255,255)
        rr=M(lambda d:d.rounded_rectangle((0,0,N-1,N-1),6,fill=1))
        er=~dil(~rr); a=np.where(rr,255,0).astype(np.uint8)
        img=s.img.copy(); img[rr&~er]=(24,20,32)
        im=Image.fromarray(np.dstack([img,a]),'RGBA').resize((512,512),Image.NEAREST); im.save(D+name+'.png')
FONT={'2':['111','001','111','100','111'],'x':['000','101','010','101','101'][:4]+['000'],'A':['010','101','111','101','101'],'U':['101','101','101','101','111'],'T':['111','010','010','010','010'],'O':['111','101','101','101','111']}
FONT['x']=['000','101','010','101','000']
def text(ic,s,x,y,c,sc=1):
    for ch in s:
        for j,row in enumerate(FONT[ch]):
            for i,b in enumerate(row):
                if b=='1': ic.img[y+j*sc:y+j*sc+sc,x+i*sc:x+i*sc+sc]=c
        x+=4*sc
def badge(ic,cx,cy,r,s,sc=2):
    ic.part(M(lambda d:d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=1)),(240,190,60))
    w=len(s)*4*sc-sc; text(ic,s,cx-w//2,cy-5*sc//2,(70,44,10),sc)
def island(ic,cx,cy,w,trees=False):
    h=w//2
    ic.part(M(lambda d:d.polygon([(cx-w,cy),(cx+w,cy),(cx+w*2//3,cy+h),(cx,cy+h+h//2),(cx-w*2//3,cy+h)],fill=1)),(140,92,52))
    ic.part(M(lambda d:d.ellipse((cx-w,cy-3,cx+w,cy+5),fill=1)),(226,204,140),outline=False)
    ic.part(M(lambda d:d.ellipse((cx-w,cy-5,cx+w,cy+3),fill=1)),(104,186,72),outline=False)
    ic.group_outline(M(lambda d:(d.polygon([(cx-w,cy),(cx+w,cy),(cx+w*2//3,cy+h),(cx,cy+h+h//2),(cx-w*2//3,cy+h)],fill=1),d.ellipse((cx-w,cy-5,cx+w,cy+5),fill=1))))
def cube(ic,cx,cy,s,top,left,right):
    T=[(cx,cy-s//2),(cx+s,cy),(cx,cy+s//2),(cx-s,cy)]
    L=[(cx-s,cy),(cx,cy+s//2),(cx,cy+s//2+s),(cx-s,cy+s)]
    R=[(cx+s,cy),(cx,cy+s//2),(cx,cy+s//2+s),(cx+s,cy+s)]
    for p,c in ((L,left),(R,right),(T,top)): ic.part(M(lambda d:d.polygon(p,fill=1)),c,outline=False,shade=False)
    ic.group_outline(M(lambda d:[d.polygon(p,fill=1) for p in (T,L,R)]))
SKY=((84,150,232),(178,222,250))
CL=[[(8,10,5),(14,7,6),(20,10,5)],[(50,6,4),(55,8,4)]]

# Creative World
ic=Icon(*SKY,clouds=CL,stars=[(58,20),(5,30)])
island(ic,30,42,20)
cube(ic,15,18,7,(120,200,80),(150,100,58),(112,72,40))
cube(ic,33,10,6,(200,200,196),(160,158,152),(120,118,114))
cube(ic,49,24,6,(255,220,90),(226,170,44),(176,122,24))
ic.part(M(lambda d:d.line((38,44,50,26),fill=1,width=3)),(170,112,60))
ic.part(M(lambda d:d.polygon([(44,24),(52,20),(56,28),(48,32)],fill=1)),(170,170,176))
ic.save('creative')

# Death Beacon
ic=Icon((40,32,92),(214,140,150),stars=[(8,8),(54,12),(12,26),(58,34)])
bm=M(lambda d:d.rectangle((25,0,39,40),fill=1)); ch=np.indices((N,N)).sum(0)%2==0
edge=M(lambda d:(d.rectangle((25,0,26,40),fill=1),d.rectangle((38,0,39,40),fill=1)))
ic.bg(bm&~edge,(255,236,170)); ic.bg(edge&ch,(255,236,170)); ic.bg(M(lambda d:d.rectangle((29,0,35,40),fill=1)),(255,250,226))
island(ic,32,46,22)
g=M(lambda d:(d.ellipse((22,20,42,36),fill=1),d.rectangle((22,28,42,44),fill=1)))
ic.part(g,(176,172,166))
ic.part(M(lambda d:(d.rectangle((31,25,33,37),fill=1),d.rectangle((27,29,37,31),fill=1))),(92,86,96),outline=False,shade=False)
ic.bg(M(lambda d:d.rectangle((18,44,46,45),fill=1))&~ic.sub,(255,236,170))
ic.save('beacon')

# Infinite Worlds
ic=Icon(*SKY,clouds=[[(54,30,4),(58,28,4)],[(6,30,4),(10,32,3)]],stars=[(6,8),(58,6)])
island(ic,32,30,11); island(ic,16,44,11); island(ic,48,42,12)
ic.part(M(lambda d:(d.ellipse((17,4,32,17),outline=1,width=3),d.ellipse((32,4,47,17),outline=1,width=3))),(246,196,64))
ic.save('worlds')

# 2 Genetics
ic=Icon((30,20,70),(110,70,170),sea=False,stars=[(8,10),(56,40),(10,50),(50,58)])
rung=M(lambda d:[d.line((32+11*math.sin(y*.2),y,32-11*math.sin(y*.2),y),fill=1,width=2) for y in range(9,58,6)])
ic.part(rung,(255,214,110))
for sgn,c in ((-1,(150,110,230)),(1,(232,220,255))):
    ic.part(M(lambda d:[d.ellipse((32+sgn*11*math.sin(y*.2)-2,y-2,32+sgn*11*math.sin(y*.2)+2,y+2),fill=1) for y in range(6,59)]),c)
badge(ic,50,13,9,'2')
ic.save('dna')

# Genetics Book
ic=Icon((30,20,70),(110,70,170),sea=False,stars=[(6,8),(58,14),(8,52),(58,56)])
ic.part(M(lambda d:d.rectangle((20,46,50,55),fill=1)),(244,234,210))
ic.part(M(lambda d:d.rectangle((18,7,50,50),fill=1)),(132,92,214))
ic.part(M(lambda d:d.rectangle((14,7,20,56),fill=1)),(88,56,160))
for y in range(14,44):
    for sgn,c in ((-1,(255,214,110)),(1,(255,246,210))):
        x=int(round(35+sgn*6*math.sin(y*.22))); ic.img[y,x:x+2]=c
for y in range(16,44,5): ic.img[y,int(35-5*abs(math.sin(y*.22))):int(36+5*abs(math.sin(y*.22)))+1]=(255,214,110)
ic.part(M(lambda d:d.polygon([(40,50),(44,50),(44,60),(42,58),(40,60)],fill=1)),(220,64,72))
ic.save('book')

# Auto spin
ic=Icon((250,150,80),(255,226,150),sea=False,clouds=[[(8,54,5),(14,56,5)],[(54,8,4),(58,10,4)]],stars=[(56,54),(8,8)])
ar=M(lambda d:(d.arc((7,7,57,57),200,300,fill=1,width=4),d.arc((7,7,57,57),20,120,fill=1,width=4)))
for a,dirn in ((300,1),(120,1)):
    t=math.radians(a); ex,ey=32+23*math.cos(t),32+23*math.sin(t); tx,ty=-math.sin(t),math.cos(t)
    hd=M(lambda d:d.polygon([(ex+tx*7,ey+ty*7),(ex+math.cos(t)*5,ey+math.sin(t)*5),(ex-math.cos(t)*5,ey-math.sin(t)*5)],fill=1)); ar|=hd
ic.part(ar,(255,250,232))
ic.part(M(lambda d:d.ellipse((16,16,48,48),fill=1)),(244,190,56))
ic.part(M(lambda d:d.ellipse((20,20,44,44),outline=1,width=1)),(196,136,30),outline=False,shade=False)
text(ic,'AUTO',17,30,(96,60,12),1) if False else text(ic,'AUTO',25,30,(110,70,14))
ic.save('spin')

# 2x Luck
ic=Icon(*SKY,sea=False,clouds=CL,stars=[(58,26),(6,34)])
ic.bg(M(lambda d:d.ellipse((-10,50,74,90),fill=1)),(104,186,72)); ic.bg(M(lambda d:d.ellipse((-10,50,74,90),outline=1)),(150,214,104))
ic.part(M(lambda d:d.line((30,32,32,42,38,58),fill=1,width=3,joint='curve')),(70,150,60))
cx,cy=30,26
for dx,dy in ((0,-1),(1,0),(0,1),(-1,0)):
    px,py=-dy,dx; c1=(cx+dx*9+px*4,cy+dy*9+py*4); c2=(cx+dx*9-px*4,cy+dy*9-py*4)
    ic.part(M(lambda d:(d.ellipse((c1[0]-5,c1[1]-5,c1[0]+5,c1[1]+5),fill=1),d.ellipse((c2[0]-5,c2[1]-5,c2[0]+5,c2[1]+5),fill=1),d.polygon([(cx+dx*2,cy+dy*2),(c1[0]+dx*2+px*3,c1[1]+dy*2+py*3),(c2[0]+dx*2-px*3,c2[1]+dy*2-py*3)],fill=1))),(112,200,84))
ic.part(M(lambda d:d.ellipse((cx-2,cy-2,cx+2,cy+2),fill=1)),(60,140,56))
badge(ic,50,50,10,'2x')
ic.save('luck')

# Starter Kit
ic=Icon(*SKY,clouds=CL,stars=[(58,30),(4,36)])
ic.part(M(lambda d:d.line((24,28,14,6),fill=1,width=3)),(214,222,232))
ic.part(M(lambda d:d.line((20,26,30,22),fill=1,width=2)),(170,112,60))
ic.part(M(lambda d:d.line((42,28,48,8),fill=1,width=3)),(170,112,60))
ic.part(M(lambda d:d.arc((36,4,60,20),190,350,fill=1,width=3)),(170,170,176))
ic.part(M(lambda d:d.rectangle((10,34,54,56),fill=1)),(176,112,58))
ic.part(M(lambda d:d.rounded_rectangle((10,24,54,35),4,fill=1)),(200,134,72))
ic.part(M(lambda d:(d.rectangle((14,24,17,56),fill=1),d.rectangle((47,24,50,56),fill=1))),(150,150,160))
ic.part(M(lambda d:d.rectangle((29,30,35,38),fill=1)),(246,196,64))
ic.save('kit')

names=[('creative','Creative World'),('beacon','Death Beacon'),('worlds','Infinite Worlds'),('dna','2 Genetics'),('book','Genetics Book'),('spin','Auto spin'),('luck','2x Luck'),('kit','Starter Kit')]
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',26)
pv=Image.new('RGB',(4*300+40,2*330+40),(16,21,19)); d=ImageDraw.Draw(pv)
for i,(k,n) in enumerate(names):
    x=20+(i%4)*300;y=20+(i//4)*330
    d.text((x+8,y+4),n,fill=(237,232,220),font=f)
    im=Image.open(D+k+'.png').resize((272,272),Image.NEAREST); pv.paste(im,(x+4,y+44),im)
pv.save(D+'preview.png')
