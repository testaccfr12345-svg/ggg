import numpy as np,pickle,collections,time
from PIL import Image
g=open('smooth.bin','rb').read();N=32768;t0=time.time()
def i32(b,k):v=(b[k]<<24)|(b[k+3]<<16)|(b[k+6]<<8)|b[k+9];return v-(1<<32) if v>>31 else v
p=2;pos=[0,0,0];ch={}
while p<len(g):
    h=g[p:p+12];pos=[a+i32(h,k) for k,a in enumerate(pos)];p+=12;s=p;w=0;m=np.zeros(N,np.uint8);o=np.zeros(N,np.uint8);l=np.zeros(N,np.uint8)
    while w<N:
        b=g[p];p+=1;mt=b&63;a=255 if mt else 0;c=1;q=0
        if b&64:a=g[p];p+=1
        if b&128:
            c=g[p]+1;p+=1
            if c==1:q=g[p];p+=1
        m[w:w+c]=mt;o[w:w+c]=a;l[w:w+c]=q;w+=c
    assert w==N,(w,pos,p)
    ch[tuple(pos)]=(m,o,l,g[s:p])
K=np.array(list(ch));print('ok',len(ch),'chunks',round(time.time()-t0,1),'s; studs',(K.min(0)*128).tolist(),((K.max(0)+1)*128).tolist())
C=collections.Counter()
for m,o,l,_ in ch.values():
    for a,b in zip(*np.unique(m,return_counts=True)):C[int(a)]+=int(b)
print(dict(C));pickle.dump(ch,open('chunks.pkl','wb'))
mn=K.min(0);mx=K.max(0)+1;D=((mx-mn)*32);M=np.zeros(D,np.uint8);O=np.zeros(D,np.uint8);L=np.zeros(D,np.uint8)
# find axis order: test which reshape gives horizontal water
for k,(m,o,l,_) in ch.items():
    a=(np.array(k)-mn)*32
    r=lambda v:v.reshape(32,32,32).transpose(2,0,1)
    M[a[0]:a[0]+32,a[1]:a[1]+32,a[2]:a[2]+32]=r(m);O[a[0]:a[0]+32,a[1]:a[1]+32,a[2]:a[2]+32]=r(o);L[a[0]:a[0]+32,a[1]:a[1]+32,a[2]:a[2]+32]=r(l)
for ax in range(3):
    s=((M==1).sum(tuple(i for i in range(3) if i!=ax)));print('water spread axis',ax,'top',np.nonzero(s)[0][[0,-1]] if s.any() else None,len(np.nonzero(s)[0]))
np.savez_compressed('map.npz',M=M,O=O,L=L,mn=mn)
