"""simdraw.py : draws what the real SoldierAnim shows (frames of soldiersim.py)"""
import sys; sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/gunsim'); import os
from npcdraw import *
import npcview as NV
BASE=np.linalg.inv(CF(0,-3,-12)@ang(0,180,0))
def rigof(f):
    p=f['probe']; r={k:BASE@CF(*p[k]) for k in('torso','head','ra','la','rl','ll')}
    if p.get('gunHid',0)<.5: r['gun']=BASE@CF(*p['gun']); r['noMag']=p.get('magHid',0)>.5
    r['_mags']=[BASE@CF(*m) for m in (p.get('mags') or [])]; r['_new']=BASE@CF(*p['newMag']) if p.get('newMag') else None; r['_drop']=BASE@CF(*p['drop']) if p.get('drop') else None; r['_red']=[((BASE@np.array([*x[:3],1]))[:3],x[3:]) for x in (p.get('red') or [])]; r['K']=KG; return r
def tris3(r):
    o=tris2({k:v for k,v in r.items() if k!='gun' or v is not None}); add=lambda M,t,c:o.append((t@M[:3,:3].T+M[:3,3],np.array(c,float)))
    G=gun(KG)
    for m in r['_mags']: add(m,G[MAGI][0]-MC,G[MAGI][1])
    if r['_new'] is not None: add(r['_new'],G[MAGI][0]-MC,(74,60,44))
    if r['_drop'] is not None: [add(r['_drop'],t,c) for t,c in G]
    for p,s in r['_red']: b=box([max(x,.03) for x in s]); o.append((b+p,np.array((150,18,14.))))
    return o
def shot3(r,az,el=8,**k):
    old=NV.tris; NV.tris=tris3
    try: return shot(r,az,el,**k)
    finally: NV.tris=old
def strip3(items,out,W=300,Hh=230,cols=6,az=40,el=12,dist=12,fov=36,look=(0,2.0,0)):
    o=Image.new('RGB',((W+2)*cols,(Hh+2)*((len(items)+cols-1)//cols)),(16,16,20))
    for i,(n,r) in enumerate(items): im=shot3(r,az,el,W=W,Hh=Hh,dist=dist,fov=fov,look=look); ImageDraw.Draw(im).text((4,3),n,fill=(255,220,80),font=V.font(14)); o.paste(im,((i%cols)*(W+2),(i//cols)*(Hh+2)))
    o.save(out); print(o.size)
if __name__=='__main__':
    d=json.load(open('/tmp/claude-0/s/616169558719/scratchpad/gunsim/runs/so_s.json')); at=lambda t:rigof(min(d['frames'],key=lambda f:abs(f['t']-t)))
    T=[.9,1.6,2.5,2.95,3.25,3.42,3.5,3.6,3.8,3.95,4.45,5.3,5.62,5.7,5.8,5.95,6.1,6.3,6.5,6.8,7.2,7.6,8.0,8.45]
    strip3([('%.2f'%t,at(t)) for t in T],'simdraw.png'); print([ (round(l[0],2),l[1],str(l[2])[-18:]) for l in d['logs'] if 1.9<l[0]<2.2][:10])
