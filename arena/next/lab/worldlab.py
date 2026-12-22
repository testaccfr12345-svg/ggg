"""worldlab.py : the real SoldierAI and GunServer (server) together with the real SoldierAnim and gun scripts (client) in one fake world"""
import json,os,subprocess,suite
A=suite.REPO; G=A+'/guns'
def lua(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return repr(v)
    if isinstance(v,str): return json.dumps(v)
    if isinstance(v,dict): return '{ '+', '.join('[%s] = %s'%(json.dumps(k),lua(x)) for k,x in v.items())+' }'
    return '{ '+', '.join(lua(x) for x in v)+' }'
def run(tag,ev,dur,spawns,probe='return {}',guns=('AKClient.client.lua',),gun='AKM',fps=60,ai=None,anim=None,gunfx=None,server=None,moves=None,solid=True,seed=1,extra=None,wall=None,before=(),boxes=()):
    w='runs/wl_%s.world.luau'%tag; open(w,'w').write('local WORLD_BOXES = '+lua(list(boxes))+'\nlocal WORLD_SPAWNS = '+lua(spawns)+'\n'+open('world.luau').read())
    b='runs/wl_'+tag
    sc=dict(name=tag,gun=gun,solid=solid,fps=fps,dur=dur,ground=True,floorY=-3,probe=probe,events=ev,guns_fall=True,seed=seed,realweld=False,
        scripts=[os.path.abspath(w),server or G+'/GunServer.server.lua',A+'/player/PlayerServer.server.lua',ai or A+'/enemies/SoldierAI.server.lua']+[os.path.abspath(x) for x in before]+[A+'/player/PlayerController.client.lua',A+'/player/AKM_Fists.client.lua']+[G+'/'+g for g in guns]+[anim or A+'/enemies/SoldierAnim.client.lua'],
        modules={**{x:G+'/%s.lua'%x for x in('GunConfig','GunMotion','R870_AnimData','GunFx','GunSounds')},'SoldierMoves':moves or A+'/enemies/SoldierMoves.lua'})
    if gunfx: sc['modules']['GunFx']=gunfx
    if wall: sc['wall']=wall
    if extra: sc.update(extra)
    open(b+'.sc','w').write(json.dumps(sc))
    if os.path.exists(b+'.json'): os.remove(b+'.json')
    r=subprocess.run(['../lune/lune','run','sim_world.luau',b+'.sc',b+'.json'],capture_output=True,text=True,env=dict(os.environ,GUNSIM=os.getcwd()),timeout=58)
    if not os.path.exists(b+'.json'): raise SystemExit(r.stdout[-1500:]+r.stderr[-3000:])
    d=json.load(open(b+'.json')); d['out']=r.stdout[-400:]; d['err']=[l[2] for l in d['logs'] if l[1]=='error']; d['warn']=[l[2] for l in d['logs'] if l[1]=='warn']; return d
WHO='''local o = { s = {} } for _, m in workspace.Enemies:GetChildren() do local h = m:FindFirstChild("Head") local c = h and h:FindFirstChild("Callout") local r = m:FindFirstChild("HumanoidRootPart")
 table.insert(o.s, { id = m._id, state = m:GetAttribute("State"), aim = m:GetAttribute("Aim") == true, dead = m:GetAttribute("Dead") == true, hp = m.Humanoid.Health, say = c and c.TextLabel.Text or nil, x = r.Position.X, y = r.Position.Y, z = r.Position.Z, rl = m:GetAttribute("ReloadAt") }) end '''
def story(d,t0=0,t1=1e9):
    last={}
    for f in d['frames']:
        if not t0<=f['t']<=t1: continue
        q=f['probe']['s']
        for s in q if isinstance(q,list) else q.values():
            k=(s['state'],s['aim'],s['dead'],s.get('say'))
            if last.get(s['id'])!=k: last[s['id']]=k; print('%6.2f s soldier %d: state %s, aims %s, dead %s, hp %d, says %s, at (%.0f %.0f)'%(f['t'],s['id'],s['state'],s['aim'],s['dead'],s['hp'],s.get('say'),s['x'],s['z']))
