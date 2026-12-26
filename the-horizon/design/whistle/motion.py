# the whistle animation, v2: the TIP of the mouthpiece leads and goes into the mouth, the hand follows.
# camera space (x right, y forward, z up). python motion.py = numbers only
import json,math,os,numpy as np
H=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/hold.json'))[0]
V=dict(mouth=(.02,.50,-.47),out=(-.10,1,-.13),roll=5,ax=(-.72,.16,.67),grip=.16);V.update(json.loads(os.environ.get('V','{}')))
FPS=60;T_IN,T_BLOW,T_OUT,T_END=.06,1.05,4.35,4.75
IN,BACK=(0.,.74),(2.08,2.80);BLASTS=((.90,1.08,.7),(1.22,1.96,1.));TIP=np.array([-.655,0,.176])
U=lambda v:np.array(v,float)/np.linalg.norm(v)
sm=lambda x:(lambda x:x*x*x*(x*(x*6-15)+10))(min(1.,max(0.,x)))
X1=np.array([1.,0,0])
def rod(k,w):K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]);return np.eye(3)+math.sin(w)*K+(1-math.cos(w))*K@K
def ang(r):return math.acos(max(-1,min(1,(np.trace(r)-1)/2)))
def slerp(a,b,t):
    r=a.T@b;w=ang(r)
    if w<1e-6:return a
    return a@rod(np.array([r[2,1]-r[1,2],r[0,2]-r[2,0],r[1,0]-r[0,1]])/(2*math.sin(w)),w*t)
def armrot(ax,near):ax=U(ax);n=np.array(near,float);n=U(n-ax*n.dot(ax));return np.stack([np.cross(ax,n),-ax,-n],1)
def whirot(out,up):x=U(out);u=np.array(up,float);z=U(u-x*u.dot(x));return np.stack([x,np.cross(z,x),z],1)
RH=armrot(H['ax'],H['near']);WH=whirot(-np.array(H['mouth']),H['up'])
WB=whirot(V['out'],(math.sin(math.radians(V['roll'])),0,math.cos(math.radians(V['roll']))))
RB=min((armrot(V['ax'],rod(U(V['ax']),q/90*math.pi)@np.array([0,-1.,.2])) for q in range(180)),key=lambda R:ang((RH.T@WH).T@(R.T@WB)))
CH=np.array(H['he'],float)+U(H['ax'])*H['grip'];TH=CH+WH@TIP;TB=np.array(V['mouth'],float);AX=WB[:,0];LS=np.array([-.42,-.05,-.72])
def lift(r):k=1-sm(r);m=np.eye(4);m[:3,:3]=rod(X1,-.4*k);m[:3,3]=(0,-.4*k,-1.5*k);return m
GI,GO=[TH,TH+[-.02,-.50,.05],TB+AX*.62+[0,0,.05],TB],[TB,TB+AX*.60+[.02,0,-.02],TH+[.10,-.55,-.16],TH]
bez=lambda P,u:(1-u)**3*P[0]+3*u*(1-u)**2*P[1]+3*u*u*(1-u)*P[2]+u**3*P[3]
ease=lambda x,a:sm(min(1,max(0,x))**a)
def blast(c):return sum(g*sm((c-a)/.10)*(1-sm((c-b)/.16))*(1-.35*min(1,max(0,(c-a)/.8))) for a,b,g in BLASTS)
def at(t):
    m=lambda R,p:np.block([[R,np.array(p,float)[:,None]],[np.zeros((1,3)),np.ones((1,1))]])
    if t<0:C=TB-WB@TIP;return m(RB,C+RB[:,1]*V['grip']),m(WB,C),m(np.eye(3),LS)
    c=t-T_BLOW;x=(c-IN[0])/(IN[1]-IN[0]);y=(c-BACK[0])/(BACK[1]-BACK[0]);k=blast(c);br=math.sin(t*1.6)
    if y<=0:p=bez(GI,ease(x,.92));w=ease(x*1.14,.92);r=ease(x*1.06,.95);l=ease((x-.04)*1.05,1.)
    else:p=bez(GO,ease(y,.95));w=1-ease((y-.10)*1.14,1.);r=1-ease((y-.05)*1.08,1.);l=1-ease((y-.02)*.98,1.)
    out=1-l;s=c-BACK[1]+.06;st=.012*math.sin(s*9)*math.exp(-s*6)*sm(s/.16) if s>0 else 0.
    dip=sm(c/.14)*(1-sm((c-.10)/.22));inh=sm((c-IN[1]+.10)/.12)*(1-sm((c-BLASTS[0][0]+.02)/.10))
    W=slerp(WH,WB,w);R=slerp(RH,RB,r);W=rod(X1,.072*k-.030*inh+.02*dip)@W;R=rod(X1,.060*k-.024*inh)@R
    p=p+np.array([.010*math.sin(t*.9),0,.009*br])*out+np.array([.01,.02,-.03])*dip+np.array([0,-.018,.006])*k+np.array([.2,.5,-1.])*st+np.array([0,0,.008])*inh
    C=p-W@TIP;he=C+R[:,1]*(H['grip']+(V['grip']-H['grip'])*w);L=lift((t-T_IN)/.45) if t<T_OUT else lift(1-(t-T_OUT)/.30)
    return L@m(R,he),L@m(W,C),L@m(np.eye(3),LS*l+[0,0,.007*math.sin(t*1.6-.4)+.012*k])
if __name__=='__main__':
    print('turn in the hand',round(math.degrees(ang((RH.T@WH).T@(RB.T@WB)))),'deg | whistle turns',round(math.degrees(ang(WH.T@WB))),'| arm turns',round(math.degrees(ang(RH.T@RB))),'| tip',TH.round(2),'->',TB)
    n=int(T_END*FPS)+1;A=[at(i/FPS) for i in range(n)];P=np.array([[m[:3,3] for m in a]+[(a[1]@[*TIP,1])[:3]] for a in A]);lo,hi=int((T_BLOW-.05)*FPS),int((T_OUT-.05)*FPS);Q=P[lo:hi];v=np.linalg.norm(np.diff(Q,axis=0),axis=2)*FPS;j=np.linalg.norm(np.diff(Q,2,axis=0),axis=2)*FPS**2
    w=[math.degrees(ang(A[i][1][:3,:3].T@A[i+1][1][:3,:3]))*FPS for i in range(lo,hi)];h=[math.degrees(ang((A[i][0][:3,:3].T@A[i][1][:3,:3]).T@(A[i+1][0][:3,:3].T@A[i+1][1][:3,:3])))*FPS for i in range(lo,hi)]
    print('blow part: top speed hand, whistle, left, tip',v.max(0).round(1),'top jolt',j.max(0).round(0),'| turn speed',round(max(w)),'in hand',round(max(h)),'deg/s')
    q=P[int((T_BLOW+IN[1])*FPS):int((T_BLOW+BACK[0])*FPS),3];print('tip moves while blowing',(q.max(0)-q.min(0)).round(3))
