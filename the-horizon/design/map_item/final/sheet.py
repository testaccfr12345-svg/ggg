from PIL import Image,ImageDraw,ImageFont,ImageFilter
import sys
S=sys.argv[1]+'/';W=S+'map/';BG=Image.open(S+'scene.png').convert('RGB').crop((420,125,1100,439)).filter(ImageFilter.GaussianBlur(1.6)).resize((1558,720),Image.BICUBIC).filter(ImageFilter.GaussianBlur(4)).convert('RGBA')
def hand(n):b=BG.copy();b.alpha_composite(Image.open(W+n).convert('RGBA'));return b.convert('RGB').resize((1400,647),Image.LANCZOS)
f=ImageFont.truetype(S+'PatrickHand-Regular.ttf',54);c=Image.new('RGB',(1400,2*737+90+700),(22,25,26));d=ImageDraw.Draw(c)
def t(x,y,s):d.text((x,y),s,font=f,fill=(237,232,220),anchor='mm')
t(700,44,'Closed');c.paste(hand('closed_hand.png'),(0,90));t(700,737+44,'Open');c.paste(hand('open_hand.png'),(0,827))
y=1474;st=lambda n,x0,x1:Image.open(W+n).convert('RGB').crop((x0,0,x1,960)).resize((round((x1-x0)*700/960),700),Image.LANCZOS)
t(230,y+44,'Closed');t(700,y+44,'Open');t(1170,y+44,'Open, back');c.paste((47,51,52),(0,y+90,1400,y+790))
c.paste(st('closed_front.png',150,780),(0,y+90));c.paste(st('open_front.png',90,730+90),(434,y+90));c.paste(st('open_back.png',150,790),(1400-467,y+90));c.save(W+'map_models.jpg',quality=92)
