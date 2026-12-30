import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d, gaussian_filter
def strip(W,H,kind,seed): # W x H at 2x of the picture = 3 pixels a css point; the strip itself, 10 px air around
    r=np.random.default_rng(seed); S=2; w,h=W*S,H*S; y=np.arange(h); x=np.arange(w); air=12*S
    def n(k,s,a): v=gaussian_filter1d(r.normal(size=k),s*S,mode='nearest'); v-=v.mean(); return v/np.abs(v).max()*a*S
    u=y/h-.5
    if kind=='rough': # one stroke of a wide brush that stops: leans a little, a few short bristles, never a zigzag
        top=air+n(w,60,1.6)+n(w,7,.5); bot=h-air+n(w,60,1.6)+n(w,7,.5)
        def end(): 
            v=n(h,16,5)+n(h,5,2.2)
            for _ in range(4): c=r.uniform(.15,.85)*h; v+=r.choice([-1,1],p=[.35,.65])*np.exp(-((y-c)/(r.uniform(1.6,3.4)*S))**2)*r.uniform(3,8)*S
            return v
        L=air+9*S-end()-u*7*S; R=w-air-9*S+end()-u*7*S
    else: # clean: cut a little slanted, soft corners, nearly straight
        top=air+n(w,90,.9); bot=h-air+n(w,90,.9); L=air+4*S-u*13*S+n(h,20,.6); R=w-air-4*S-u*13*S+n(h,20,.6)
    X,Y=np.meshgrid(x,y); d=np.minimum(np.minimum(Y-top[None],bot[None]-Y),np.minimum(X-L[:,None],R[:,None]-X)); a=(d>0).astype(float)
    k=(5 if kind=='clean' else 1.6)*S; a=np.clip((gaussian_filter(a,k)-.5)*k*1.3+.5,0,1) # soft corners
    g=gaussian_filter(r.normal(size=(h,w)),(1.2*S,90*S)); g=g/np.abs(g).max() # long fine marks of the brush, one feels them more than one sees them
    v=np.clip(19+g*9,8,34); rgb=np.stack([v,v*.97,v*1.02],2); o=np.dstack([rgb,a*255*.96]).astype('uint8'); return Image.fromarray(o,'RGBA').resize((W,H),Image.LANCZOS)
