import pickle,numpy as np,sys
from PIL import Image, ImageFilter
from scipy import ndimage as nd
o=pickle.load(open('masks.pkl','rb')); rng=np.random.default_rng(7)
Q=1.75; W,H=2600,1720
PLACE=[(7,1300,850,34),(9,980,285,172),(5,1500,250,92),(4,1725,340,66),(21,2110,500,182),(22,2430,255,86),(17,2030,1205,210),(18,2430,960,82),(13,1300,1375,176),(16,1655,1460,80),(11,590,1260,192),(0,440,640,98),(1,230,825,68),(2,880,820,132),(8,1660,850,88)]
def noise(h,w,base,oct=5,seed=0):
    r=np.random.default_rng(seed); out=np.zeros((h,w),np.float32); amp=1; tot=0
    for i in range(oct):
        s=base/2**i; n=r.random((int(h/s)+4,int(w/s)+4)).astype(np.float32); z=nd.zoom(n,(h/(n.shape[0]-3),w/(n.shape[1]-3)),order=3)[:h,:w]
        out+=amp*z; tot+=amp; amp*=.5
    return out/tot
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def C(*c): return np.array(c,np.float32)
def smooth(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
land=np.zeros((H,W),bool); idx=np.full((H,W),-1,np.int16); relief=np.zeros((H,W),np.float32)
for j,(i,cx,cy,R) in enumerate(PLACE):
    q=o[i]; f=R/(q['r']*3); m=nd.zoom(nd.gaussian_filter(q['m'].astype(np.float32),2.2),f,order=1)>.5
    g=nd.zoom(q['g'],f,order=1)[:m.shape[0],:m.shape[1]]
    x=int(round(cx-(q['cx']-q['X'])*3*f)); y=int(round(cy-(q['cy']-q['Y'])*3*f)); h,w=m.shape
    ys,xs=max(0,-y),max(0,-x); ye,xe=min(h,H-y),min(w,W-x); m=m[ys:ye,xs:xe]; g=g[ys:ye,xs:xe]; sl=(slice(y+ys,y+ye),slice(x+xs,x+xe))
    land[sl]|=m; idx[sl][m]=i
    # real hills: light and dark sides taken from the old drawing, tree marks smoothed away
    wt=nd.gaussian_filter(m.astype(np.float32),5*Q); l=nd.gaussian_filter(np.where(m,g,0),5*Q)/np.maximum(wt,1e-3); bw=nd.gaussian_filter(m.astype(np.float32),34*Q); b=nd.gaussian_filter(np.where(m,g,0),34*Q)/np.maximum(bw,1e-3)
    relief[sl]=np.where(m,(l-b)/max(6,float(np.std((l-b)[m]))),relief[sl])
din=nd.distance_transform_edt(land)/Q; dout=nd.distance_transform_edt(~land)/Q; din*=np.where(idx==7,2.7,1)
n1=noise(H,W,60*Q,5,1); n2=noise(H,W,16*Q,4,2); n3=noise(H,W,300*Q,4,3)
# sea
deep,mid,shal,foam=C(24,58,68),C(33,80,90),C(72,142,142),C(150,196,184)
sea=mix(np.broadcast_to(deep,(H,W,3)),np.broadcast_to(mid,(H,W,3)),smooth(n3,.35,.7)*.6)
d2=dout+(n1-.5)*26
sea=mix(sea,mid,smooth(d2,95,24)*.8); sea=mix(sea,shal,smooth(d2,40,3)*.72)
sea+=((n2-.5)*7)[...,None]
sea=mix(sea,foam,np.exp(-((dout-3)/2.2)**2)*.42)
sh=np.roll(nd.gaussian_filter(land.astype(np.float32),5*Q),(15,12),(0,1)); sea*=(1-.34*sh)[...,None]
B={'grass':((104,134,62),(84,116,52),(196,178,122)),'jungle':((62,98,46),(46,80,40),(190,172,118)),'savannah':((196,158,78),(176,134,62),(214,186,126)),'desert':((222,168,98),(204,142,78),(232,190,128)),
   'swamp':((132,134,74),(108,116,66),(156,140,92)),'snow':((226,232,236),(200,212,222),(206,206,200)),'arctic':((224,232,238),(198,214,226),(180,202,214)),'sand':((222,196,142),(206,174,118),(232,210,160))}
img=sea.copy()
bi=np.array([q['b'] for q in o]+['none'])[idx]
for b,(c1,c2,sand) in B.items():
    m=bi==b; col=mix(np.broadcast_to(C(*c1),(H,W,3)),np.broadcast_to(C(*c2),(H,W,3)),smooth(n1,.38,.62))
    beach=smooth(din+(n1-.5)*14,11,4) if b not in('swamp',) else smooth(din+(n1-.5)*8,5,2)
    col=mix(col,C(*sand),beach); img[m]=col[m]
# swamp pools
sw=(bi=='swamp')&(din>9); pool=smooth(n2*.4+n1*.6,.43,.39)*sw; img=mix(img,C(58,98,90),pool*.9)
# rock on the steepest real slopes
gy,gx=np.gradient(nd.gaussian_filter(relief,2)); inner=smooth(din,6,26)
hill=np.clip(relief,-2.6,2.6)*inner
rock=smooth(-relief+(n2-.5)*.8,1.25,1.9)*inner*np.isin(bi,['grass','jungle','savannah','snow','arctic','desert'])
rc=np.zeros_like(img); 
for b,c in {'grass':(116,106,86),'jungle':(92,88,70),'savannah':(140,104,66),'desert':(168,112,68),'snow':(132,144,156),'arctic':(150,174,192)}.items(): rc[bi==b]=c
img=np.where(land[...,None],img*(1-rock[...,None]*.7)+rc*rock[...,None]*.7,img)
# sun from the upper left on hills + fine ground
hgt=nd.gaussian_filter(n1,1.5)*20+np.minimum(din,26)*.35; hy,hx=np.gradient(hgt); fine=np.clip((hx+hy)*.55*Q,-.16,.16)
white=np.isin(bi,['snow','arctic']); shade=1+land*(hill*np.where(white&(hill>0),.03,.105)+fine*inner*np.where(white,.45,.7))-.05*white; img*=shade[...,None]
np.savez('ground2.npz',img=np.clip(img,0,255).astype(np.uint8),din=din.astype(np.float16),land=land,rock=rock.astype(np.float16),pool=pool.astype(np.float16)); pickle.dump(bi,open('bi2.pkl','wb'))
print(W,H,land.mean().round(3))
