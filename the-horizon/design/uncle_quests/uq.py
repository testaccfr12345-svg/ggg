from PIL import Image,ImageDraw,ImageFont,ImageFilter
import io,os
C='../promo/sc/live/cache/assets/%s_vlatest.bin'
F='../lshop/PatrickHand.ttf'
bg=Image.open('../promo/sc/live/run/o_n_day2/f-10.2s.png').convert('RGBA')
W,H=bg.size; k=min(W/896,H/414)
CR,YE=(237,232,220,255),(233,185,73,255)
ov=Image.new('RGBA',bg.size,(0,0,0,0)); sh=Image.new('L',bg.size,0)
d,ds=ImageDraw.Draw(ov),ImageDraw.Draw(sh)
def txt(x,y,s,px,c):
    f=ImageFont.truetype(F,round(px*k)); d.text((x*k,y*k),s,font=f,fill=c,anchor='lm'); ds.text((x*k,y*k+1*k),s,font=f,fill=255,anchor='lm'); return x+f.getlength(s)/k
def pic(i,x,y,s,center=False):
    im=Image.open(C%i).convert('RGBA'); im=im.crop(im.getchannel('A').getbbox()); r=s*k/max(im.size); im=im.resize((round(im.width*r),round(im.height*r)),Image.LANCZOS)
    p=(round(x*k+(s*k-im.width)/2),round(y*k-im.height/2)); ov.alpha_composite(im,p); return x+s
X,Y=17,H/k/2
pic('99236957797012',X,Y,58)
tx=X+70
txt(tx,Y-22,'Set Sail',15.5,YE)
txt(tx,Y-1,'Make raft. Find new land.',20,CR)
x=tx
for n,i in (('9 / 17','129088461418397'),('2 / 6','81966258522603')):
    x=pic(i,x,Y+21,17)+4; x=txt(x,Y+21,n,15.5,CR)+13
a=sh.filter(ImageFilter.GaussianBlur(2.2*k)).point(lambda v:min(255,int(v*1.5)))
bg.alpha_composite(Image.merge('RGBA',[Image.new('L',bg.size,0)]*3+[a])); bg.alpha_composite(ov)
bg.convert('RGB').resize((1920,1080),Image.LANCZOS).save('../horizon_uncle_quests.jpg',quality=94)
