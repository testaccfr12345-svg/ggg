import json,os
from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/616169558719/scratchpad/cre/';H=os.path.dirname(os.path.abspath(__file__))+'/'
N=json.load(open(S+'ti.json'))
for n in N:
    a=Image.open(S+'ti_'+n.replace(' ','')+'.png').getchannel('A');a=a.crop(a.getbbox());k=470/max(a.size)
    a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS);m=Image.new('L',(512,512));m.paste(a,((512-a.width)//2,(512-a.height)//2))
    o=Image.new('RGBA',(512,512),(255,255,255,0));o.putalpha(m);o.save(H+'icons/'+n.replace(' ','')+'.png')
F=[f for f in __import__('glob').glob('/tmp/claude-0/s/616169558719/scratchpad/**/*atrick*.ttf',recursive=True)]
f=ImageFont.truetype(F[0],40) if F else ImageFont.load_default(40)
L=[(n,H+'icons/'+n.replace(' ','')+'.png') for n in N]+[('Menu button',H+'HorizonTrollMask.png')]
c=6;w,h=300,300;W=Image.new('RGB',(c*w,-(-len(L)//c)*h+20),(20,25,23));d=ImageDraw.Draw(W)
for i,(n,p) in enumerate(L):
    x,y=i%c*w,i//c*h+20;d.text((x+w/2,y+36),n,font=f,fill=(237,232,220),anchor='mm')
    s=Image.open(p).getchannel('A').resize((170,170),Image.LANCZOS);W.paste((237,232,220),(x+65,y+84),s)
W.save(H+'troll_icons.png');print(W.size,F[:1])
T=Image.new('RGBA',(1024,512),(255,255,255,0));A=Image.new('L',(1024,512))
for i,n in enumerate(N):A.paste(Image.open(H+'icons/'+n.replace(' ','')+'.png').getchannel('A').resize((116,116),Image.LANCZOS),(i%8*128+6,i//8*128+6))
T.putalpha(A);T.save(H+'HorizonTrollIcons.png')
