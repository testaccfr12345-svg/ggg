"""crosshair options on a real screenshot, real phone size, with a 4x zoom: calm and while shooting"""
import sys
from PIL import Image,ImageDraw,ImageFont
SHOT,OUT=sys.argv[1:3]; VW=865.875; F='/home/user/ggg/arena/ui/mockups/Oswald.ttf'
def font(s,w=600):
    f=ImageFont.truetype(F,s)
    try: f.set_variation_by_axes([w])
    except Exception: pass
    return f
def cross(im,k,kind,gap,ss=4): # k = pixels of the picture per screen pixel; white with a thin dark edge
    w,h=im.size; L=Image.new('RGBA',(w*ss,h*ss),(0,0,0,0)); D=ImageDraw.Draw(L); c=(w*ss/2,h*ss/2); u=k*ss
    def bar(x,y,a,b):
        for e,col in((1,(0,0,0,120)),(0,(255,255,255,245))): D.rectangle([c[0]+(x-a/2-e)*u,c[1]+(y-b/2-e)*u,c[0]+(x+a/2+e)*u,c[1]+(y+b/2+e)*u],fill=col)
    def dot(r):
        for e,col in((1,(0,0,0,120)),(0,(255,255,255,245))): D.ellipse([c[0]-(r+e)*u,c[1]-(r+e)*u,c[0]+(r+e)*u,c[1]+(r+e)*u],fill=col)
    n,t=7,2
    if kind in('dot','full','tee'): dot(1.6)
    if kind in('lines','full','tee'):
        o=gap+n/2; bar(-o,0,n,t); bar(o,0,n,t); bar(0,o,t,n)
        if kind!='tee': bar(0,-o,t,n)
    if kind=='ring':
        for e,wd,col in((1,3.4,(0,0,0,110)),(0,1.6,(255,255,255,245))):
            r=gap+wd/2
            for a in(20,110,200,290): D.arc([c[0]-r*u,c[1]-r*u,c[0]+r*u,c[1]+r*u],a,a+50,fill=col,width=int(wd*u))
        dot(1.4)
    im.paste(Image.alpha_composite(im.convert('RGBA'),L.resize((w,h),Image.LANCZOS)).convert('RGB'))
src=Image.open(SHOT).convert('RGB'); k0=src.width/VW; S=2; CW=src.width; CH=src.height
OPT=[('A','DOT','dot',0,0),('B','4 LINES, open up when you shoot','lines',5,13),('C','4 LINES + DOT','full',5,13),('D','OPEN TOP + DOT','tee',5,13)]
g=8; o=Image.new('RGB',(CW*2+g,CH*2+g+int(CH*.62)+g),(12,13,16))
def zoom(kind,gap,t,z=4,w=150,h=128):
    a=src.resize((src.width*2,src.height*2),Image.LANCZOS); q=(w*2/z*k0/k0,h*2/z); s=src.crop((int(CW/2-w/z),int(CH/2-h/z),int(CW/2+w/z),int(CH/2+h/z))).resize((w*2,h*2),Image.LANCZOS); cross(s,k0*z,kind,gap); D=ImageDraw.Draw(s,'RGBA'); D.rectangle([0,h*2-38,w*2,h*2],fill=(18,20,26,190)); D.text((w,h*2-19),t,font=font(24),fill=(233,230,225),anchor='mm'); return s
for i,(n,t,kind,g0,g1) in enumerate(OPT):
    c=src.copy(); cross(c,k0,kind,g0); x,y=(i%2)*(CW+g),(i//2)*(CH+g); D=ImageDraw.Draw(c,'RGBA'); tx='%s   %s'%(n,t); D.rounded_rectangle([14,14,38+D.textlength(tx,font=font(32)),66],8,fill=(18,20,26,225)); D.text((26,40),tx,font=font(32),fill=(255,205,60),anchor='lm'); o.paste(c,(x,y))
y=2*(CH+g); D=ImageDraw.Draw(o); x=0
Z=[('A','dot',0,'A'),('B','lines',5,'B standing'),('B','lines',13,'B shooting'),('C','full',5,'C'),('D','tee',5,'D'),('S','ring',21,'SHOTGUN (all)')]
for _,kind,gp,t in Z: z=zoom(kind,gp,t); o.paste(z,(x,y+34)); x+=z.width+28
D.text((4,y+14),'ZOOMED IN',font=font(22),fill=(143,138,131),anchor='lm')
o=o.crop((0,0,o.width,y+34+256+6)); o.save(OUT); print(o.size)
