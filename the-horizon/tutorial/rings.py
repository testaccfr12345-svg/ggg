# circles for the buttons, hand-drawn look, smooth: round, wide (tabs), long (Craft). each one is drawn in its own shape (never stretched) + the dark layer with a hole of the same shape.
# sheet 1024x512, white, alpha only. each tile has a 4 px border. run: rings.py  (paint line + head: sharp.py)
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as gf, label, distance_transform_edt as edt
D='/home/user/ggg/the-horizon/tutorial/images/'; SS=6
#        x   y   w   h   line px  corner  wobble  hole x, y
TILES=dict(round=(4,4,192,192,10.4,2.0,.92,204,4),wide=(612,4,208,116,8.0,2.15,.85,612,132),long=(4,212,480,116,8.2,2.7,.9,4,340)); SOFT=.5
def stroke(o,px,py,k):
    # smooth pen line: distance to the line minus its half width. px, py, k in tile pixels
    H,W=o.shape; xs=(np.arange(W)+.5)/SS; ys=(np.arange(H)+.5)/SS
    for x,y,q in zip(px,py,k):
        r=q+1.5; x0,x1=int(max((x-r)*SS,0)),int(min((x+r)*SS+1,W)); y0,y1=int(max((y-r)*SS,0)),int(min((y+r)*SS+1,H)); e=np.hypot(xs[x0:x1][None]-x,ys[y0:y1][:,None]-y)-q; np.minimum(o[y0:y1,x0:x1],e,out=o[y0:y1,x0:x1])
def arrow(w,h,a,b,c,line,head):
    # shaft = one soft curve, head = two short strokes that meet in the tip. a, b, c, line, head in tile pixels
    o=np.full((h*SS,w*SS),9e9); a,b,c=map(np.array,(a,b,c)); bez=lambda p,q,r,t:p*(1-t)**2+2*q*t*(1-t)+r*t*t; t=np.linspace(0,1,1200)[:,None]
    pen=lambda t,e:line/2*(e+(1-e)*np.sin(np.pi*np.minimum(1,.08+t[:,0]*.95)))*(1+.05*np.sin(t[:,0]*9+.6))
    p=bez(a,b,c,t); stroke(o,p[:,0],p[:,1],pen(t,.6)); g=np.arctan2(c[1]-b[1],c[0]-b[0]); at=lambda d,v:c-d*np.array([np.cos(g+v),np.sin(g+v)])
    for v in(-.62,.55): p=bez(c,at(head*.5,v*.8),at(head,v),t); stroke(o,p[:,0],p[:,1],line/2*(1-.22*t[:,0]))
    m=o<0; assert not(m[0].any() or m[-1].any() or m[:,0].any() or m[:,-1].any()); return m
def ring(w,h,line,n,wob):
    W,H=w*SS,h*SS; N=6000; t=np.linspace(0,1,N); a=-2.2+t*6.75; R=min(w,h)/2; m=line/2+R*(.05+.018)*wob+2.2; rx,ry=w/2-m,h/2-m; c,s=np.cos(a),np.sin(a); px=np.sign(c)*np.abs(c)**(2/n)*rx; py=np.sign(s)*np.abs(s)**(2/n)*ry
    # even spacing along the line, then push it in / out a little like a hand does
    d=np.r_[0,np.cumsum(np.hypot(np.diff(px),np.diff(py)))]; u=np.linspace(0,d[-1],N); px,py=np.interp(u,d,px),np.interp(u,d,py); tx,ty=np.gradient(px),np.gradient(py); q=np.hypot(tx,ty); nx,ny=ty/q,-tx/q; f=u/d[-1]
    nx,ny=[gf(v,40,mode='nearest') for v in(nx,ny)]; off=((f-.5)*.10+.018*np.sin(a*3+1))*R*wob; px,py=w/2+px+nx*off,h/2+py+ny*off
    k=line/2*(.5+.5*np.sin(np.pi*np.minimum(1,.08+f*.95)))*(1+.06*np.sin(f*17+.7)+.04*np.sin(f*41))
    o=np.full((H,W),9e9); stroke(o,px[::3],py[::3],k[::3])
    ink=o<0; lab,_=label(o>3); mid=lab==lab[H//2,W//2]; assert not(mid[0].any() or mid[-1].any() or mid[:,0].any() or mid[:,-1].any())
    # the dark ends under the middle of the line
    dark=~(edt(~mid)<(3+line*.42)*SS); return ink,dark
def small(m,w,h): return np.clip(gf(np.asarray(Image.fromarray(m.astype('f4')).resize((w,h),Image.BOX)).astype(float),SOFT,mode='nearest'),0,1)
if __name__=='__main__':
    A=np.zeros((512,1024)); at=lambda k,x,y,*P:[((p-x)*k,(q-y)*k) for p,q in P]
    A[4:196,404:500]=small(arrow(96,192,*at(2.4,605,266,(612,270),(640,304),(618,343.2)),6.7,26.4),96,192)
    A[4:148,508:604]=small(arrow(96,144,*at(4,436,105,(448,108),(452.5,121),(444.6,138)),12.4,42),96,144)
    for n,(x,y,w,h,l,c,wb,hx,hy) in TILES.items():
        i,d=ring(w,h,l,c,wb); A[y:y+h,x:x+w]=small(i,w,h); A[hy-4:hy+h+4,hx-4:hx+w+4]=1; A[hy:hy+h,hx:hx+w]=small(d,w,h); print(n,'edge of the dark tile',A[hy,hx:hx+w].min().round(3),A[hy:hy+h,hx].min().round(3))
    o=np.full((512,1024,4),255,'u1'); o[...,3]=(A*255).round(); Image.fromarray(o).save(D+'marks.png')
