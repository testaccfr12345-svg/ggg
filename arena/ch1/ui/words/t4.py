from strip2 import strip
from PIL import ImageFont
F=ImageFont.truetype('Merriweather-Regular.ttf',108)
s=open('t.html').read(); head=s[:s.index('<div class=f')]; h=''; a=13
def box(n,t,seed,kind):
    w=round(F.getlength(t)/4); W,H=w+50+2*a,42+2*a; f='r_%d.png'%seed; strip(W*2,H*2,seed).save(f)
    c='color:#f0b02c' if kind else 'color:#cfcac2'
    return '<div style="position:relative;width:%dpx;height:%dpx"><img src=%s style="position:absolute;left:0;top:0;width:100%%;height:100%%"><div style="position:absolute;left:%dpx;top:-17px;font:20px/28px MW;%s;text-shadow:0 1px 2px #000,0 1px 5px #000,0 0 12px rgba(0,0,0,.85)">%s</div><div style="position:absolute;left:%dpx;top:%dpx;font:27px/40px MW;color:#f4f1ec;white-space:nowrap">%s</div></div>'%(W,H,f,a+25,c,n,a+25,a,t)
for lab,k in (('1',0),('2',1)):
    for bg,n,t,q in (('a','Vargo','Twelve thousand. Where is it?',3),('s2','Marco','I know what day it is.',8)):
        h+='<div class=f style="height:352px;background:url(bg_%s.jpg) center bottom/cover">%s<div class=r style="bottom:24px">%s</div></div>'%(bg,'<div class=n>%s</div>'%lab if bg=='a' else '',box(n,t,q,k))
open('t4.html','w').write(head+h)
