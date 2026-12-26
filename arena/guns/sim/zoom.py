"""zoom.py FILE out.png T0 T1 N cols x0 y0 x1 y1 : like view.py range but renders big and crops to a part of the picture (0..1 of width / height)"""
import json,sys
import view as V
from PIL import Image,ImageDraw
d=json.load(open(sys.argv[1])); out=sys.argv[2]; t0,t1,n,cols=float(sys.argv[3]),float(sys.argv[4]),int(sys.argv[5]),int(sys.argv[6]); x0,y0,x1,y1=[float(a) for a in sys.argv[7:11]]
W,H=1280,592; cw,ch=int((x1-x0)*W),int((y1-y0)*H); rows=-(-n//cols); S=Image.new('RGB',(cols*cw,rows*ch)); dr=ImageDraw.Draw(S)
for i in range(n):
    t=t0+(t1-t0)*i/max(1,n-1); fr=V.at(d,t); im=V.render(d,fr,W,H,ss=1).crop((int(x0*W),int(y0*H),int(x0*W)+cw,int(y0*H)+ch)); x,y=(i%cols)*cw,(i//cols)*ch; S.paste(im,(x,y)); dr.text((x+5,y+3),'%.3f'%fr['t'],font=V.font(15),fill=(255,255,120),stroke_width=2,stroke_fill=(0,0,0)); dr.rectangle([x,y,x+cw-1,y+ch-1],outline=(30,30,34))
S.save(out); print(S.size)
