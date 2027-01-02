"""npcdraw.py: pictures of the soldier from the real Luau module. frames(list of questions) -> list of rigs, strip(...) draws them"""
import json,subprocess,os,sys,numpy as np
from npcview import *
KG=.82; MAGI=5 # index of the magazine in the AK parts
def frames(Q,tag='q'):
    json.dump(Q,open('/tmp/claude-0/s/616169558719/scratchpad/npc/pose/%s.json'%tag,'w')); r=subprocess.run(['../../lune/lune','run','npcsim.luau',tag+'.json',tag+'_out.json'],capture_output=True,text=True,cwd=H); 
    if r.returncode: raise SystemExit(r.stdout[-600:]+r.stderr[-1500:])
    d=json.load(open(H+'/'+tag+'_out.json')); o=[]
    for f in d['frames']: o.append({k:(CF(*v) if isinstance(v,list) else v) for k,v in f.items()})
    return o,d
MC=np.array(B['parts'][5][:3])*KG
def tris2(r,gunat=None):
    o=[]
    def add(M,t,c): o.append((t@M[:3,:3].T+M[:3,3],np.array(c,float)))
    add(r['torso'],box((2.04,2,1.04)),SHIRT); add(r['torso'],box((.5,.62,.06),(0,.72,-.50)),WHITE); add(r['torso'],box((2.06,.22,1.08),(0,-.98,0)),(96,62,30))
    for a in('ra','la'): add(r[a],box((1.0,1.0,1.0),(0,-.5,0)),SKIN); add(r[a],box((1.10,1.12,1.10),(0,.46,0)),SHIRT)
    for a in('rl','ll'): add(r[a],box((1.0,1.45,1.0),(0,.27,0)),JEAN); add(r[a],box((1.06,.56,1.08),(0,-.73,0)),BOOT)
    add(r['head'],box((1.1,1.2,1.1)),SKIN); add(r['head'],box((1.24,.52,1.26),(0,.52,.03)),HAIR); add(r['head'],box((1.24,.7,.5),(0,.12,.42)),HAIR); add(r['head'],box((.14,.10,.04),(-.22,.08,-.56)),(20,20,20)); add(r['head'],box((.14,.10,.04),(.22,.08,-.56)),(20,20,20)); add(r['head'],box((.40,.05,.04),(0,-.28,-.56)),(80,40,30))
    if 'gun' in r:
        for i,(t,c) in enumerate(gun(KG)):
            if i==MAGI:
                if 'oldMag' in r: add(r['oldMag'],t-MC,c); continue
                if r.get('noMag'): continue
            add(r['gun'],t,c)
        if 'newMag' in r: t,c=gun(KG)[MAGI]; add(r['newMag'],t-MC,(74,60,44))
    return o
import npcview as NV
def shot2(r,az,el=8,**k):
    old=NV.tris; NV.tris=tris2
    try: return shot(r,az,el,**k)
    finally: NV.tris=old
def strip2(names,R,out,views=((0,8),(38,8),(-90,8)),W=230,Hh=250,dist=11,fov=34,look=(0,2.7,0)):
    o=Image.new('RGB',((W+2)*len(R),(Hh+2)*len(views)),(16,16,20))
    for i,(n,r) in enumerate(zip(names,R)):
        for j,(az,el) in enumerate(views): im=shot2(r,az,el,W=W,Hh=Hh,dist=dist,fov=fov,look=look); ImageDraw.Draw(im).text((4,3),n if j==0 else '',fill=(255,220,80),font=V.font(14)); o.paste(im,(i*(W+2),j*(Hh+2)))
    o.save(out); print(o.size)
