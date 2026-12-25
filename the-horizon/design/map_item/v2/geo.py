# shared sizes of the map (no bpy): used by the texture and the model
import math,random
MW,MH=1.73,1.926;BW,BH=.985,1.075;PIT=.288;Z0=.864;SX=1.105;GAP=SX-BW
R0=.130;TK=.079;KS=TK/6.28319;WID=2*BW
RC=.0112          # cord radius
HF=.010           # half thickness of the hide
HX=.905           # lacing holes, from the middle
PO=.0165          # paper above the middle of the hide
def bend(x,z):
    q=min(1.2,abs(x)/BW);t=z/BH;y=-.070*q**2.2+.006*math.sin(x*4.1+z*1.6+.6)+.005*math.cos(z*4.7+x*1.9)+.004*math.cos((z-Z0)/PIT*6.283)*q**4
    return y-.018*max(0,-t)**3*(1-q*q*.6)+.018*max(0,t)**4*(1-q*q*.5)
def lift_stick(D):
    k=max(0,min(1,(D-GAP)/.24));return .105*(1-k*k*(3-2*k))
LOWZ,TOPZ=-1.62,1.25
KNOTS={1:[(.034,.25,.26),(-1.02,2.6,.20),(.62,3.6,.16)],-1:[(.322,2.95,.26),(-1.00,.7,.2),(-.52,.4,.16)]}
def stitches():
    # cord stitches that hold the paper on the hide: (outer x,z , inner x,z)
    R=random.Random(4);L=[]
    for ax,n in((0,9),(1,12)):
        for sg in(-1,1):
            for k in range(n):
                t=(k+.5)/n*2-1+R.uniform(-.018,.018);j=.034*sg*(1 if ax==0 else -1)+R.uniform(-.007,.007);o,i=.034+R.uniform(-.004,.004),-.078+R.uniform(-.006,.006)
                if ax==0:c=t*.835;L.append((c-j/2,sg*(MH/2+o),c+j/2,sg*(MH/2+i)))
                else:c=Z0-PIT/4-PIT/2*k+R.uniform(-.006,.006);j*=.55;L.append((sg*(MW/2+o),c-j/2,sg*(MW/2+i),c+j/2))
    return L
