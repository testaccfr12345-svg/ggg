from PIL import Image,ImageDraw,ImageFont
F=ImageFont.truetype('../lbi/PatrickHand.ttf',58)
o=Image.new('RGB',(1500,3*700+20),(20,27,24)); d=ImageDraw.Draw(o)
for i,t in enumerate((29,30,31)):
    e=Image.open(f'o_dK/f-{t}s.png').convert('RGB').crop((287,227,1632,889)); m=Image.new('L',e.size,0); ImageDraw.Draw(m).rounded_rectangle((0,0,e.width-1,e.height-1),20,fill=255)
    o.paste(e,(135,20+i*700),m); d.text((66,20+i*700+331),'Day\n%d'%(i+1),font=F,fill=(233,185,73),anchor='mm',align='center')
s=Image.open('/home/user/ggg/the-horizon/design/item_icons/StoneSpear.png').convert('RGBA'); s=s.crop(s.getchannel('A').getbbox()); s.thumbnail((128,128),Image.LANCZOS); o.paste(s,(868-s.width//2,1664-s.height//2),s)
y=Image.open('zombie_pic.png'); y.thumbnail((158,128),Image.LANCZOS); o.paste(y,(868-y.width//2,264-y.height//2),y)
o.save('daily15.png')
