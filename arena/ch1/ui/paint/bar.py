"""the loading bar and the sliders: one brush stroke, the same thickness from end to end, both ends short and dry"""
from PIL import Image, ImageFilter
import numpy as np, glob, os
D=os.path.dirname(os.path.abspath(__file__))+'/'; rng=np.random.default_rng(11)
W,H=1600,76; s=Image.open(glob.glob(D+'t/Smear001/*Roughness.jpg')[0]).convert('L').crop((200,300,800,560)).resize((W,H*3),Image.LANCZOS)
s=np.asarray(s,float)[H:2*H]/255; s=(s-s.min())/(s.max()-s.min())
def walk(n,k,a): return np.interp(np.arange(n),np.linspace(0,n,k),rng.normal(size=k)*a)
yy,xx=np.mgrid[0:H,0:W]; top=9+walk(W,40,1.5)+walk(W,260,1.0); bot=H-9+walk(W,40,1.5)+walk(W,260,1.0)
a=np.clip(yy-top,0,1)*np.clip(bot-yy,0,1)
hair=np.repeat(rng.random(H//3+1),3)[:H]; l=6+hair*46; r=W-6-np.roll(hair,17)*52
a*=np.clip((xx-l[:,None])/5,0,1)*np.clip((r[:,None]-xx)/5,0,1)
for n,c in (('gold',(214,158,38)),('bone',(236,230,216))):
    o=np.zeros((H,W,4),'uint8')
    for i in range(3): o[...,i]=np.clip(c[i]*(.80+.34*s),0,255)
    o[...,3]=a*255; Image.fromarray(o).resize((W//2,H//2),Image.LANCZOS).save(D+f'a/bar_{n}.png')
