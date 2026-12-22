"""writes the picked hold into SoldierAnim.client.lua (numbers + the few lines that keep both hands on the gun)"""
import re,sys
from moves import *
from kit3 import make3,AIM3
F='/home/user/ggg/arena/enemies/SoldierAnim.client.lua'
def cfs(M): v=list(M[:3,3])+list(M[:3,:3].ravel()); return 'CF(%s)'%', '.join(('%.4f'%x).rstrip('0').rstrip('.') if abs(x)>5e-5 else '0' for x in v)
def table(I,A,PL):
    o='local POSE = {\n'
    for n,P,c in(('idle',I,'low ready: stock at the chest, both hands on the gun, muzzle down to his left'),('aim',A,'stock in the shoulder, right arm level, left arm comes up from below, left hand ahead of the magazine')):
        o+='\t%s = { -- %s\n'%(n,c)+''.join('\t\t%s = %s,\n'%(k,cfs(P[k])) for k in('rs','ls','neck','root','gun'))+'\t},\n'
    return o+'}\nlocal BELT = %s -- left hand at the magazines on his belt (reload)\n'%cfs(PL)
if __name__=='__main__':
    I,A=make(**LOW),make3(**AIM3); PL=BELT; s=open(F).read()
    def r(a,b):
        global s
        assert s.count(a)==1,(s.count(a),a[:90]); s=s.replace(a,b)
    i=s.index('local POSE = {\n'); j=s.index('local HIP_R = '); s=s[:i]+table(I,A,PL)+s[j:]
    if 'as ONE piece' not in s:
        i=s.index('		-- torso rotation relative to the root part'); j=s.index('		r.j.root.C0 = CF(0, -bob, 0) * rootRot\n')
        s=s[:i]+'''		-- legs stay, the chest turns to the target and takes half of the up and down. Then his stance (left shoulder forward)
		local rootRot = CFrame.Angles(0, r.twist, 0) * CFrame.Angles(r.pitch * 0.55 - k * 0.04, 0, 0) * p.root
'''+s[j:]
        i=s.index('		-- arms carry the rest of the pitch'); j=s.index('	end\nend)\n',i)
        s=s[:i]+'''		-- the rest of the up and down, breathing and recoil move gun and both arms as ONE piece around the shoulders, in the direction he aims,
		-- so the hands never leave the gun
		local stance = p.root.Rotation
		local turn = stance:Inverse() * CFrame.Angles(r.pitch * 0.45 + k * 0.09 + br, 0, 0) * CF(0, 0, k * 0.12) * stance
		local lift = CF(0, 0.5, 0) * turn * CF(0, -0.5, 0)
		r.j.rs.C0 = lift * p.rs
		r.j.ls.C0 = lift * p.ls:Lerp(BELT, rl)
		r.j.gun.C0 = p.gun * CFrame.Angles(0, 0, rl * 0.35)
		r.j.neck.C0 = p.neck * CFrame.Angles(r.pitch * 0.35 + br * 0.5, 0, 0) -- the head stays on the stock
'''+s[j:]
    open(F,'w').write(s); print('gun scale %.3f'%(1.1*LOW['K']))
