import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d, gaussian_filter
def strip(W,H,seed,air=26): # our own stroke, drawn by numbers: straight above and below, it lifts off at both ends in short bristles
    r=np.random.default_rng(seed); S=4; w,h=W*S,H*S; A=air*S; y=np.arange(h); x=np.arange(w)
    def n(k,s,a): v=gaussian_filter1d(r.normal(size=k),s*S,mode='nearest'); v-=v.mean(); return v/np.abs(v).max()*a*S
    top=A+n(w,150,2.6)+n(w,26,.9)+n(w,3,.35); bot=h-A+n(w,150,2.6)+n(w,26,.9)+n(w,3,.35)
    def end(): # bristles: many thin ones, some longer, thinner toward the corners
        v=n(h,.8,4.5)+n(h,2.6,5)+n(h,14,5); u=np.clip((y-A)/(h-2*A),0,1); return v-9*S*np.abs(2*u-1)**5
    L=A-end(); R=w-A+end(); X,Y=np.meshgrid(x,y)
    ed=np.minimum(X-L[:,None],R[:,None]-X); a=np.clip(np.minimum(Y-top[None],bot[None]-Y)/(1.3*S)+.5,0,1)*np.clip(ed/(2.2*S)+.5,0,1)
    dry=gaussian_filter(r.normal(size=(h,w)),(.9*S,16*S)); dry/=dry.std(); near=np.clip(1-ed/(26*S),0,1)**1.6; a*=np.clip(1-near*np.clip(dry*.9-.15,0,1),0,1) # dry paint near the ends
    m=gaussian_filter(r.normal(size=(h,w)),(1.0*S,80*S)); m/=np.abs(m).max(); a*=.93+.05*m # it breathes a little
    g=np.full((h,w),9.); return Image.fromarray(np.dstack([g,g*.95,g*.95,np.clip(a,0,1)*255]).astype('uint8'),'RGBA').resize((W*2,H*2),Image.LANCZOS)

if __name__ == '__main__': # the picture of the game: ends of 130 px stay, the middle is stretched (HudText, Ui.strip "talk")
    import sys; strip(512, 136, 3).save(sys.argv[1])
