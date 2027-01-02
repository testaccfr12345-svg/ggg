"""final sheets: flash 4x4, puff 8x8, wisp 8x8"""
import numpy as np
from PIL import Image
from scipy.ndimage import zoom, gaussian_filter, map_coordinates
from flash import RAMP
def streak(e):
    n=e.shape[0]; c=(n-1)/2; Y,X=np.mgrid[0:n,0:n].astype(np.float32); o=np.zeros_like(e); W=0
    for i in range(14):
        k=1-0.030*i; w=1-0.055*i; o+=w*map_coordinates(e,[c+(Y-c)*k,c+(X-c)*k],order=1); W+=w
    return o/W
def flash_sheet(px=256):
    e=np.concatenate([np.load('flash_0.npz')['e'],np.load('flash_8.npz')['e']]).astype(np.float32); n=e.shape[1]; m=int(n*0.20); S=np.zeros((px*4,px*4,4),np.uint8)
    for i in range(16):
        a=e[i][m:n-m,m:n-m]; s=streak(a); g=0.55*a+0.75*s; Y,X=np.mgrid[0:g.shape[0],0:g.shape[1]]; r=np.hypot(X-g.shape[1]/2,Y-g.shape[0]/2)/(g.shape[1]/2); weak=i%4==3
        g=g/np.percentile(g,99.6)*(0.62 if weak else 1.0); g=g+(0.0 if weak else 0.85)*np.exp(-(r/0.16)**2); g=np.clip(g,0,1)**0.80; g*=np.clip((1-r)/0.18,0,1); g=np.clip(zoom(g,px/g.shape[0],order=3),0,1)[:px,:px]
        R=[(0,0,0),(1.0,.36,.16),(1.0,.60,.30),(1.0,.80,.56),(1.0,.95,.84)]; K=[0,.18,.42,.70,1]; col=np.stack([np.interp(g,K,[q[c] for q in R]) for c in range(3)],-1); al=np.clip(g*1.15,0,1); y,x=i//4*px,i%4*px; S[y:y+px,x:x+px,:3]=np.clip(col,0,1)*255; S[y:y+px,x:x+px,3]=al*255
    Image.fromarray(S,'RGBA').save('GunFlash.png')
def book(src,dst,px=128,gain=1.0,crop=0,box=None):
    d=np.load(src); L,A=d['l'].astype(np.float32),d['a'].astype(np.float32); A=1-(1-np.clip(A,0,.98))**gain
    if box: h0,w0=L.shape[1:]; y0,y1,x0,x1=[int(v*u) for v,u in zip(box,(h0,h0,w0,w0))]; L,A=L[:,y0:y1,x0:x1],A[:,y0:y1,x0:x1]
    if crop: q=int(L.shape[1]*crop); L,A=L[:,q-7:-q-7,q:-q],A[:,q-7:-q-7,q:-q]
    S=np.zeros((px*8,px*8,4),np.uint8); n=A.shape[1]; e=np.minimum(np.arange(n),np.arange(n)[::-1])/(n*0.07); E=np.clip(np.minimum.outer(e,e),0,1); E[-int(n*.07):]=np.clip(e,0,1)[None] if 'wisp' in src else E[-int(n*.07):]
    for i in range(64):
        im=Image.fromarray(np.dstack([(np.clip(L[i],0,1)*255).astype(np.uint8)]*3+[(np.clip(A[i]*E,0,1)*255).astype(np.uint8)]),'RGBA').resize((px,px),Image.LANCZOS); S[i//8*px:(i//8+1)*px,i%8*px:(i%8+1)*px]=np.array(im)
    Image.fromarray(S,'RGBA').save(dst)
if __name__=='__main__':
    flash_sheet(); book('puff3_4.npz','GunPuff.png',gain=1.9,crop=0.15); book('wisp3_6.npz','GunWisp.png',gain=5.0,box=(.41,.99,.21,.79))
    f=Image.open('GunFlash.png'); o=Image.new('RGB',(1600,404),(12,14,18)); B=np.array(o).astype(np.float32)
    for i in range(8):
        k=[0,1,2,3,4,6,9,14][i]; t=np.array(f.crop((k%4*256,k//4*256,k%4*256+256,k//4*256+256)).resize((200,200),Image.LANCZOS)).astype(np.float32); B[0:200,i*200:i*200+200]+=t[...,:3]*t[...,3:]/255
    o=Image.fromarray(np.clip(B,0,255).astype(np.uint8)); w=Image.open('GunWisp.png')
    for i,k in enumerate((3,8,14,20,28,36,46,56)): t=w.crop((k%8*128,k//8*128,k%8*128+128,k//8*128+128)).resize((200,200),Image.LANCZOS); o.paste(t,(i*200,204),t)
    o.save('look.png')
