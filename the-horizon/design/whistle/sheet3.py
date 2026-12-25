# the picture with the three whistles: python sheet3.py <work dir> <game background> <out.jpg>
import sys;from PIL import Image,ImageDraw,ImageFont,ImageFilter
W=sys.argv[1]+'/';f=ImageFont.truetype('/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf',56);C=(237,232,220);D=(20,22,25);H=540
g=Image.open(sys.argv[2]).convert('RGB').crop((60,112,860,482)).resize((1792,828),Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.5)).convert('RGBA');o=Image.new('RGB',(1480,3*(H+104)+20),D);d=ImageDraw.Draw(o)
def put(i,x,y):k=Image.new('L',i.size,0);ImageDraw.Draw(k).rounded_rectangle((0,0,i.width-1,i.height-1),26,fill=255);o.paste(i,(x,y),k)
for r,(n,t) in enumerate((('Horn','A   Horn'),('Carved','B   Carved wood whistle'),('Pipes','C   Reed pipes'))):
    y=r*(H+104);d.text((44,y+14),t,font=f,fill=C);put(Image.open(W+n+'_studio.png').convert('RGB').resize((H,H),Image.LANCZOS),40,y+98);b=g.copy();b.alpha_composite(Image.open(W+n+'_hand.png').convert('RGBA').resize((1792,828),Image.LANCZOS));w=1480-80-H-20;cw=int(828*w/H);put(b.convert('RGB').crop((1792-cw-190,0,1792-190,828)).resize((w,H),Image.LANCZOS),60+H,y+98)
o.save(sys.argv[3],quality=93)
