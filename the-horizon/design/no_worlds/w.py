import json,math,numpy as np,os
from PIL import Image,ImageDraw
from scipy import ndimage as nd
S='/tmp/claude-0/s/616169558719/scratchpad/globe/'
def land(W=7200,H=3600):
    f=S+'land50.npy'
    if os.path.exists(f):return np.load(f)
    t=json.load(open(S+'dl/package/land-50m.json'));sx,sy=t['transform']['scale'];tx,ty=t['transform']['translate'];A=[]
    for a in t['arcs']:
        x=y=0;o=[]
        for dx,dy in a:x+=dx;y+=dy;o.append((x*sx+tx,y*sy+ty))
        A.append(o)
    im=Image.new('L',(W,H));d=ImageDraw.Draw(im)
    for g in t['objects']['land']['geometries']:
        for poly in (g['arcs'] if g['type']=='MultiPolygon' else [g['arcs']]):
            for n,ring in enumerate(poly):
                o=[]
                for i in ring:
                    p=A[i] if i>=0 else A[~i][::-1];o+=p if not o else p[1:]
                d.polygon([((x+180)/360*W,(90-y)/180*H) for x,y in o],fill=0 if n else 255)
    m=(np.asarray(im)>127).astype(np.float32);np.save(f,m);return m
M=land();H,W=M.shape
def sphere(lon,lat,roll,N,R):
    c=(N-1)/2;y,x=np.mgrid[0:N,0:N].astype(np.float32);x=(x-c)/R;y=(c-y)/R;r=np.hypot(x,y);k=np.minimum(1,.9995/np.maximum(r,1e-6));X,Y=x*k,y*k;Z=np.sqrt(np.maximum(0,1-X*X-Y*Y))
    a=math.radians(roll);U,V=X*math.cos(a)-Y*math.sin(a),X*math.sin(a)+Y*math.cos(a);p=math.radians(lat)
    la=np.arcsin(np.clip(Z*math.sin(p)+V*math.cos(p),-1,1));lo=np.arctan2(U,Z*math.cos(p)-V*math.sin(p))+math.radians(lon);return X,Y,Z,r,np.degrees(la),(np.degrees(lo)+180)%360-180
def cont(la,lo,N,soft=.0032,small=.00025,r=None):
    m=nd.map_coordinates(M,[(90-la)/180*H-.5,(lo+180)/360*W-.5],order=1,mode='nearest')*(la>-60);g=nd.gaussian_filter(m,soft*N)
    L,n=nd.label(g>.5);s=np.bincount(L.ravel());bad=s<small*N*N
    if r is not None:q=np.bincount(L.ravel(),weights=(np.minimum(r,1)).ravel())/np.maximum(s,1);bad|=(q>.86)&(s<.006*N*N)
    bad[0]=False;g=np.where(nd.binary_dilation(bad[L],iterations=3),0,g)
    L,n=nd.label(g<=.5);s=np.bincount(L.ravel());bad=s<small*N*N*.8;bad[0]=False;g=np.where(nd.binary_dilation(bad[L],iterations=3),1,g)
    gy,gx=np.gradient(g);return np.clip((g-.5)/np.maximum(np.hypot(gx,gy),2e-3)+.5,0,1)
aa=lambda v:np.clip(v+.5,0,1)
def make(style,v,N=1536):
    m=.0365*N
    if style=='solid':
        w=.030*N;R=N/2-m-w/2;Ri=R-w*1.75;X,Y,Z,r,la,lo=sphere(*v,N,Ri);d=r*Ri;c=cont(la,lo,N,r=r);return np.maximum(c*aa(Ri-d),aa(w/2-np.abs(d-R)))
    if style=='shade':
        R=N/2-m;X,Y,Z,r,la,lo=sphere(*v,N,R);d=r*R;c=cont(la,lo,N,r=r);l=np.clip(X*-.50+Y*.52+Z*.69,0,1);s=np.clip((X*-.50+Y*.52+Z*.69+.22)/1.05,0,1)**1.15
        return (c*(.16+.84*s)+(1-c)*(.05+.20*s+.16*(1-Z)**2.2*s))*aa(R-d)
    if style=='grid':
        w=.026*N;R=N/2-m-w/2;X,Y,Z,r,la,lo=sphere(*v,N,R);d=r*R;c=cont(la,lo,N,r=r);t=.0052*N/R
        gl=lambda q,st,cs:np.abs((q+st/2)%st-st/2)*math.pi/180*cs
        cz=np.maximum(Z,.12);dla=gl(la,30,1);dlo=gl(lo,30,np.cos(np.radians(la)))
        g=0*Z
        for D in(dla,dlo):
            gy,gx=np.gradient(D);g=np.maximum(g,aa(.0045*N-D/np.maximum(np.hypot(gx,gy),1e-6)))
        g=g*(np.abs(la)<76);return np.maximum(np.maximum(c,.38*g*(1-c))*aa(R-d),aa(w/2-np.abs(d-R)))
def img(a,n):return Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8)).resize((n,n),Image.LANCZOS)
