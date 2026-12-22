from npcdraw import *
import sys
T=[0,.07,.16,.26,.36,.46,.56,.66,.76,.86,1.0,1.2,1.5]; N=['back','front','side','drop','sit']; W,Hh=152,150; V2=[(90,6),(35,12)]
Q=[dict(fall=n,t=t) for n in N for t in T]; R,d=frames(Q,'f'); o=Image.new('RGB',((W+2)*len(T),(Hh+2)*len(N)*2),(16,16,20))
for j,n in enumerate(N):
    for i,t in enumerate(T):
        r=R[j*len(T)+i]
        for v,(az,el) in enumerate(V2): im=shot2(r,az,el,W=W,Hh=Hh,dist=13,fov=36,look=(0,1.9,.3)); ImageDraw.Draw(im).text((3,2),('%s '%n if i==0 else '')+'%.2f'%t if v==0 else '',fill=(255,220,80),font=V.font(12)); o.paste(im,(i*(W+2),(j*2+v)*(Hh+2)))
o.save('falls.png'); print(o.size)
for j,n in enumerate(N): # how it lies at the end, nothing under the ground
    r=R[j*len(T)+len(T)-1]; low=min((r[a]@np.c_[box(s),np.ones(len(box(s)))].T)[1].min() for a,s in (('torso',(2,2,1)),('ra',(1,2,1)),('la',(1,2,1)),('rl',(1,2,1)),('ll',(1,2,1)),('head',(1.1,1.1,1.1)))); print(n,'length',d['falls'][n],'lowest point %.2f, chest %.2f high'%(low,r['torso'][1,3]),'face up' if (r['torso']@np.array([0,0,-1,0]))[1]>.7 else 'face down' if (r['torso']@np.array([0,0,-1,0]))[1]<-.7 else 'on his side')
