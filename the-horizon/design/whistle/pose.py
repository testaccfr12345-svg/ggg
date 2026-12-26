# the game's own torch hold (TorchHoldAnim1, first frame) in camera space: x right, y forward, z up
import numpy as np
def T(*p):m=np.eye(4);m[:3,3]=p;return m
def Q(v):
    x,y,z,w=np.array(v[3:])/np.linalg.norm(v[3:]);m=np.eye(4);m[:3,:3]=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]];m[:3,3]=v[:3];return m
def M(p,r):m=np.eye(4);m[:3,:3]=np.array(r).reshape(3,3);m[:3,3]=p;return m
X=[1,0,0,0,0,-1,0,1,0];hold=T(.05,-.01,.1)@T(-.3792,.2773,0)
RA=hold@M((1.505,-1.014,-2.405),X)@Q((.8375,-.2447,.4574,.4448,.231,.0206,.8651))@T(0,1.685,0)
LA=hold@M((-1.4951,-1.0144,-2.405),X)@Q((.8461,0,.3186,.3171,.1891,.2215,.9026))@T(0,1.685,0)
GR=RA@M((-1.2191,-2.8207,-.2728),[1,0,0,0,0,1,0,-1,0])@Q((.817,-.6849,1.1754,-.2743,.0766,-.0865,.9547))
K=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1.]])
ARM_R,ARM_L,GRIP=K@RA,K@LA,K@GR
if __name__=='__main__':
    np.set_printoptions(precision=3,suppress=True);print('arm R\n',ARM_R,'\narm L\n',ARM_L,'\ngrip\n',GRIP);print('hand end',(ARM_R@[0,-2.2,0,1])[:3],'shoulder',(ARM_R@[0,2.2,0,1])[:3],'left hand',(ARM_L@[0,-2.2,0,1])[:3],'grip in arm',(np.linalg.inv(ARM_R)@GRIP)[:3,3])
