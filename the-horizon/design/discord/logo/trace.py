import numpy as np,json
from PIL import Image,ImageDraw
from scipy.optimize import minimize
a=np.asarray(Image.open('current.png').convert('L'),np.float32)/255;x0,y0=291,308;a=np.clip(a[y0:476,x0:739]/.98,0,1);H,W=a.shape
P=np.array([(30,421),(349,160),(422,208),(613,28),(790,208),(862,160),(1170,421),(862,233),(831,248),(908,329),(613,105),(299,329),(380,248),(349,233)],float)*(W/1200)
S=8
def R(p):
    im=Image.new('L',(W*S,H*S));ImageDraw.Draw(im).polygon([(float(x)*S,float(y)*S) for x,y in p],fill=255);return np.asarray(im.resize((W,H),Image.BOX),np.float32)/255
e=lambda p:float(((R(p)-a)**2).sum())
best=e(P);print('start',best)
for st in(1.2,.6,.3,.15):
    for _ in range(4):
        for i in range(14):
            for d in((st,0),(-st,0),(0,st),(0,-st)):
                q=P.copy();q[i]+=d;v=e(q)
                if v<best:best,P=v,q
print('end',best,'overlap %.3f'%(np.minimum(R(P),a).sum()/np.maximum(R(P),a).sum()));P-=[P[:,0].min(),P[:,1].min()];P/=P[:,0].max()
json.dump(P.round(5).tolist(),open('mountain.json','w'));print(P.round(3).tolist())
