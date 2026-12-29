import v3,v4
from v4 import *
def ramp(l,cs):
    ps=np.linspace(0,1,len(cs));cs=np.array(cs)/255.;return np.stack([np.interp(l,ps,cs[:,i]) for i in range(3)],-1)
def back2(bgc,cs,items):
    yy,xx=np.mgrid[0:H,0:W];bg=np.ones((H,W,3))*np.array(bgc)/255;r=np.hypot((xx-960)/1250.,(yy-420)/900.);bg=bg*(1.05-.20*np.clip(r,0,1)**2)[...,None]
    for k,x,top,h,fl,fg,rot in items:
        im=ZB[k].resize((int(ZB[k].width*h/ZB[k].height),h),Image.LANCZOS)
        if rot: im=im.rotate(rot,Image.BICUBIC,expand=True)
        def f(c):
            y=np.linspace(0,1,c.shape[0])[:,None];l=c@np.array([.45,.45,.10]);l=np.clip((l-.03)/.62,0,1)**.95;l=l*(1.08-.8*np.clip((y-.24)/.45,0,1))
            o=ramp(np.clip(l,0,1),cs);return o*(1-fg)+np.array(bgc)/255*.93*fg
        paste(bg,im,x,top+im.height,im.height,fl,f=f)
    return bg
OR=(226,78,38);ORC=[(38,6,14),(104,20,20),(176,44,26),(236,98,48),(255,158,92)]
if __name__=='__main__':
    ow=v3.world
    w=v3.world()
    A=[(1,205,60,1340,False,.0,0),(2,1715,40,1340,False,.0,0)]
    B=[(3,430,20,820,True,.62,0),(0,1500,0,820,True,.62,0)]+A
    a=comp(w,back2(OR,ORC,A),'v5a.png');b=comp(w,back2(OR,ORC,B),'v5b.png')
    YE=(240,184,58);c=comp(w,back2(YE,[(52,18,8),(128,58,14),(196,120,26),(244,190,70),(255,226,140)],A),'v5c.png')
    show([a,b,c])
