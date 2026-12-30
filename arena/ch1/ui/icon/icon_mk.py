import numpy as np
from PIL import Image,ImageFilter
S='/tmp/claude-0/s/397983799441/scratchpad/story/icon/';A='/home/user/ggg/arena/ch1/assets/files/'
N=1024;rng=np.random.default_rng(4)
def load(n,x0,y0,w):
    a=Image.open(S+n+'.png').convert('RGB').crop((x0,y0,x0+w,y0+w)).resize((N,N),Image.LANCZOS); return np.asarray(a,float)/255
def key(a):
    g=a[...,1]-np.maximum(a[...,0],a[...,2]); al=1-np.clip((g-.10)/.45,0,1)
    b=a.copy(); b[...,1]=np.minimum(b[...,1],np.maximum(b[...,0],b[...,2])*1.02); return b,np.asarray(Image.fromarray((al*255).astype('uint8')).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.8)),float)/255
def make(i,x0,y0,w,out,tear,eye):
    full,al=key(load(f'i{i}',x0,y0,w)); gun,ag=key(load(f'i{i}g',x0,y0,w))
    same=(np.abs(load(f'i{i}',x0,y0,w)-load(f'i{i}g',x0,y0,w)).max(-1)<.16).astype(float); same=np.asarray(Image.fromarray((same*255).astype('uint8')).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.8)),float)/255; ag=ag*same; Y,X_=np.mgrid[0:N,0:N]/N; ag*=1/(1+np.exp((Y-(.474-(X_-.136)*.085))*N/1.5))  # what the fist hides stays hidden
    bgm=Image.fromarray(((al<.5)*255).astype('uint8')).copy(); from PIL import ImageDraw
    for q in ((2,2),(N-3,2),(2,N-3),(N//2,2),(2,N//2),(N-3,int(N*.45)),(N-3,int(N*.55)),(N-3,int(N*.36))):
        if bgm.getpixel(q)==255: ImageDraw.floodfill(bgm,q,128)
    hole=np.asarray(Image.fromarray(((np.array(bgm)==255)*255).astype('uint8')).filter(ImageFilter.MinFilter(21)).filter(ImageFilter.MaxFilter(27)).filter(ImageFilter.GaussianBlur(1)),float)/255
    al=np.maximum(al,hole); full=full*(1-hole[...,None])+.07*hole[...,None]
    nut=np.clip((np.minimum(full[...,0],full[...,1])-full[...,2]-.16)/.12,0,1); yy,xx=np.mgrid[0:N,0:N]/N; nut*=(yy>.80)*(xx>.62)*(xx<.86)*al  # the nut of Marco: the second gold thing
    nut=np.asarray(Image.fromarray((nut*255).astype('uint8')).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1)),float)/255; warmnut=full.copy()
    L=full@np.array([.46,.36,.18]); L=np.clip((L-.12)/.80,0,1)**1.35; L=L*L*(3-2*L)*.5+L*.5
    yy,xx=np.mgrid[0:N,0:N]/N  # the lamp burned his left eye pale: more contrast right there
    m=np.exp(-(((xx-eye[0])/.055)**2+((yy-eye[1])/.045)**2)**2); L=L*(1-m)+np.clip((L-.50)/.42,0,1)*.93*m
    grain=np.asarray(Image.fromarray((rng.random((N//2,N//2))*255).astype('uint8')).resize((N,N)),float)/255-.5
    L=np.clip(L+grain*.16*(.3+L*(1-L)*2.6),0,1); bw=np.stack([.03+L*.93,.03+L*.90,.035+L*.84],-1)
    # gold paper, and the torn dark side behind the gun
    p=Image.open(A+'Ui_P_SlabGold.png').convert('RGB').crop((60,430,560,880)).resize((N,N),Image.LANCZOS); bg=np.asarray(p,float)/255
    y=np.arange(N); n=np.convolve(rng.normal(0,1,N+80),np.hanning(75)/37,'same')[40:-40]*70+np.convolve(rng.normal(0,1,N+80),np.hanning(33)/16,'same')[40:-40]*16
    e=tear[0]+(tear[1]-tear[0])*y/N+n; X=np.arange(N)[None]; d=(X-e[:,None]); rim=8+5*np.convolve(rng.normal(0,1,N+80),np.hanning(31)/15,'same')[40:-40]*2.2
    dark=1/(1+np.exp(d/1.2)); rm=1/(1+np.exp((d-rim[:,None])/1.2))-dark
    sh=np.asarray(Image.open(A+'Ui_P_PicShop.png').convert('L').crop((560,190,800,430)).resize((N,N)),float)/255
    night=np.clip(sh*.22,0,.2)[...,None]*np.array([1,.97,.9])+.025+grain[...,None]*.03
    shade=np.clip(1-np.exp(-np.clip(d-rim[:,None],0,None)/26)*.55,0,1)
    im=bg*shade[...,None]*(1-dark-rm)[...,None]+night*dark[...,None]+np.array([.90,.87,.79])*rm[...,None]
    # his shadow on the paper
    s=np.asarray(Image.fromarray((np.roll(np.roll(al,16,1),14,0)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(12)),float)/255
    im*=(1-.45*s*(1-dark))[...,None]
    im=im*(1-al[...,None])+bw*al[...,None]
    gg=gun@np.array([.35,.5,.15]); t=np.clip((gg-.08)/.80,0,1)[...,None]; warm=np.concatenate([.10+t*1.0,.05+t**1.25*.80,.01+t**2.2*.42],-1)
    q=np.clip((warmnut@np.array([.35,.5,.15])-.10)/.72,0,1)[...,None]; gold=np.concatenate([.12+q*1.0,.06+q**1.25*.80,.01+q**2.2*.42],-1); im=im*(1-nut[...,None])+np.clip(gold,0,1)*nut[...,None]
    c=np.clip(warm*.72+gun*np.array([1.05,.86,.42])*.36,0,1); im=im*(1-ag[...,None])+c*ag[...,None]
    Image.fromarray((np.clip(im,0,1)*255).astype('uint8')).save(S+out)
import sys
make(2,452,52,690,'C.png',(560,330),(.80,.436))
a=Image.open(S+'C.png'); a.resize((512,512),Image.LANCZOS).filter(ImageFilter.UnsharpMask(1,50,2)).save(S+'TheHit_icon_512.png')
c=Image.new('RGB',(1000,820),(35,36,40)); c.paste(a.resize((810,810),Image.LANCZOS),(5,5)); c.paste(a.resize((150,150),Image.LANCZOS),(830,5)); c.paste(a.resize((64,64),Image.LANCZOS),(830,170)); c.save(S+'abc.jpg',quality=90)
