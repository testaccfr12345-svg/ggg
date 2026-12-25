import sys,math,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
W=sys.argv[1]+'/';S=sys.argv[2]+'/'
k=np.load(W+'Open_k.npy');face=np.asarray(Image.open(W+'face2x.png')).astype(np.float32);kk=np.asarray(Image.fromarray(k[:846,:760]).resize((1520,1692),Image.BICUBIC))
f=Image.fromarray(np.clip(face*kk[...,None],0,255).astype(np.uint8)).convert('RGBA');SS=2;L=Image.new('RGBA',(f.width*SS,f.height*SS),(0,0,0,0));halo=L.copy();d=ImageDraw.Draw(L);dh=ImageDraw.Draw(halo)
def pos(x,y):return (.045+x/1000)/1.73*f.width*SS,(.05+y/1000)/1.926*f.height*SS
INK=(40,25,16,255)
def arrow(x,y,ang,c,s):
    cx,cy=pos(x,y);a=math.radians(ang);P=[(0,-.60),(.12,-.33),(.44,.44),(.40,.52),(.02,.29),(-.05,.30),(-.41,.50),(-.45,.42),(-.11,-.35)];q=[(cx+(px*math.cos(a)-py*math.sin(a))*s*SS,cy+(px*math.sin(a)+py*math.cos(a))*s*SS) for px,py in P]
    dh.line(q+q[:2],fill=(214,178,124,210),width=26*SS,joint='curve');d.line(q+q[:2],fill=INK,width=9*SS,joint='curve');d.polygon(q,fill=c+(255,));h=[((p[0]*.62+cx*.38),(p[1]*.62+cy*.38)) for p in q]
def name(x,y,t,c,s,dy):
    F=ImageFont.truetype(S+'PatrickHand-Regular.ttf',int(s*SS));cx,cy=pos(x,y);cy+=dy*SS;dh.text((cx,cy),t,font=F,fill=(214,178,124,215),anchor='mm',stroke_width=9*SS,stroke_fill=(214,178,124,215));d.text((cx,cy),t,font=F,fill=c+(255,),anchor='mm',stroke_width=1*SS,stroke_fill=c+(255,))
for x,y,a,c,t in((1380,950,215,(48,84,112),'Milo'),(1215,1372,-35,(186,112,38),'Sam'),(268,1385,70,(70,92,44),'Nova')):arrow(x,y,a,c,86);name(x,y,t,(44,28,18),76,86)
arrow(828,1000,28,(172,40,28),118);name(828,1000,'You',(150,28,20),86,108)
halo=halo.filter(ImageFilter.GaussianBlur(7*SS));f.alpha_composite(halo.resize(f.size,Image.LANCZOS));g=np.asarray(L.resize(f.size,Image.LANCZOS)).astype(np.float32);gr=(np.random.default_rng(2).random((f.height//2,f.width//2))*255).astype(np.uint8);gr=np.asarray(Image.fromarray(gr).filter(ImageFilter.GaussianBlur(1.2)).resize(f.size,Image.BICUBIC)).astype(np.float32);gr=(gr-gr.mean())/gr.std();g=g.copy();g[...,3]*=np.clip(.95+gr*.045,.7,1);f.alpha_composite(Image.fromarray(g.astype(np.uint8)))
A=Image.open(W+'OpenColor.png').resize((2048,2048),Image.LANCZOS);A.paste(f.convert('RGB'),(0,0));A.save(W+'OpenMarks.png');f.convert('RGB').save(W+'marks_view.jpg')
