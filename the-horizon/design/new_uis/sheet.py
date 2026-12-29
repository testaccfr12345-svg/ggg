from PIL import Image,ImageDraw,ImageFont
R='../promo/sc/live/run/o_n_day/rec/';F=lambda s:ImageFont.truetype('../PatrickHand-Regular.ttf',s)
W=1440;M=30;w=W-2*M;bg=(18,22,20);cr=(237,232,220);y0=0
def im(p,box=None):
    i=Image.open(p).convert('RGB');i=i.crop(box) if box else i;return i.resize((w,round(i.height*w/i.width)),Image.LANCZOS)
P=[('1','Lobby menu: Daily + Leaderboard buttons',im('v-33.5s.png')),('2','Leaderboard',im('v-44s.png',(90,60,1830,1050))),('3','Daily',im('v-50s.png',(90,60,1830,1050))),('4','Hardcore mode',im('w-44s.png',(90,60,1830,1050))),('5','Day counter: every new morning',im(R+'0146000.png'))]
a=Image.open(R+'0146000.png').convert('RGB').crop((1420,0,1920,230));b=Image.open(R+'0136000.png').convert('RGB').crop((1420,0,1920,230))
cw=(w-30)//2;a,b=[i.resize((cw,round(230*cw/500)),Image.LANCZOS) for i in(a,b)]
H=M+sum(84+p[2].height+36 for p in P)+84+a.height+M
c=Image.new('RGB',(W,H),bg);d=ImageDraw.Draw(c);y=M
def lab(x,y,n,t):
    d.text((x,y+6),n,font=F(58),fill=(233,185,73));d.text((x+(58 if len(n)<2 else 80),y+10),t,font=F(52),fill=cr)
for n,t,i in P: lab(M,y,n,t);y+=84;c.paste(i,(M,y));y+=i.height+36
lab(M,y,'A','Small one: under temperature');lab(M+cw+30,y,'B','Small one: next to the time');y+=84;c.paste(a,(M,y));c.paste(b,(M+cw+30,y))
c.save('../horizon_4_new_uis.jpg',quality=90);print(c.size)
c.resize((W//2,H//2),Image.LANCZOS).save('m.jpg',quality=88)
