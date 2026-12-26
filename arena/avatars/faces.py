from PIL import Image, ImageDraw
K=(18,18,18,255); T=(0,0,0,0); WH=(250,250,250,255)
def brow(d,sx,inner,outer,th_in=30,th_out=16):
    (x0,y0),(x1,y1)=inner,outer
    x0=512+sx*x0; x1=512+sx*x1
    d.polygon([(x0,y0-th_in/2),(x1,y1-th_out/2),(x1,y1+th_out/2),(x0,y0+th_in/2)],fill=K)
    d.ellipse((x0-th_in/2,y0-th_in/2,x0+th_in/2,y0+th_in/2),fill=K); d.ellipse((x1-th_out/2,y1-th_out/2,x1+th_out/2,y1+th_out/2),fill=K)
def eye(d,sx,cx,cy,w,h,lid=None,flat=None):
    x=512+sx*cx; d.ellipse((x-w,cy-h,x+w,cy+h),fill=K)
    if lid:
        a,b=lid
        d.polygon([(512+sx*(cx-w-10),cy-h-30),(512+sx*(cx+w+10),cy-h-30),(512+sx*(cx+w+10),cy-h+b),(512+sx*(cx-w-10),cy-h+a)],fill=T)
    if flat is not None:
        d.rectangle((x-w-5,cy-h-5,x+w+5,cy-h+flat),fill=T)
def save(img,p): img.resize((512,512),Image.LANCZOS).save(p)
def A(p):
    img=Image.new('RGBA',(1024,1024),T); d=ImageDraw.Draw(img)
    for sx in (-1,1):
        brow(d,sx,(34,402),(156,350))
        eye(d,sx,94,478,26,44,lid=(34,6))
    d.arc((424,620,600,760),210,330,fill=K,width=18)
    save(img,p)
def B(p):
    img=Image.new('RGBA',(1024,1024),T); d=ImageDraw.Draw(img)
    for sx in (-1,1):
        brow(d,sx,(30,408),(156,352),34,18)
        eye(d,sx,94,482,24,40,lid=(36,4))
    d.rounded_rectangle((418,610,606,680),radius=16,fill=WH,outline=K,width=12)
    d.line([(424,645),(600,645)],fill=K,width=7)
    for x in range(452,600,30): d.line([(x,616),(x,674)],fill=K,width=6)
    save(img,p)
def C(p):
    img=Image.new('RGBA',(1024,1024),T); d=ImageDraw.Draw(img)
    for sx in (-1,1):
        brow(d,sx,(26,420),(150,340),36,18)
        eye(d,sx,96,488,22,36,lid=(34,0))
    d.chord((420,560,604,760),0,180,fill=K)
    d.rectangle((436,662,588,682),fill=WH)
    d.ellipse((470,712,554,756),fill=(170,40,50,255))
    save(img,p)
def D(p):
    img=Image.new('RGBA',(1024,1024),T); d=ImageDraw.Draw(img)
    brow(d,-1,(34,404),(156,362)); brow(d,1,(34,396),(156,384),26,18)
    eye(d,-1,94,480,26,40,flat=26); eye(d,1,94,480,26,40,flat=30)
    d.arc((430,600,610,700),20,150,fill=K,width=16)
    d.line([(440,650),(520,664)],fill=K,width=16)
    save(img,p)
for n,f in zip('ABCD',(A,B,C,D)): f('face_%s.png'%n)
