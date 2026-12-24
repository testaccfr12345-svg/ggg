# same drawings, sized for the screen (no big shrinking in the game = no pixel edges). run after images.js / tut.py
import subprocess, numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter
D='/home/user/ggg/the-horizon/tutorial/images/'; H='/tmp/claude-0/s/616169558719/scratchpad/tut/head512.png'
def shape(a,w,h,s): # alpha only, white everywhere; no blur: measured, sizes match 2x / 3x phones and PC
    a=np.asarray(Image.fromarray(a).resize((w,h),Image.LANCZOS)).astype(float); a=gaussian_filter(a,s) if s else a
    r=np.full((h,w,4),255,'u1'); r[...,3]=np.clip(a.round(),0,255); return r
big=np.asarray(Image.open(D+'big/marks.png'))[...,3]; k=big.shape[0]//512
sheet=np.full((512,512,4),255,'u1'); sheet[...,3]=0
sheet[:256,:256]=shape(big[:256*k,:256*k],256,256,0); sheet[:256,256:384]=shape(big[:256*k,256*k:384*k],128,256,0); sheet[:144,384:480]=shape(big[:192*k,384*k:512*k],96,144,0)
Image.fromarray(sheet).save(D+'marks.png'); l=np.asarray(Image.open(D+'big/line.png'))[...,3]; Image.fromarray(shape(l,64,256,0)).save(D+'line.png')
h=Image.open(D+'big/uncle_stone.png'); a=np.asarray(h).astype(float); al=a[...,3:]/255
p=np.concatenate([a[...,:3]*al,a[...,3:]],2)
q=np.clip(np.stack([np.asarray(Image.fromarray(p[...,i].astype('f4')).resize((320,320),Image.LANCZOS)) for i in range(4)],2),0,255)
c=q[...,:3]/np.maximum(q[...,3:]/255,1e-3); from scipy.ndimage import distance_transform_edt as dt
m=q[...,3]<8; ix=dt(m,return_distances=False,return_indices=True); c=np.where(m[...,None],c[ix[0],ix[1]],c)
o=np.concatenate([np.clip(c,0,255),q[...,3:]],2).round().astype('u1'); Image.fromarray(o).save(D+'uncle_stone.png'); print([ (n,Image.open(D+n+'.png').size) for n in('uncle_stone','marks','line')])
