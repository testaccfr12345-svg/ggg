import pickle,numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/'
a=np.asarray(Image.open(S+'map/real_map.jpg').convert('RGB')).astype(np.float32)
o=pickle.load(open('masks.pkl','rb')); Z=3
for i in (4,9):
    q=o[i]; R=int(q['r']*1.6+16); X,Y=int(q['cx'])-R,int(q['cy'])-R
    g=nd.zoom(a[Y:Y+2*R,X:X+2*R].mean(2),Z,order=1); c0=((q['cx']-X)*Z,(q['cy']-Y)*Z); r=q['r']*Z
    N=1080; th=np.arange(N)*2*np.pi/N; rr=np.arange(r*.7,r*1.5,1.0)
    P=nd.map_coordinates(nd.gaussian_filter(g,1),[c0[1]+np.outer(np.sin(th),rr),c0[0]+np.outer(np.cos(th),rr)],order=1)
    cost=np.clip(P-45,0,None)/20; T=np.concatenate([cost,cost,cost]); D=T.copy(); B=np.zeros(T.shape,np.int16); K=6
    for n in range(1,len(T)):
        best=D[n-1].copy(); bi=np.zeros(len(rr),np.int16)
        for s in range(-K,K+1):
            v=np.full(len(rr),1e9,np.float32)
            if s>0: v[s:]=D[n-1][:-s]
            elif s<0: v[:s]=D[n-1][-s:]
            else: v=D[n-1]
            v=v+abs(s)*.12; w=v<best; best=np.where(w,v,best); bi=np.where(w,s,bi)
        D[n]=T[n]+best; B[n]=bi
    p=int(np.argmin(D[-1])); path=[p]
    for n in range(len(T)-1,0,-1): p-=B[n][p]; path.append(p)
    path=np.array(path[::-1])[N:2*N]; rad=rr[path]
    im=Image.new('L',g.shape[::-1]); ImageDraw.Draw(im).polygon([(c0[0]+x*np.cos(t),c0[1]+x*np.sin(t)) for x,t in zip(rad,th)],fill=1)
    m=np.asarray(im)>0; print(q['b'],'size vs expected',round(m.sum()/(np.pi*r*r),2),'line darkness',round(float(P[np.arange(N),path].mean())),'paper',round(float(np.median(P))))
    q.update(m=m,X=X,Y=Y,R=R,g=g)
pickle.dump(o,open('masks.pkl','wb'))
