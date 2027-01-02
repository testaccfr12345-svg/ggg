from PIL import Image,ImageDraw,ImageFont
F=lambda s:ImageFont.truetype('../PatrickHand-Regular.ttf',s)
W=1440;M=30;w=W-2*M;bg=(18,22,20);cr=(237,232,220)
def im(p,box=None):
    i=Image.open(p).convert('RGB');i=i.crop(box) if box else i;return i.resize((w,round(i.height*w/i.width)),Image.LANCZOS)
P=[('1','Daily',im('y-36s.png')),('2','Hardcore: always Hard',im('z-42s.png',(90,60,1830,1050)))]
H=M+sum(84+p[2].height+36 for p in P);c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);y=M
for n,t,i in P:
    d.text((M,y+6),n,font=F(58),fill=(233,185,73));d.text((M+58,y+10),t,font=F(52),fill=cr);y+=84;c.paste(i,(M,y));y+=i.height+36
c.save('../horizon_daily_hardcore.jpg',quality=90);print(c.size)
