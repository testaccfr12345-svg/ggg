import sys,json,math,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/globe/'
def rings():
    t=json.load(open(S+'dl/package/land-110m.json'));sx,sy=t['transform']['scale'];tx,ty=t['transform']['translate'];A=[]
    for a in t['arcs']:
        x=y=0;o=[]
        for dx,dy in a:x+=dx;y+=dy;o.append((x*sx+tx,y*sy+ty))
        A.append(o)
    R=[]
    for g in t['objects']['land']['geometries']:
        for poly in (g['arcs'] if g['type']=='MultiPolygon' else [g['arcs']]):
            for ring in poly[:1]:
                o=[]
                for i in ring:
                    p=A[i] if i>=0 else A[~i][::-1];o+=p if not o else p[1:]
                R.append(o)
    return R
W,H=3600,1800
im=Image.new('L',(W,H));d=ImageDraw.Draw(im)
for r in [r for r in rings() if min(y for x,y in r)>-60 and not (max(y for x,y in r)>80)]:d.polygon([((x+180)/360*W,(90-y)/180*H) for x,y in r],fill=255)
M=(np.asarray(im)>127).astype(np.float32);M[:int((90-71)/180*H)]=0
def globe(lon,lat,roll,N=2048,stroke=1.75/64,soft=.020,small=.0035,rim=26/64,q=.89):
    c=(N-1)/2;R=rim*N;y,x=np.mgrid[0:N,0:N].astype(np.float32);x=(x-c)/R;y=(c-y)/R;r=np.hypot(x,y);k=np.where(r>q,q/np.maximum(r,1e-6),1);X,Y=x*k,y*k
    a=math.radians(roll);X,Y=X*math.cos(a)-Y*math.sin(a),X*math.sin(a)+Y*math.cos(a);Z=np.sqrt(np.maximum(0,1-X*X-Y*Y));p=math.radians(lat)
    la=np.arcsin(np.clip(Z*math.sin(p)+Y*math.cos(p),-1,1));lo=np.arctan2(X,Z*math.cos(p)-Y*math.sin(p))+math.radians(lon)
    m=nd.map_coordinates(M,[(90-np.degrees(la))/180*H,((np.degrees(lo)+180)%360)/360*W],order=1,mode='nearest')
    s=soft*N;f=nd.gaussian_filter(m,s)>.5
    w=stroke*N
    disk=lambda A,q:nd.distance_transform_edt(A)>q
    f=~disk(~disk(f,w*.95),0) if 0 else f
    er=nd.distance_transform_edt(f)>w*.75;f=nd.distance_transform_edt(~er)<w*.75        # no thin land
    di=nd.distance_transform_edt(~f)<w*1.0;f=nd.distance_transform_edt(di)>w*1.0          # no thin water
    f=nd.gaussian_filter(f.astype(np.float32),s*.7)>.5
    inside=r<1;L,n=nd.label(f)
    for i in range(1,n+1):
        q=(L==i)&inside
        if q.sum()<small*N*N:f[L==i]=False
    L,n=nd.label(~f)
    for i in range(1,n+1):
        q=(L==i)&inside
        if q.sum()<small*N*N:f[L==i]=True
    sd=np.where(f,nd.distance_transform_edt(f)-.5,-(nd.distance_transform_edt(~f)-.5));sd=nd.gaussian_filter(sd,N*.009)
    rr=r*R;aa=lambda v:np.clip(v+.5,0,1)
    coast=aa(w/2-np.abs(sd))*aa(R-rr);ring=aa(w/2-np.abs(rr-R));return np.maximum(coast,ring)
def save(a,p,N=512):
    g=Image.fromarray((a*255).astype(np.uint8)).resize((N,N),Image.LANCZOS);o=Image.new('RGBA',(N,N),(255,255,255,0));o.putalpha(g);o.save(p)
if __name__=='__main__':
    V=[(-80,8,0),(-70,10,-14),(-62,5,-20),(-88,16,-10),(-72,14,0),(15,8,0),(22,6,-10),(8,12,-14),(30,10,0),(-45,10,-10),(60,10,-10),(118,2,0)]
    sh=Image.new('RGB',(1600,1260),(24,30,27));dr=ImageDraw.Draw(sh)
    for i,(a,b,c) in enumerate(V):
        g=Image.fromarray((globe(a,b,c,1024)*255).astype(np.uint8)).resize((380,380),Image.LANCZOS);sh.paste((237,232,220),(10+(i%4)*400,30+(i//4)*420),g);dr.text((14+(i%4)*400,8+(i//4)*420),str((i+1,a,b,c)),fill=(233,185,73))
    sh.save(S+'views.png')
