from PIL import Image,ImageDraw,ImageFont,ImageFilter
import re
P='../lbi/PatrickHand.ttf'
src=open('mk6.py').read(); exec(src[src.index('def badge'):src.index('badge(a,')])
g=Image.open('o_gen/f-28s.png').convert('RGB'); o0=g.copy()
Y,cr=(237,232,220),(233,185,73)
x0,y0,y1=448,988,1061; W=258; x1=x0+W
# clean ground under the new button, then his "2 free spins" line moved right
g.paste(o0.crop((980,980,980+W+20,1070)),(x0-4,980))
m=Image.new('L',(250,76),0); ImageDraw.Draw(m).rectangle((8,6,241,69),fill=255); m=m.filter(ImageFilter.GaussianBlur(3))
g.paste(o0.crop((458,992,708,1068)),(x1+14,992),m)
s=4; w,h=W*s,(y1-y0)*s
b=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(b)
d.rounded_rectangle((0,0,w-1,h-1),17*s,fill=(16,21,19,190),outline=(237,232,220,41),width=int(1.5*s))
b=b.resize((W,y1-y0),Image.LANCZOS); g.paste(b,(x0,y0),b)
i=Image.open('gift.png').convert('RGBA').resize((38,38),Image.LANCZOS); g.paste(i,(x0+20,1024-19),i)
# same text size and height as "Codes" (measured on the real picture)
import numpy as np
n=np.asarray(o0).astype(int).sum(2)[990:1060,336:414]>480; ys,xs=np.where(n); cw,top=xs.max()-xs.min()+1,ys.min()+990; bot=ys.max()+990
f=min((ImageFont.truetype(P,z) for z in range(24,60)),key=lambda f:abs(f.getbbox('Codes')[2]-f.getbbox('Codes')[0]-cw))
d=ImageDraw.Draw(g); k=f.getbbox('Codes'); ty=(top+bot)/2-(k[1]+k[3])/2; print('codes',cw,top,bot,'font',f.size)
d.text((x0+68,ty),'Free spin',font=f,fill=Y); q=ImageFont.truetype(P,f.size-5); t='1 / 3'; kb=q.getbbox(t)
d.text((x1-20-kb[2],(top+bot)/2-(kb[1]+kb[3])/2),t,font=q,fill=cr)
print('text end',x0+68+f.getlength('Free spin'),'count start',x1-20-kb[2])
badge(g,x1-8,y0+4,36)
g.save('m7b.png'); a=Image.open('m6a.png')
o=Image.new('RGB',(1920,2200),(27,36,32)); o.paste(a,(0,0)); o.paste(g,(0,1120)); o.save('daily7.png')
g.crop((0,960,1000,1080)).resize((1500,180)).save('m7z.png')
