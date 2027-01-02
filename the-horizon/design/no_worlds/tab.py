from PIL import Image,ImageDraw,ImageFont
import numpy as np
S='/tmp/claude-0/s/616169558719/scratchpad/';D='/home/user/ggg/the-horizon/design/no_worlds/'
old=Image.open(S+'nw_bg.png').convert('RGB');off=Image.open(S+'key/bg.png').convert('RGB')
def clean(im):
    a=np.array(im).astype(float);x0,x1=182,240
    for y in range(372,432):
        l=a[y,x0-6:x0].mean(0);r=a[y,x1:x1+5].mean(0);t=np.linspace(0,1,x1-x0)[:,None];a[y,x0:x1]=l*(1-t)+r*t
    return Image.fromarray(a.round().astype('uint8'))
def put(im,f,c,sz=45.3):
    im=clean(im);n=round(sz);A=Image.open(D+f).split()[3].resize((n,n),Image.LANCZOS)
    im.paste(Image.new('RGB',(n,n),c),(round(212-n/2),round(401.5-n/2)),A);return im
box=(138,172,550,660);rows=[]
for f in(None,'Earth_3.png','Earth_tab.png'):
    a=old if f is None else put(old,f,(27,26,20));b=off if f is None else put(off,f,(237,232,220));rows.append((a,b))
F=ImageFont.truetype(S+'PatrickHand-Regular.ttf',44)
W=1500;cw=470;ch=round(cw*(box[3]-box[1])/(box[2]-box[0]));o=Image.new('RGB',(W,ch*2+130),(16,21,19));d=ImageDraw.Draw(o)
for i,(n,(a,b)) in enumerate(zip(('Now','1','2'),rows)):
    x=22+i*493;d.text((x+cw/2,34),n,font=F,fill=(237,232,220),anchor='mm')
    for k,im in enumerate((a,b)):o.paste(im.crop(box).resize((cw,ch),Image.LANCZOS),(x,70+k*(ch+20)))
o.save(D+'tab_world.jpg',quality=95);print(o.size)
