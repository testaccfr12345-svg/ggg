from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
P='../lbi/PatrickHand.ttf'
def fit(t,w):
    s=min(range(16,60),key=lambda s:abs((lambda b:b[2]-b[0])(ImageFont.truetype(P,s).getbbox(t))-w)); return ImageFont.truetype(P,s)
n,q,j=fit('2 free spins',131),fit('join Quartz Interactive',174),fit('Join',35);print(n.size,q.size,j.size)
g=Image.open('o_gen/f-28s.png').convert('RGB')
def at(d,t,f,x,top,ref,col):
    b=f.getbbox(ref); y=top-b[1]
    for dx,dy in((-1,1),(1,1),(0,2)): d.text((x+dx,y+dy),t,font=f,fill=(8,8,7))
    d.text((x,y),t,font=f,fill=col)
d=ImageDraw.Draw(g);X=800
at(d,'1 free spin',n,X,1004,'2 free spins',(237,232,220))
at(d,'finish 3 daily tasks',q,X,1033,'join Quartz Interactive',(172,164,152))
w=int(q.getlength('finish 3 daily tasks'))
at(d,'1 / 3',j,X+w+16,1017,'Join',(233,185,73))
g.save('gen_daily2.png')
