import random,math
random.seed(12);r=random.uniform
rocks=[]
def rock(ang,rad,z,s,tilt,n=12):
    pl=[]
    for _ in range(n):
        u=r(-1,1);t=r(0,6.283);q=math.sqrt(1-u*u);pl.append((q*math.cos(t),q*math.sin(t),u,r(.46,.74)))
    pl.append((r(-.2,.2),r(-.2,.2),1,r(.55,.8)))
    rocks.append(dict(p=(rad*math.cos(math.radians(ang)),rad*math.sin(math.radians(ang)),z),s=s,yaw=ang+90+r(-14,14),pitch=r(-tilt,tilt),roll=r(-tilt,tilt),pl=pl))
for i in range(12): rock(i*30+r(-5,5),.86+r(-.03,.03),.12,(r(.28,.35),r(.2,.25),r(.15,.19)),9)
for i in range(11):
    a=i*32.7+14+r(-5,5);big=1.35 if 20<a<70 else 1.2 if 205<a<260 else 1
    rock(a,.72+r(-.03,.03),.31+(big-1)*.12,(r(.22,.29),r(.19,.23),r(.15,.2)*big),18)
S=[((-.42,-.12,.14),(-.05,.05,.98),.11),((-.36,.0,.12),(.0,.1,1.08),.1),((.13,-.36,.1),(-.12,0,.88),.13),((.36,-.3,.1),(.1,.05,1.02),.12),((.5,.0,.12),(.12,.1,1.06),.11),((-.24,-.16,.42),(.3,-.2,.82),.07),((-.26,-.26,.1),(.06,.04,.56),.1),((-.04,-.22,.1),(.12,.12,.5),.08),((.42,-.24,.33),(.93,-.16,.57),.11),((-.38,-.5,.42),(.55,-.56,.36),.08),((-.1,.42,.1),(.02,-.02,1.1),.1),((-.42,.24,.1),(.02,.03,.96),.1),((.26,.36,.1),(-.04,0,1.0),.1),((.24,-.3,.08),(.3,-.05,.45),.09)]
sticks=[]
for a,b,w in S:
    d=[q-p for p,q in zip(a,b)];L=math.sqrt(sum(v*v for v in d));az=math.degrees(math.atan2(d[1],d[0]));ti=math.degrees(math.acos(d[2]/L))
    n=5;top=[]
    for k in range(n):
        x=w/2-w*k/(n-1)*1.0;top+=[(x*.86,L*(1-r(.0,.09)-(.1 if k in(0,4) else 0))),((x-w/(n-1)/2)*.86,L*(1-r(.12,.24)))]
    top=top[:-1];bot=[(-w/2,r(.0,.04)),(-w/5,r(-.05,.0)),(w/8,r(.02,.06)),(w/2,r(-.03,.02))]
    sticks.append(dict(a=a,L=L,w=w,t=r(.032,.045),az=az,ti=ti,roll=90+r(-22,22),poly=bot+top))
