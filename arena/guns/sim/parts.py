"""parts.py out.png RIG gunpart [dx dy dz yaw pitch] : every part of a rig highlighted in red on the grey gun, seen from the right side and from above"""
import json,sys,numpy as np
from PIL import Image,ImageDraw
import view as V
def rig(root):
    rows=json.load(open('rigs/rigs.json'))[root]; P=[]
    for i,e in enumerate(rows,1):
        if 's' in e and e['t']<0.98:
            st=dict(name=e['n'],size=e['s'],col=e['col'])
            for c in rows:
                if c['c']=='SpecialMesh' and c['p']==i: st.update(mesh=c['mid'],scale=c['sc'],off=c['off'])
            if e['c']=='MeshPart': st.update(mesh=e['mid'],msize=e['ms'])
            P.append((st,e['cf'],i,e['p']))
    return rows,P
def inv(R,p): return R.T,-R.T@p
def draw(P,base,view,hi,W=420,H=200):
    Rb,pb=V.cf(base); Ri,pi=inv(Rb,pb); Rv,pv=view
    st=[];fr={'cam':[0,1.5,0,1,0,0,0,1,0,0,0,1],'parts':[]}
    for k,(s,c,i,par) in enumerate(P):
        R,p=V.cf(c); R2=Ri@R; p2=Ri@p+pi; R3=Rv@R2; p3=Rv@p2+pv
        s2=dict(s); s2['col']=(0.9,0.15,0.1) if k==hi else ((0.45,0.46,0.48) if hi is not None else s['col'])
        st.append(s2); fr['parts'].append([k+1,list(p3)+list(R3.reshape(-1))])
    return V.render({'statics':st},fr,W,H,bg=False)
if __name__=='__main__':
    out,root,gun=sys.argv[1:4]; model=sys.argv[4] if len(sys.argv)>4 else None
    rows,P=rig(root)
    if model:
        mi=[i for i,e in enumerate(rows,1) if e['c']=='Model' and e['n']==model][0]; P=[q for q in P if q[3]==mi]; base=rows[mi-1]['piv']
    else: base=[e for e in rows if e['n']==gun and 's' in e][0]['cf']; P=[q for q in P if 'Arm' not in q[0]['name']]
    dist=float(sys.argv[5]) if len(sys.argv)>5 else 1.7; cz=float(sys.argv[6]) if len(sys.argv)>6 else -0.5
    # right side view: camera on +X looking to -X ; gun -Z (muzzle) to the right... 
    side=(np.array([[0,0,-1],[0,1,0],[1,0,0]],np.float32),np.array([cz*1.0,-0.1,-dist],np.float32)); top=(np.array([[0,0,-1],[-1,0,0],[0,1,0]],np.float32),np.array([cz,0,-dist],np.float32))
    ims=[('ALL',None)]+[(q[0]['name'],k) for k,q in enumerate(P)]
    W,H=420,200; cols=4; rowsn=-(-len(ims)//cols); S=Image.new('RGB',(cols*W,rowsn*H)); d=ImageDraw.Draw(S)
    for n,(nm,k) in enumerate(ims):
        im=draw(P,base,side,k,W,H); S.paste(im,((n%cols)*W,(n//cols)*H)); d.text(((n%cols)*W+6,(n//cols)*H+4),nm+' size '+(','.join('%.2f'%x for x in P[k][0]['size']) if k is not None else ''),font=V.font(13),fill=(255,255,0))
    S.save(out)
