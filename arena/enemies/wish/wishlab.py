"""wishlab.py : the whole wish list together: new brain, new client script, new guns, new blood (scratchpad/next + ai), real server and client scripts in one world"""
import os,worldlab as W,sys
N=os.path.abspath('../next'); S=os.path.abspath(os.environ.get('MOTION','stub'))
MODS={**{x:N+'/%s.lua'%x for x in('GunConfig','GunFx','GunHit','Steps')},'SoldierLife':S+'/SoldierLife.lua','SoldierFall':S+'/SoldierFall.lua'}
if os.path.exists(S+'/SoldierMoves.lua'): MODS['SoldierMoves']=S+'/SoldierMoves.lua'
import suite
GUNS={k:v['script'] for k,v in suite.GUNS.items()}
def run(tag,ev,dur,spawns,probe,gun='AKM',boxes=(),fps=60,seed=1,ai='../ai/SoldierAI.server.lua',extra=None,before=()):
    import json
    g=W.G; base=W.run
    # worldlab builds the module table itself: patch it through extra
    m={x:g+'/%s.lua'%x for x in('GunMotion','R870_AnimData','GunSounds')}; m['SoldierMoves']=W.A+'/enemies/SoldierMoves.lua'; m.update(MODS)
    w='runs/wl_%s.world.luau'%tag
    sc=[os.path.abspath(w),N+'/GunServer.server.lua',W.A+'/player/PlayerServer.server.lua',os.path.abspath(ai)]+[os.path.abspath(x) for x in before]+[W.A+'/player/PlayerController.client.lua',W.A+'/player/AKM_Fists.client.lua',N+'/HurtFlash.client.lua',N+'/RbxCharacterSounds.client.lua',N+'/'+GUNS[gun],N+'/SoldierAnim.client.lua']
    return base(tag,ev,dur,spawns,probe,guns=(),gun=gun,fps=fps,boxes=boxes,seed=seed,ai=ai,extra={**(extra or {}),'modules':m,'scripts':sc})
SO=lambda x,z,lx,lz,**k:[x,z,lx,lz,{'Enemy':'Soldier',**k}]
