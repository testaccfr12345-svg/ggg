"""the loading bar and the sliders = his first brush stroke (line_*3), only its end is new: it keeps its thickness and is cut nearly straight, a little wiggly.
stroke(name, w): the bar cut at w of 620 with the same end"""
from PIL import Image
import numpy as np, os
D=os.path.dirname(os.path.abspath(__file__))+'/'
def body(a):
    al=a[...,3]/255; H,W=al.shape; mid,th=np.zeros(W),np.zeros(W)
    for x in range(W):
        c=np.nonzero(al[:,x]>.4)[0]; c=c[np.abs(c-np.interp(x,[0,350,620],[45,36,28]))<20]
        if len(c): mid[x],th[x]=c.mean(),c.max()-c.min()+1
    g=np.exp(-np.linspace(-2,2,31)**2); smooth=lambda v: np.convolve(np.pad(v,15,'edge'),g/g.sum(),'valid')
    m2,t2=smooth(mid),smooth(th); m2[:50],t2[:50]=mid[:50],th[:50]; return m2,t2
def stroke(col,w,cap=52,rough=1.0,slant=0.0): # rough = how much the end wiggles (small bars need more)
    a=np.asarray(Image.open(D+f'a/line_{col}3.png').convert('RGBA'),float); H,W=a.shape[:2]; mid,th=body(a)
    a[np.abs(np.mgrid[0:H,0:W][0]-np.interp(np.arange(W),[0,350,620],[45,36,28])[None])>22]=0 # the loose spots beside the stroke go
    out=np.zeros((H,w,4)); y=np.arange(H)
    want=lambda x: 29-1.5*np.sin(x/90)
    line=lambda x: np.interp(x,[0,350,620],[45,37,33])
    def column(src,line,k,flip):
        ys=(y-line)/k; ys=mid[src]+(-ys if flip else ys)
        lo=np.floor(ys).astype(int); f=(ys-lo)[:,None]; ok=(lo>=0)&(lo<H-1); lo=np.clip(lo,0,H-2)
        return np.where(ok[:,None],a[lo,src]*(1-f)+a[lo+1,src]*f,0)
    for x in range(w):
        e=w-1-x; src=x if x<=470 else 940-x
        src=src if x>=110 else 220-x; c=column(src,line(x),want(x)/max(th[src],1),False) # the start as thick as the rest: his pointed tip is gone
        out[:,x]=c
    # the end: cut nearly straight, a little wiggly, 4 times finer than the picture so it stays clean
    big=Image.fromarray(np.uint8(np.clip(out,0,255))).resize((w*3,H*3),Image.LANCZOS); o=np.asarray(big,float).copy(); yy=np.arange(H*3)/3
    r=np.random.default_rng(3); wig=1.5*np.sin(yy/2.9+.6)+.8*np.sin(yy/1.3)+np.interp(yy,np.linspace(0,H,60),r.normal(size=60)*.3)
    o[...,3]*=np.clip((w-6*rough-abs(slant)*15+wig*rough+(line(w)-yy)*slant)[:,None]*3-np.arange(w*3)[None],0,1)
    wag=1.3*np.sin(yy/2.4+2.1)+.9*np.sin(yy/1.15+.4)+np.interp(yy,np.linspace(0,H,60),r.normal(size=60)*.3)
    o[...,3]*=np.clip(np.arange(w*3)[None]-(6*rough+abs(slant)*15+wag*rough+(line(0)-yy)*slant)[:,None]*3,0,1); return Image.fromarray(np.uint8(np.clip(o,0,255)))
if __name__=='__main__':
    stroke('bone',620).save(D+'a/bar_bone.png'); stroke('gold',620).save(D+'a/bar_gold.png'); stroke('gold',406).save(D+'a/bar_gold_part.png')
    o=Image.new('RGB',(1240,330),(8,8,8))
    for i,n in enumerate(('gold','gold_part')): q=Image.open(D+f'a/bar_{n}.png'); q=q.resize((q.width*2//3,160)); o.paste(q,(0,i*165),q)
    o.save(D+'n.png')
