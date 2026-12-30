from PIL import Image,ImageDraw,ImageFont
import numpy as np
P='../lbi/PatrickHand.ttf'
a=Image.open('o_dF/f-27.5s.png').convert('RGB'); c=Image.open('o_dF/f-26.5s.png').convert('RGB')
box=(1540,20,1920,200); a.paste(c.crop(box),box[:2])
g=Image.open('gen_daily2.png').convert('RGB')
# find the Genetics button's edges (light 1px stroke) near its expected place
n=np.asarray(a).astype(int).sum(2)
col=n[725:755,1560:1660].mean(0); row=n[660:720,1440:1540].mean(1)
print('right edge',1560+int(np.argmax(np.abs(np.diff(col)))),'top edge',660+int(np.argmax(np.abs(np.diff(row)))))
print([int(v) for v in col[30:70]])
R,T=1606,699
def badge(im,x,y,d,t='1'):
    s=8; b=Image.new('RGBA',(d*s,d*s)); q=ImageDraw.Draw(b); q.ellipse((0,0,d*s-1,d*s-1),fill=(233,185,73,255))
    f=ImageFont.truetype(P,int(d*s*.78)); k=f.getbbox(t); q.text((d*s/2-(k[0]+k[2])/2,d*s/2-(k[1]+k[3])/2),t,font=f,fill=(27,26,20,255))
    b=b.resize((d,d),Image.LANCZOS); im.paste(b,(round(x-d/2),round(y-d/2)),b)
badge(a,R-8,T+4,36)
badge(g,777,1028,34)
a.save('m6a.png'); g.save('m6b.png')
o=Image.new('RGB',(1920,2200),(27,36,32)); o.paste(a,(0,0)); o.paste(g,(0,1120)); o.save('daily6.png')
z=Image.new('RGB',(1300,1000)); z.paste(a.crop((1340,560,1880,800)).resize((1300,578)),(0,0)); z.paste(g.crop((440,970,1040,1080)).resize((1300,238)),(0,600)); z.save('m6z.png')
