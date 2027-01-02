"""magfall.py [old|new] : does the thrown magazine really leave his gun, does the one in his hand leave him alone? (WeldConstraint copies stayed welded, 2026-12-22)"""
import sys,soldiersim as SS,numpy as np,suite,subprocess
def go(tag):
    ev=[[1.0,'lua',SS.S+'m:SetAttribute("AimAt", Vector3.new(0, 1.5, 0)) m:SetAttribute("Aim", true)'],[1.5,'lua',SS.S+'m:SetAttribute("ReloadLen", 2.6) m:SetAttribute("ReloadAt", workspace:GetServerTimeNow())']]
    d=SS.run(ev,4.4,'mf'); print(tag,'errors',d['err'][:1] or 0)
    for t in(2.3,2.45,2.6,2.8,3.0,3.4,4.3):
        f=min(d['frames'],key=lambda f:abs(f['t']-t))['probe']; g=np.array(f['gun'][:3]); m=f.get('mags') or []; print('  %.2f s'%(t-1.5),'thrown magazine',np.round(np.array(m[0][:3])-g,2) if m else '-','from the gun | in the hand',np.round(np.array(f['newMag'][:3])-g,2) if f.get('newMag') else '-')
go('now')
