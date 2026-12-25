# the picture with the grip: python sheet4.py <work dir> <game background> <out.jpg>
import sys;from PIL import Image,ImageDraw,ImageFont,ImageFilter
W=sys.argv[1]+'/';f=ImageFont.truetype('/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf',56);C=(237,232,220);D=(20,22,25);w,H=1400,647
g=Image.open(sys.argv[2]).convert('RGB').crop((60,112,860,482)).resize((1792,828),Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.5)).convert('RGBA');R=[q.split('=') for q in sys.argv[4:]];o=Image.new('RGB',(1480,len(R)*(H+110)+20),D);d=ImageDraw.Draw(o)
for r,(n,t) in enumerate(R):
    y=r*(H+110);d.text((44,y+14),t,font=f,fill=C);b=g.copy();b.alpha_composite(Image.open(W+n+'.png').convert('RGBA').resize((1792,828),Image.LANCZOS));i=b.convert('RGB').resize((w,H),Image.LANCZOS);k=Image.new('L',i.size,0);ImageDraw.Draw(k).rounded_rectangle((0,0,w-1,H-1),26,fill=255);o.paste(i,(40,y+98),k)
o.save(sys.argv[3],quality=93)
