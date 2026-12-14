import random, math
from PIL import Image, ImageDraw, ImageFilter
random.seed(7)
W,H=585,559
TORSO={'U':(231,8,128,64),'F':(231,74,128,128),'D':(231,204,128,64),'R':(165,74,64,128),'L':(361,74,64,128),'B':(427,74,128,128)}
RA={'U':(217,289,64,64),'L':(19,355,64,128),'B':(85,355,64,128),'R':(151,355,64,128),'F':(217,355,64,128),'D':(217,485,64,64)}
LA={'U':(308,289,64,64),'F':(308,355,64,128),'L':(374,355,64,128),'B':(440,355,64,128),'R':(506,355,64,128),'D':(308,485,64,64)}

def noise_fill(img,box,col,amt=10,seed=0):
    x,y,w,h=box; px=img.load(); r=random.Random(seed)
    for j in range(h):
        for i in range(w):
            n=r.randint(-amt,amt)
            px[x+i,y+j]=tuple(max(0,min(255,c+n)) for c in col)+(255,)
def shade(img,box,top=18,bottom=-28,side=10):
    x,y,w,h=box; px=img.load()
    for j in range(h):
        for i in range(w):
            r,g,b,a=px[x+i,y+j]
            if a==0: continue
            t=j/max(1,h-1); d=top*(1-t)+bottom*t
            e=min(i,w-1-i); d-= side*max(0,1-e/6)
            px[x+i,y+j]=(max(0,min(255,int(r+d))),max(0,min(255,int(g+d))),max(0,min(255,int(b+d))),a)
def rect(d,box,fill,outline=None,width=1): d.rectangle(box,fill=fill,outline=outline,width=width)
def stitch(d,pts,col,dash=3):
    (x0,y0),(x1,y1)=pts; L=max(abs(x1-x0),abs(y1-y0))
    for k in range(0,L,dash*2):
        a=k/L; b=min(1,(k+dash)/L)
        d.line([(x0+(x1-x0)*a,y0+(y1-y0)*a),(x0+(x1-x0)*b,y0+(y1-y0)*b)],fill=col)

def shirt(path, shirtc, gloves=(28,28,30)):
    img=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(img)
    sd=0
    for grp in (TORSO,RA,LA):
        for k,b in grp.items():
            sd+=1; noise_fill(img,b,shirtc,9,sd)
    dark=tuple(int(c*0.72) for c in shirtc); dark2=tuple(int(c*0.55) for c in shirtc); lite=tuple(min(255,int(c*1.12)) for c in shirtc)
    x,y,w,h=TORSO['F']
    d.polygon([(x+38,y),(x+64,y+30),(x+90,y)],fill=dark2)
    d.polygon([(x+30,y),(x+64,y+34),(x+56,y+40),(x+24,y+6)],fill=dark)
    d.polygon([(x+98,y),(x+64,y+34),(x+72,y+40),(x+104,y+6)],fill=dark)
    d.line([(x+64,y+34),(x+64,y+h)],fill=dark2,width=2)
    for k in range(5): d.rectangle((x+62,y+44+k*16,x+66,y+47+k*16),fill=dark2)
    for px0 in (x+12,x+76):
        rect(d,(px0,y+46,px0+40,y+84),lite,outline=dark)
        d.polygon([(px0-2,y+42),(px0+42,y+42),(px0+42,y+56),(px0+20,y+60),(px0-2,y+56)],fill=shirtc,outline=dark2)
        rect(d,(px0+16,y+50,px0+24,y+54),dark2)
        stitch(d,((px0+3,y+62),(px0+37,y+62)),dark)
    stitch(d,((x,y+40),(x+24,y+40)),dark); stitch(d,((x+104,y+40),(x+w,y+40)),dark)
    rect(d,(x,y+h-10,x+w-1,y+h-1),dark)
    x,y,w,h=TORSO['B']
    stitch(d,((x,y+30),(x+w,y+30)),dark); d.line([(x,y+32),(x+w,y+32)],fill=dark)
    d.line([(x+64,y+34),(x+64,y+h)],fill=dark,width=1)
    for yy in (y+60,y+90): d.arc((x+30,yy-10,x+98,yy+10),200,340,fill=dark)
    rect(d,(x,y+h-10,x+w-1,y+h-1),dark)
    for k in ('R','L'):
        x,y,w,h=TORSO[k]; stitch(d,((x+32,y),(x+32,y+h)),dark); rect(d,(x,y+h-10,x+w-1,y+h-1),dark)
    x,y,w,h=TORSO['U']; d.polygon([(x+38,y+h),(x+64,y+h-26),(x+90,y+h)],fill=dark2)
    for grp,outer in ((RA,'R'),(LA,'L')):
        for k in ('L','B','R','F'):
            x,y,w,h=grp[k]
            stitch(d,((x,y+30),(x+w,y+30)),dark)
            rect(d,(x,y+88,x+w-1,y+98),dark)
            stitch(d,((x,y+90),(x+w,y+90)),dark2)
            rect(d,(x,y+99,x+w-1,y+h-1),gloves)
            for gx in range(x+8,x+w-4,14): d.line([(gx,y+104),(gx,y+h-3)],fill=(45,45,48))
        x,y,w,h=grp[outer]
        rect(d,(x+10,y+8,x+w-11,y+46),lite,outline=dark)
        d.polygon([(x+8,y+6),(x+w-9,y+6),(x+w-9,y+18),(x+8,y+18)],fill=shirtc,outline=dark2)
        rect(d,(x+16,y+22,x+w-17,y+40),tuple(int(c*0.85) for c in shirtc),outline=dark2)
        x,y,w,h=grp['U']; stitch(d,((x+32,y),(x+32,y+h)),dark)
        x,y,w,h=grp['D']; rect(d,(x,y,x+w-1,y+h-1),gloves)
    for grp in (TORSO,RA,LA):
        for k,b in grp.items():
            if k not in ('U','D'): shade(img,b)
    img.save(path)

def pants(path, pantc, beltc=(25,22,20), boot=(22,20,18)):
    img=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(img); sd=100
    for grp in (TORSO,RA,LA):
        for k,b in grp.items(): sd+=1; noise_fill(img,b,pantc,8,sd)
    dark=tuple(int(c*0.65) for c in pantc); lite=tuple(min(255,int(c*1.15)) for c in pantc)
    for k in ('F','B','L','R'):
        x,y,w,h=TORSO[k]; rect(d,(x,y+h-18,x+w-1,y+h-6),beltc)
        for lx in range(x+12,x+w-8,28): rect(d,(lx,y+h-20,lx+5,y+h-4),dark)
    x,y,w,h=TORSO['F']; rect(d,(x+54,y+h-20,x+74,y+h-4),(110,104,90)); rect(d,(x+58,y+h-16,x+70,y+h-8),beltc)
    for grp,side in ((RA,'R'),(LA,'L')):
        for k in ('L','B','R','F'):
            x,y,w,h=grp[k]
            rect(d,(x,y+106,x+w-1,y+h-1),boot)
            for gx in range(y+110,y+124,5): d.line([(x+8,gx),(x+w-9,gx)],fill=(45,40,35))
            rect(d,(x,y+100,x+w-1,y+105),dark)
            stitch(d,((x,y+58),(x+w,y+58)),dark)
        x,y,w,h=grp[side]
        rect(d,(x+8,y+28,x+w-9,y+72),lite,outline=dark)
        rect(d,(x+6,y+24,x+w-7,y+36),pantc,outline=dark)
        stitch(d,((x+32,y),(x+32,y+24)),dark)
        x,y,w,h=grp['F']
        d.arc((x+4,y-20,x+40,y+16),0,90,fill=dark,width=2)
        stitch(d,((x+32,y+40),(x+32,y+100)),dark)
        x,y,w,h=grp['B']
        rect(d,(x+14,y+8,x+50,y+34),lite,outline=dark); rect(d,(x+12,y+6,x+52,y+14),pantc,outline=dark)
        x,y,w,h=grp['D']; rect(d,(x,y,x+w-1,y+h-1),(15,14,12))
    for grp in (TORSO,RA,LA):
        for k,b in grp.items():
            if k not in ('U','D'): shade(img,b,10,-22,8)
    img.save(path)

def face(path, brow_tilt=22, mouth='frown', eye_h=46):
    S=1024; img=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(img); K=(18,18,18,255)
    for sx in (-1,1):
        cx=512+sx*92
        d.ellipse((cx-24,470-eye_h,cx+24,470+eye_h),fill=K)
        a0=(512+sx*30,392); a1=(512+sx*150,392-brow_tilt*2.4)
        d.line([a0,a1],fill=K,width=22)
        for p in (a0,a1): d.ellipse((p[0]-11,p[1]-11,p[0]+11,p[1]+11),fill=K)
    if mouth=='frown':
        d.arc((420,610,604,740),205,335,fill=K,width=18)
    else:
        d.line([(430,650),(594,650)],fill=K,width=18)
    img=img.resize((512,512),Image.LANCZOS)
    img.save(path)

if __name__=='__main__':
    shirt('g1_shirt.png',(92,100,66))
    pants('g1_pants.png',(46,46,44))
    face('g1_face.png')
