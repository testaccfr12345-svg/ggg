# the whistle animation: every pose by time, camera space (x right, y forward, z up). python motion.py = numbers only
import json,math,os,numpy as np
H,B=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/hold.json'))
FPS=60;T_IN,T_BLOW,T_OUT,T_END=.06,1.30,4.0,4.42
RAISE,BACK=(.08,.40),(1.52,2.00);BLASTS=((.46,.64,.8),(.76,1.36,1.))
U=lambda v:np.array(v,float)/np.linalg.norm(v)
sm=lambda x:(lambda x:x*x*x*(x*(x*6-15)+10))(min(1.,max(0.,x)))
def armrot(p):ax=U(p['ax']);n=np.array(p['near'],float);n=U(n-ax*n.dot(ax));return np.stack([np.cross(ax,n),-ax,-n],1)
def whirot(p):x=-U(p['mouth']);u=np.array(p['up'],float);z=U(u-x*u.dot(x));return np.stack([x,np.cross(z,x),z],1)
def slerp(a,b,t):
    r=a.T@b;w=math.acos(max(-1,min(1,(np.trace(r)-1)/2)))
    if w<1e-6:return a
    k=np.array([r[2,1]-r[1,2],r[0,2]-r[2,0],r[1,0]-r[0,1]])/(2*math.sin(w));return a@rod(k,w*t)
def rod(k,w):K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]);return np.eye(3)+math.sin(w)*K+(1-math.cos(w))*K@K
RH,RB=armrot(H),armrot(B);WH,WB=RH.T@whirot(H),RB.T@whirot(B);PH,PB=np.array(H['he'],float),np.array(B['he'],float);MID=(PH+PB)/2+[.10,-.10,.22];LS=np.array(B['lsh'],float)
def lift(r):k=1-sm(r);m=np.eye(4);m[:3,:3]=rod(np.array([1.,0,0]),-.4*k);m[:3,3]=(0,-.4*k,-1.5*k);return m
def go(t,lag=0.):
    a=sm((t-RAISE[0]-lag)/(RAISE[1]-RAISE[0]));q=t-BACK[0]-lag;d=BACK[1]-BACK[0];b=a*(1-sm(q/d));s=q-d*.86
    return b-(.028*math.sin(s*11)*math.exp(-s*8)*sm(s/.12) if s>0 else 0.)
def push(t):return sum(g*sm((t-a)/.07)*(1-sm((t-b)/.12)) for a,b,g in BLASTS)
def at(t):
    c=t-T_BLOW;p,r,w,l=go(c),go(c,-.012),go(c,.018),go(c,.035);an=sm(c/.09)*(1-sm((c-.07)/.16)) if c>0 else 0.;br=math.sin(t*1.6)
    he=PH*(1-p)**2+2*p*(1-p)*(2*MID-(PH+PB)/2)+PB*p*p+np.array([.03,.05,-.045])*an+np.array([.004*math.sin(t*.9),0,.009*br]);k=push(c) if c>0 else 0.
    R=slerp(RH,RB,r)@rod(np.array([1.,0,0]),.02*an);he=he+np.array([.015,-.075,.035])*k;W=R@slerp(WH,WB,w);W=rod(np.array([1.,0,0]),-.085*k)@W
    g=H['grip']+(B['grip']-H['grip'])*w;ws=he-R[:,1]*g;L=lift((t-T_IN)/.45) if t<T_OUT else lift(1-(t-T_OUT)/.30)
    m=lambda R,p:np.block([[R,np.array(p,float)[:,None]],[np.zeros((1,3)),np.ones((1,1))]])
    return L@m(R,he),L@m(W*H['sc'],ws),L@m(np.eye(3),LS*l+[0,0,.007*math.sin(t*1.6-.4)])
if __name__=='__main__':
    n=int(T_END*FPS)+1;P=np.array([[m[:3,3] for m in at(i/FPS)] for i in range(n)]);v=np.linalg.norm(np.diff(P,axis=0),axis=2)*FPS;a=np.linalg.norm(np.diff(P,2,axis=0),axis=2)*FPS*FPS
    print('frames',n,'top speed',v.max(0).round(1),'top jolt',a.max(0).round(0));r=np.arccos((np.trace(WH.T@WB)-1)/2);print('whistle turns in the hand',round(math.degrees(r)),'deg')
    for t in(0,.3,.6,1.3,1.4,1.5,1.6,1.7,1.8,2.2,2.75,3.0,3.2,3.35,3.6,4.1,4.3):print(t,at(t)[0][:3,3].round(2),at(t)[1][:3,3].round(2))
