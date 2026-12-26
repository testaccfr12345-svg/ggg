"""tunertest.py TAG : does the user's tuner still work? freeze at two moments (gun must be dead still), edit a value live, unfreeze, reload must finish"""
import json,os,sys,subprocess,numpy as np
import suite
from metrics import *
T={'AKM':('AKTune','T.hpos=Vector3.new(0.05,0,0)','T.trk.gun={{0.9,Vector3.new(0,0.1,0)}}'),'USP':('PistolTune','T.hpos=Vector3.new(0.05,0,0)','T.anims.ReloadTactical.gpos[6][2]+=Vector3.new(0,0.1,0) T.anims.ReloadEmpty.gpos[6][2]+=Vector3.new(0,0.1,0)'),'DEAGLE':('DeagleTune','T.hpos=Vector3.new(0.05,0,0)','T.anims.ReloadTactical.gpos[6][2]+=Vector3.new(0,0.1,0)'),'R870':('SGTune','T.hpos=Vector3.new(0.05,0,0)','T.move+=Vector3.new(0,0.1,0)'),'UZI':('UziTune','T.grip+=Vector3.new(0.05,0,0)','T.trk.gun={{0.9,Vector3.new(0,0.1,0)}}')}
for g,(name,hold,edit) in T.items():
    k=suite.GUNS[g]; L='local T=G.%s '%name; f1,f2=(0.45,0.9) if g not in('R870',) else (0.2,0.4)
    ev=[[0.3,'equip',k['tool']],[1.4,'lua',L+hold],[2.4,'lua',L+'T.freeze=%g T.start()'%f1],[4.4,'lua',L+edit+' T.freeze=%g T.start()'%f2],[6.4,'lua',L+'T.freeze=nil']]
    s=dict(name='tuner',gun=g,fps=60,dur=6.4+(8 if g=='R870' else 3.2),events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',suite.REPO+'/guns/'+k['script']],modules={'GunConfig':suite.REPO+'/guns/GunConfig.lua','GunMotion':suite.REPO+'/guns/GunMotion.lua','GunFx':suite.REPO+'/guns/GunFx.lua','R870_AnimData':suite.REPO+'/guns/R870_AnimData.lua'})
    b='runs/tuner_%s'%g; open(b+'.sc','w').write(json.dumps(s)); r=subprocess.run(['../lune/lune','run','sim.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=50); os.remove(b+'.sc')
    d=json.load(open(b+'.json')); t,P,R,_=series(d,FRAME[g]); q=lambda a,b:(t>a)&(t<b)
    hold_dx=(P[q(1.9,2.35)].mean(0)-P[q(1.1,1.38)].mean(0)); still1=np.ptp(P[q(3.9,4.35)],axis=0).max(); still2=np.ptp(P[q(5.9,6.35)],axis=0).max()
    end=[l for l in d['logs'] if l[1]=='attr' and l[2]=='Ammo']; e=P[-10:].mean(0)-P[q(1.9,2.35)].mean(0)
    print('%-7s hold moved x %.3f | frozen wobble %.5f / %.5f studs | after play: back at hold %.4f, ammo log %s | %s'%(g,hold_dx[0],still1,still2,np.linalg.norm(e),[x[3] for x in end][-3:],(r.stderr.strip().split('\n')[0] or 'no errors')[:120]))
