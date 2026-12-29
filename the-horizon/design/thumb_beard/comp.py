import numpy as np,sys
from PIL import Image,ImageFilter,ImageDraw
W,H=1920,1080
man=Image.open('man.png').resize((W,H),Image.LANCZOS);hair=np.asarray(Image.open('hair.png').resize((W,H),Image.LANCZOS)).astype(float)/255
M=np.asarray(man).astype(float)/255
def lerp(a,b,t): return a+(b-a)*t
def sky():
    y=np.linspace(0,1,H)[:,None,None];top=np.array([10,20,48])/255;mid=np.array([28,72,120])/255;low=np.array([70,140,170])/255
    s=np.where(y<.55,lerp(top,mid,y/.55),lerp(mid,low,(y-.55)/.45));s=np.repeat(s,W,1)
    r=np.random.default_rng(4);im=Image.new('L',(W*2,H*2));d=ImageDraw.Draw(im)
    for _ in range(420):
        x,yy=r.integers(0,W*2),r.integers(0,H*1.2);k=r.choice([1,1.6,2.4,3.4],p=[.5,.3,.15,.05]);d.ellipse((x-k,yy-k,x+k,yy+k),fill=int(r.integers(130,255)))
    st=np.asarray(im.resize((W,H),Image.LANCZOS)).astype(float)[...,None]/255
    return s+st*np.array([1,.96,.85])*.9
def moon(s,cx,cy,R):
    yy,xx=np.mgrid[0:H,0:W];d=np.hypot(xx-cx,yy-cy);a=np.clip(R-d+.5,0,1)[...,None]
    g=np.exp(-np.maximum(d-R,0)/70)[...,None]*.35
    s=s+g*np.array([.75,.85,1]);return s*(1-a)+a*np.array([1,.95,.82])
def build(world,bg,out,shade=.75):
    L=M[...,:3]@np.array([.3,.59,.11]);hm=hair>.5
    lo,hi=np.percentile(L[hm],[2,99.5]);t=np.clip((L-lo)/(hi-lo),0,1)
    det=(.62+.75*t)[...,None]
    inside=np.clip(world*lerp(1,det,shade)+(t[...,None]**2.2)*.10,0,1)
    base=M[...,:3]
    rgb=base*(1-hair[...,None])+inside*hair[...,None]
    al=M[...,3:4];o=bg*(1-al)+rgb*al
    im=Image.fromarray((np.clip(o,0,1)*255).astype('uint8'));im.save(out);return im
if __name__=='__main__':
    w=moon(sky(),690,300,62)
    ims=[]
    for i,c in enumerate([(233,185,73),(226,92,48),(238,226,198),(120,196,170)]):
        ims.append(build(w,np.ones((H,W,3))*np.array(c)/255,f't{i}.png'))
    s=Image.new('RGB',(1600,900))
    for i,m in enumerate(ims): s.paste(m.resize((800,450),Image.LANCZOS),(i%2*800,i//2*450))
    s.save('s.jpg',quality=90)
