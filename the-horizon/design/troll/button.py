import json,os
from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/616169558719/scratchpad/';H=os.path.dirname(os.path.abspath(__file__))+'/'
os.makedirs(H+'button',exist_ok=True);N=json.load(open(S+'cre/tb.json'));f=ImageFont.truetype(S+'PatrickHand-Regular.ttf',44)
W=Image.new('RGB',(1640,800),(98,84,78));d=ImageDraw.Draw(W)
for i,n in enumerate(N):
    a=Image.open(S+'cre/tb_'+n.replace(' ','')+'.png').getchannel('A');a=a.crop(a.getbbox());k=470/max(a.size);a=a.resize((round(a.width*k),round(a.height*k)),Image.LANCZOS)
    m=Image.new('L',(512,512));m.paste(a,((512-a.width)//2,(512-a.height)//2));o=Image.new('RGBA',(512,512),(255,)*3+(0,));o.putalpha(m);o.save(H+'button/'+n[0]+'.png')
    x,y=i%4*410+205,i//4*400;d.text((x,y+60),n,font=f,fill=(255,255,255),anchor='mm')
    for q,cy,z in((4,y+240,1),):
        r=130;M=Image.new('L',(r*8,r*8));ImageDraw.Draw(M).ellipse((0,0,r*8-1,r*8-1),fill=235);W.paste((17,18,22),(x-r,cy-r),M.resize((r*2,r*2),Image.LANCZOS))
        t=round(260*23/44);W.paste((255,255,255),(x-t//2,cy-t//2),m.resize((t,t),Image.LANCZOS))
W.save(H+'button_row_a.png')
