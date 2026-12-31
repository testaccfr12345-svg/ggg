import numpy as np
from PIL import Image,ImageDraw
from scipy.interpolate import splprep,splev
from scipy.optimize import minimize
S='/tmp/claude-0/s/349205597810/scratchpad/fin/';Q=8
def sp(p,n=120):
    p=np.array(p,float)
    if len(p)==2:return p
    t,_=splprep(p.T,s=0,k=min(3,len(p)-1));return np.array(splev(np.linspace(0,1,n),t)).T
J=lambda *a:np.concatenate(a)
brow=J(sp([(4,34),(60,57),(140,93),(235,134),(300,164),(345,188)]),sp([(345,188),(368,200),(392,200),(412,188),(424,171)]),sp([(424,171),(434,164),(447,168),(453,184),(451,206),(440,226),(416,242),(385,255)]),sp([(385,255),(380,285),(366,315),(344,336),(318,341),(291,331),(268,305),(252,268),(241,220),(235,166)]),sp([(235,166),(180,140),(110,102),(50,64),(4,34)]))
def stroke(p,w):
    c=sp(p,160);d=np.gradient(c,axis=0);n=np.stack([-d[:,1],d[:,0]],1);n/=np.linalg.norm(n,axis=1)[:,None];s=np.linspace(0,1,160);r=np.interp(s,*zip(*w))[:,None]/2;return J(c+n*r,(c-n*r)[::-1])
lash=stroke([(362,322),(335,362),(290,402),(230,440),(150,474),(38,498)],[(0,20),(.12,25),(.45,24),(.7,18),(.88,11),(1,1)])
mir=lambda p:np.stack([1004-p[:,0],p[:,1]],1)
mouth=J(sp([(232,803),(360,794),(510,786),(660,794),(790,802)]),sp([(790,802),(812,810),(823,832)],30),sp([(823,832),(860,1010),(895,1188)]),sp([(895,1188),(894,1220),(876,1240),(848,1242)],30),sp([(848,1242),(780,1222),(650,1199),(510,1190),(370,1198),(240,1222),(176,1241)]),sp([(176,1241),(148,1240),(129,1222),(125,1190)],30),sp([(125,1190),(162,1010),(199,832)]),sp([(199,832),(209,812),(232,803)],30))
t1=J(sp([(258,821),(380,818),(520,817),(660,819),(776,822)]),sp([(776,822),(793,827),(795,843),(780,857)],30),sp([(780,857),(700,875),(600,887),(510,889),(420,887),(330,875),(256,853)]),sp([(256,853),(240,842),(243,826),(258,821)],30))
t2=J(sp([(244,1185),(290,1125),(350,1078),(430,1047),(510,1039),(592,1047),(670,1078),(730,1128),(774,1188)]),sp([(774,1188),(650,1168),(510,1160),(370,1167),(244,1185)]))
def ras(ps,n,box=None):
    m=Image.new('L',(n*2,n*2),0);d=ImageDraw.Draw(m)
    for p in ps:q=np.stack([190+p[:,0]/3,150+p[:,1]/3],1)*(2*n/720);d.polygon([tuple(x) for x in q],fill=255)
    return np.asarray(m.resize((n,n),Image.BOX)).astype('f4')/255
ink=[brow,mir(brow),lash,mir(lash),mouth];wh=[t1,t2];N=2880
A=ras(ink,N);W=ras(wh,N);o=np.zeros((N,N,4),'f4');o[...,:3]=W[...,None];o[...,3]=np.maximum(A,W);Image.fromarray((o*255+.5).astype('u1'),'RGBA').save(S+'face_clean.png')
f=open(S+'facepath').read().strip();a=np.asarray(Image.open(S+'../tn/'+f).convert('RGBA')).astype('f4')/255;l=np.asarray(Image.fromarray((o*255+.5).astype('u1'),'RGBA').resize((720,720),Image.BOX)).astype('f4')/255
for n,x,y in(('ink',a[...,3]>.5,l[...,3]>.5),('teeth',(a[...,3]>.5)&(a[...,0]>.5),(l[...,3]>.5)&(l[...,0]>.5))):print(n,'overlap with the original: %.1f%%'%(100*(x&y).sum()/(x|y).sum()))
g=np.array([.51,.67,.39],'f4');c=lambda q:q[...,:3]*q[...,3:]+g*(1-q[...,3:]);d=np.stack([a[...,3]*(1-a[...,0]),l[...,3]*(1-l[...,0]),l[...,3]*(1-l[...,0])],-1);k=(slice(150,580),slice(190,520))
im=[Image.fromarray((np.clip(q,0,1)*255).astype('u1')).resize((640,834),Image.LANCZOS) for q in(c(a)[k],c(o)[600:2320,760:2080],1-d[k])]
s=Image.new('RGB',(1940,834));[s.paste(x,(650*i,0)) for i,x in enumerate(im)];s.save(S+'trace.png')
