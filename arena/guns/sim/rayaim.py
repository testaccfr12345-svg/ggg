"""rayaim.py : does a bullet fired right after a reload go exactly where the player looks? (spread switched off for the test)"""
import json,os,re,numpy as np, suite, subprocess
os.makedirs('runs/ra',exist_ok=True)
for k,rt in (('USP',1.22),('DEAGLE',1.22)):
    g=suite.GUNS[k]; d='runs/ra/%s'%k; os.makedirs(d,exist_ok=True)
    src=open(suite.REPO+'/guns/'+g['script']).read(); src=src.replace("	local r = math.rad(spread) * math.sqrt(math.random())","	local r = 0\n	warn(string.format('AIM %.6f %.6f %.6f',cam.LookVector.X,cam.LookVector.Y,cam.LookVector.Z))"); open(d+'/'+g['script'],'w').write(src)
    ev=[[0.3,'equip',g['tool']],[1.3,'tap'],[2.0,'reload']]+[[2.0+rt+i*0.02,'tap'] for i in range(12)]
    s=dict(name='ra',gun=k,fps=60,dur=4.2,events=ev,scripts=[suite.REPO+'/player/PlayerController.client.lua',suite.REPO+'/player/AKM_Fists.client.lua',d+'/'+g['script']],modules={'GunConfig':suite.REPO+'/guns/GunConfig.lua','GunMotion':suite.REPO+'/guns/GunMotion.lua','GunFx':suite.REPO+'/guns/GunFx.lua','R870_AnimData':suite.REPO+'/guns/R870_AnimData.lua'}); json.dump(s,open(d+'/x.sc','w'))
    r=subprocess.run(['../lune/lune','run','sim.luau',d+'/x.sc',d+'/x.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd())); j=json.load(open(d+'/x.json'))
    L=[l for l in j['logs'] if 'AIM' in str(l)]; 
    for l in L:
        v=np.array([float(x) for x in re.findall(r'AIM ([-\d.]+) ([-\d.]+) ([-\d.]+)',str(l))[0]]) if re.findall(r'AIM ([-\d.]+) ([-\d.]+) ([-\d.]+)',str(l)) else None
        if v is not None: print(k,'shot at %.2f: bullet pitch %.4f yaw %.4f deg'%(l[0],np.degrees(np.arcsin(v[1])),np.degrees(np.arctan2(-v[0],-v[2]))))
    if not L: print(k,'no log',[l for l in j['logs'] if l[1] in('warn','print','error')][:3],r.stdout[-200:],r.stderr[-200:])
