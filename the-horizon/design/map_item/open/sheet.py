from PIL import Image,ImageDraw,ImageFont,ImageFilter
import sys
S=sys.argv[1]+'/';W=S+'map/'
bg=Image.open(S+'scene.png').convert('RGB').crop((420,125,1100,439)).filter(ImageFilter.GaussianBlur(1.6)).resize((1558,720),Image.BICUBIC).filter(ImageFilter.GaussianBlur(4)).convert('RGBA')
bg.alpha_composite(Image.open(W+'hand.png').convert('RGBA'));h=bg.convert('RGB').resize((1400,647),Image.LANCZOS)
f=ImageFont.truetype(S+'PatrickHand-Regular.ttf',54);c=Image.new('RGB',(1400,90+647+90+747),(22,25,26));d=ImageDraw.Draw(c)
def t(x,y,s):d.text((x,y),s,font=f,fill=(237,232,220),anchor='mm')
t(700,44,'In your hands');c.paste(h,(0,90));t(350,90+647+46,'Front');t(1050,90+647+46,'Back')
for i,n in enumerate(('front','back')):c.paste(Image.open(W+n+'.png').convert('RGB').resize((700,747),Image.LANCZOS),(700*i,90+647+90))
c.save(W+'map_model.jpg',quality=92)
