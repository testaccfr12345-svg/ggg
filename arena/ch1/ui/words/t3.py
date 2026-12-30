import subprocess,json; from strip import strip
from PIL import ImageFont
F=ImageFont.truetype('LondrinaSolid-Regular.ttf',72)
s=open('t.html').read(); head=s[:s.index('<div class=f')]; h=''
def box(kind,n,t,seed):
    w=round(F.getlength(t)/2+.6*len(t)); W,H=w+76+24,58+24; f='st_%s_%d.png'%(kind,seed); strip(W*2,H*2,kind,seed).save(f)
    return '<div style="position:relative;width:%dpx;height:%dpx"><img src=%s style="position:absolute;left:0;top:0;width:100%%;height:100%%;filter:drop-shadow(0 2px 6px rgba(0,0,0,.35))"><div style="position:absolute;left:48px;top:-19px;font:28px/30px LB;color:#f0b02c;letter-spacing:1.5px;text-shadow:0 1px 2px #000,0 2px 5px rgba(0,0,0,.9),0 0 12px rgba(0,0,0,.6)">%s</div><div style="position:absolute;left:50px;top:12px;font:36px/58px LR;letter-spacing:.6px;color:#f6f2ea;white-space:nowrap">%s</div></div>'%(W,H,f,n,t)
for lab,k in (('C2','rough'),('C3','clean')):
    for bg,n,t,q in (('a','VARGO','Twelve thousand. Where is it?',3),('s2','MARCO','I know what day it is.',5)):
        h+='<div class=f style="height:352px;background:url(bg_%s.jpg) center bottom/cover">%s<div class=r style="bottom:26px">%s</div></div>'%(bg,'<div class=n>%s</div>'%lab if bg=='a' else '',box(k,n,t,q))
open('t3.html','w').write(head+h)
