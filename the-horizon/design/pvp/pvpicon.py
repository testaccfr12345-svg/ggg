from PIL import Image,ImageDraw
K=2048/24
def new(): a=Image.new('L',(2048,2048),0); return a,ImageDraw.Draw(a)
def line(d,p,closed=False,w=2.1):
    q=[(x*K,y*K) for x,y in p]; q=q+[q[0]] if closed else q
    for i in range(len(q)-1): d.line([q[i],q[i+1]],fill=255,width=int(w*K))
    for x,y in q: r=w/2*K; d.ellipse([x-r,y-r,x+r,y+r],fill=255)
def save(a,n,i):
    a=a.resize((512,512),Image.LANCZOS); im=Image.merge('RGBA',[Image.new('L',a.size,255)]*3+[a]); im.save(n); im.save('../promo/sc/live/cache/assets/%d_vlatest.bin'%i,'PNG'); print(n,a.getbbox())
a,d=new(); line(d,[(2.4,21.6),(12.6,11.4)]); line(d,[(21.6,2.4),(19.6,10.2),(14.6,13.2),(10.8,9.4),(13.8,4.4)],True); line(d,[(7.0,13.6),(10.4,17.0)]); save(a,'pvp_icon.png',990000002)
a,d=new(); line(d,[(12,4.5),(12,19.5)]); line(d,[(4.5,12),(19.5,12)]); save(a,'plus_standin.png',990000003)
