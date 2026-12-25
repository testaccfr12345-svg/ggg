# the picture for the user: python sheet.py <work dir> <game background> <out.jpg>
import sys;from PIL import Image,ImageDraw,ImageFont,ImageFilter
W=sys.argv[1]+'/';F='/home/user/ggg/the-horizon/design/objectives/PatrickHand-Regular.ttf';f=ImageFont.truetype(F,56);C=(237,232,220);D=(20,22,25)
s=Image.open(W+'studio.png').convert('RGB');b=Image.open(sys.argv[2]).convert('RGB').crop((60,112,860,482)).resize((1792,828),Image.LANCZOS).filter(ImageFilter.GaussianBlur(3.5)).convert('RGBA');b.alpha_composite(Image.open(W+'hand.png').convert('RGBA'));b=b.convert('RGB').resize((1400,647),Image.LANCZOS)
o=Image.new('RGB',(1480,100+1000+100+647+40),D);d=ImageDraw.Draw(o);m=lambda i:(lambda k:(ImageDraw.Draw(k).rounded_rectangle((0,0,i.width-1,i.height-1),26,fill=255),k)[1])(Image.new('L',i.size,0))
d.text((44,16),'Bone whistle: front and back',font=f,fill=C);o.paste(s,(40,100),m(s));d.text((44,1116),'In your hand',font=f,fill=C);o.paste(b,(40,1200),m(b));o.save(sys.argv[3],quality=93)
