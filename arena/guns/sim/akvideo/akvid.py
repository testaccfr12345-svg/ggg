"""akvid.py [out file] : puts the reload solved from his video into AKClient (starts from the committed file REV, so it can be run again and again)"""
import sys,json,subprocess,re,numpy as np
REV='249dc39'; OUT=sys.argv[1] if len(sys.argv)>1 else 'ak2/AKClient.client.lua'
HOLD=eval(sys.argv[2]) if len(sys.argv)>2 else (.060,-.400,-.700)
SLIP=eval(sys.argv[3]) if len(sys.argv)>3 else (-.10,.17,.075)
ELB=eval(sys.argv[4]) if len(sys.argv)>4 else (.55,-.05,.45)
s=subprocess.run(['git','-C','/home/user/ggg','show',REV+':arena/guns/AKClient.client.lua'],capture_output=True,text=True).stdout
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:130]); s=s.replace(a,b)
KEYS=sys.argv[5] if len(sys.argv)>5 else 'keys.json'
K=json.load(open(KEYS)); D=np.load('facts.npz'); G=D['G']
f=lambda x,n=3:('%.*f'%(n,x)).replace('-0.'+'0'*n,'0.'+'0'*n); v3=lambda v,n=3:'V3(%s, %s, %s)'%tuple(f(x,n) for x in v)
def keys(L,n=3,per=7,ind='\t\t'):
    o=[]
    for i in range(0,len(L),per): o.append(ind+' '.join('{ %s, %s%s },'%(f(k[0]),k[1] if isinstance(k[1],str) else v3(k[1],n) if not np.isscalar(k[1]) else f(k[1],n),', "%s"'%k[2] if len(k)>2 else '') for k in L[i:i+per]))
    return '\n'.join(o)
SP=1.15; mag=[(t*SP,p,v) for t,p,v in K['mag']]
# coming up from below: the pose of the pause, moved down in the picture (how far: read from his hand)
from magfit import gv
low=[]; p0,v0=np.array(mag[0][1]),mag[0][2]
for tau,dy in((.200,-.33),(.222,-.17),(.244,-.085),(.267,-.045)): R=np.linalg.inv(G)[:3,:3]; 
import keygen as KG
def gunR(tau): m=KG.tomine(gv(max(tau,.2)))[0]; return m[:3,:3]
for tau,dy in((.200,-.36),(.222,-.17),(.244,-.085),(.267,-.045)): low.append((tau*SP,(p0+gunR(tau).T@np.array([0,dy,0])).tolist(),v0))
mag=low+mag
DX=lambda u:float(np.interp(u,[0,.5,.517,.533,.55,.567,.583],[.185,.185,.155,.11,.06,.025,0])) # before the kick it sits further right: its bottom stays inside the hand
mag=[(t,(np.array(p)+gunR(t/SP).T@np.array([DX(t/SP),0,0])).tolist(),v) for t,p,v in mag]
hk=lambda t:'hooked(%g)'%t
SLAM=[(1.0,24,'hit'),(1.067,25),(1.133,35),(1.20,43),(1.29,42,'rest'),(1.317,38),(1.333,28),(1.350,16),(1.367,6),(1.383,0,'hit')]
P=[(t,p) for t,p,v in mag[:-1]]; V=[(t,v) for t,p,v in mag[:-1]]; P[0]=P[0]+('rest',); 
P=P+[(t*SP,hk(a) if a else 'ZERO')+tuple(k) for t,a,*k in SLAM]; V=V+[(t*SP,'V3(%g, 0, 0)'%a if a else 'ZERO')+tuple(k) for t,a,*k in SLAM]
i=s.index('local RELOAD = {'); j=s.index('local DRAW_T, HOLSTER_T'); gp,gr=K['gunP'],K['gunR']
s=s[:i]+'''local RELOAD = { length = 2.300, refill = 1.610, magOut = 0.590, magIn = 1.590 }
-- Every key below was read frame by frame from the clip the user picked (2026-12-22), 1.15 of this clock = one real second:
-- the new magazine comes up, touches the old one, waits, knocks it out, swings far left, hooks in at the front lug, the hand winds up, waits, slams it in, stays, leaves
local NEW_MAG, TAP, KNOCK, HOOK, LEAVE = 0.230, 0.345, 0.613, 1.150, 1.800
local HOLD_NEW = '''+v3(HOLD)+''' -- left hand on the magazine (gun space): from the front, so the magazine is never covered
local LUG = V3(0, 0.10, -0.50) - MC0.Position -- front lug: hooked in there the magazine can only turn around it
local function turned(v) -- degrees around the axis v
	local a = v.Magnitude
	return a > 1e-3 and CFrame.fromAxisAngle(v / a, math.rad(a)) or CFrame.identity
end
local function hooked(tilt) -- how far its middle is from its place in the gun while it hangs on the lug, bottom swung forward by tilt degrees
	return LUG - CFrame.Angles(math.rad(tilt), 0, 0) * LUG
end
local PATH = {}
do
	-- the left hand lets go and drops out of the picture
	PATH.reach = Motion.path({
		{ 0, L_HAND }, { 0.040, L_HAND + V3(-0.030, -0.030, 0.040) }, { 0.085, V3(-0.190, -0.420, -0.880) }, { 0.130, V3(-0.300, -0.900, -0.620) }, { 0.230, HAND_IN, "rest" },
	})
	-- the NEW magazine: way from its place in the gun, and how it is turned (degrees around an axis)
	PATH.magP = Motion.path({
'''+keys(P)+'''
	})
	PATH.magV = Motion.path({
'''+keys(V,1)+'''
	})
	PATH.slip = Motion.path({ { NEW_MAG, '''+v3(SLIP)+''' }, { 0.565, '''+v3(SLIP)+''', "rest" }, { 0.690, ZERO, "rest" } }) -- he holds it higher until it is out
	-- the OLD magazine: gives a little under the push, then its bottom is thrown up over the front lug
	PATH.oldR = Motion.path({ { TAP, 0 }, { 0.400, 1.2 }, { 0.540, 2.4 }, { 0.575, 4 }, { 0.595, 15 }, { KNOCK, 38 } })
	-- after the click: palm stays on it, then back to the handguard
	PATH.back = Motion.path({
		{ 1.590, HOLD_NEW }, { 1.630, HOLD_NEW + V3(0, 0.012, 0.010) }, { 1.700, HOLD_NEW + V3(0, -0.010, -0.002) }, { LEAVE, HOLD_NEW + V3(0, -0.002, 0), "rest" },
		{ 1.845, V3(-0.060, -0.370, -0.860) }, { 1.890, V3(-0.170, -0.240, -0.970) }, { 1.935, V3(-0.150, -0.120, -1.060) }, { 1.978, L_HAND, "hit" },
	})
	-- the gun: move (view axes) and turn (degrees around the grip)
	PATH.gunP = Motion.path({
'''+keys(gp)+'''
	})
	PATH.gunR = Motion.path({
'''+keys(gr,1)+'''
	})
	-- the head: leans in at once, follows the pull, dips with the push (degrees: pitch, yaw, roll)
	PATH.head = Motion.path({
		{ 0, ZERO }, { 0.08, V3(-0.40, 0, -1.10) }, { 0.20, V3(-0.35, 0, -0.90) }, { TAP, V3(-0.70, 0, -1.10) }, { 0.57, V3(-0.95, 0, -1.30) }, { 0.66, V3(-0.35, 0, -0.60) }, { 0.82, V3(-0.50, 0, -0.45) }, { 1.02, V3(-0.70, 0, -0.60) },
		{ HOOK, V3(-0.60, 0, -0.95) }, { 1.36, V3(-1.05, 0, -1.10) }, { 1.50, V3(-1.15, 0, -1.00) }, { 1.65, V3(-0.45, 0, -0.85) }, { 1.80, V3(-0.50, 0, -0.78) }, { 1.94, V3(-0.30, 0, -0.10) }, { 2.10, V3(0.16, 0, 0.30) }, { 2.30, ZERO },
	})
	PATH.touch = Motion.path({ { 0, 1 }, { 0.05, 0.8 }, { 0.12, 0, "rest" }, { 0.24, 0, "rest" }, { TAP, 1, "rest" }, { 0.58, 1, "rest" }, { 0.65, 0.3 }, { 0.75, 0.1 }, { 1.00, 0.2 }, { 1.10, 0.8 }, { HOOK, 1, "rest" }, { LEAVE, 1, "rest" }, { 1.89, 0.5 }, { 1.978, 1, "rest" } }) -- 1 = the left hand rides on the gun, 0 = it belongs to the body
	PATH.help = Motion.path({ { 0, 1 }, { 0.09, 0.1 }, { 0.16, 0, "rest" }, { 0.30, 0, "rest" }, { 0.42, 0.3 }, { 0.58, 0.35 }, { 0.65, 0, "rest" }, { 1.06, 0, "rest" }, { 1.22, 0.45 }, { 1.48, 0.35 }, { 1.60, 0.85 }, { LEAVE, 0.5 }, { 1.88, 0.2 }, { 1.978, 1, "rest" } }) -- how much of the weight the left hand carries
	PATH.elbowL = Motion.path({ { 0.08, ZERO }, { 0.24, '''+v3(ELB)+''', "rest" }, { 0.58, '''+v3(ELB)+''', "rest" }, { 0.72, V3(-0.16, 0.14, 0) }, { 0.98, V3(-0.30, 0.36, 0) }, { HOOK, V3(-0.38, 0.50, 0) }, { 1.50, V3(-0.38, 0.50, 0) }, { 1.65, V3(-0.24, 0.28, 0) }, { LEAVE, V3(-0.18, 0.18, 0) }, { 1.978, ZERO, "rest" } }) -- the elbow goes out to the left while he feeds it in
end
'''+s[j:]
hand0=v3(p0+gunR(.2).T@np.array([.185,-.36,0])) # where the hand waits when the magazine appears
s=s.replace('{ 0.230, HAND_IN, "rest" }','{ NEW_MAG, CFrame.new(MC0.Position + '+hand0+') * turned('+v3(v0,1)+') * MC0.Rotation * (MC0_INV * (HOLD_NEW + '+v3(SLIP)+')), "rest" }')
# old numbers of the part after the click
r('		hand = mag * GRAB_M\n','		hand = mag * (MC0_INV * (HOLD_NEW + PATH.slip:at(t)))\n')
r('{ 1.86, HOLD_NEW + V3(0, -0.002, 0) }, { 1.93, V3(-0.105, -0.360, -0.430) }','{ LEAVE, HOLD_NEW + V3(0, -0.002, 0) }, { 1.93, V3(-0.105, -0.360, -0.430) }')
r('PATH.elbow = Motion.path({ { 1.86, ZERO }','PATH.elbow = Motion.path({ { LEAVE, ZERO }'); r('PATH.carrier = Motion.path({ { 1.86, 0 }','PATH.carrier = Motion.path({ { LEAVE, 0 }')
r('PATH.touch2 = Motion.path({ { 1.86, 1 }','PATH.touch2 = Motion.path({ { LEAVE, 1 }'); r('PATH.help2 = Motion.path({ { 1.86, 0.5 }','PATH.help2 = Motion.path({ { LEAVE, 0.5 }'); r('		{ 1.86, V3(-0.50, 0, -0.78) }','		{ LEAVE, V3(-0.50, 0, -0.78) }')
pe=lambda L,t:[np.interp(t,[k[0] for k in L],[k[1][c] for k in L]) for c in range(3)]
a=s.index('	PATH.gunP2 = Motion.path({'); b=s.index('	PATH.head2 = Motion.path({'); blk=s[a:b]
blk=blk.replace('PATH.gunP2 = Motion.path({','local boltP = {').replace('PATH.gunR2 = Motion.path({','local boltR = {').replace('\t})','\t}')
blk=blk.replace('{ 1.86, V3(-0.031, 0.074, 0.026) }','{ LEAVE, V3(-0.031, 0.074, 0.026) }').replace('{ 1.86, V3(5.2, 2.9, -17.0) }','{ LEAVE, V3(5.2, 2.9, -17.0) }')
blk+='''	PATH.firstP, PATH.firstR = Motion.path(boltP), Motion.path(boltR)
	-- in the reload the gun comes from the place where the magazine went in
	PATH.gunP2, PATH.gunR2 = Motion.path(table.clone(boltP)), Motion.path(table.clone(boltR))
	PATH.gunP2.keys[1], PATH.gunR2.keys[1] = { LEAVE, PATH.gunP:at(LEAVE) }, { LEAVE, PATH.gunR:at(LEAVE) }
	PATH.gunP2.keys[2], PATH.gunR2.keys[2] = { 1.95, PATH.gunP2.keys[1][2]:Lerp(boltP[3][2], 0.55) }, { 1.95, PATH.gunR2.keys[1][2]:Lerp(boltR[3][2], 0.55) }
'''; s=s[:a]+blk+s[b:]
r('pos = PATH.gunP2, rot = PATH.gunR2, head = PATH.head2','pos = PATH.firstP, rot = PATH.firstR, head = PATH.head2')
a=s.index('local function magPose(t)'); b=s.index('-- everything the reload wants at time t')
s=s[:a]+'''local function magPose(t)
	return CFrame.new(MC0.Position + PATH.magP:at(t)) * turned(PATH.magV:at(t)) * MC0.Rotation
end
local function oldPose(t)
	local tilt = PATH.oldR:at(t)
	return CFrame.new(MC0.Position + hooked(tilt)) * CFrame.Angles(math.rad(tilt), 0, 0) * MC0.Rotation
end
'''+s[b:]
r('	elseif t < 1.68 then\n','	elseif t < RELOAD.magIn then\n'); r('	elseif empty and t > 1.86 then\n','	elseif empty and t > LEAVE then\n')
r('PATH.touch:at(t), PATH.help:at(t), PATH.head:at(t), 0, ZERO','PATH.touch:at(t), PATH.help:at(t), PATH.head:at(t), 0, PATH.elbowL:at(t)')
r('S.empty and BOLT_AT + 0.89 or 2.155)','S.empty and BOLT_AT + 0.89 or 1.978)')
# the old magazine flies like his: flat spin in the picture, up a little, then drops
r('local fling = cam.LookVector * (6.2 + math.random() * 1.6) - cam.RightVector * (0.9 + math.random() * 0.8) + Vector3.new(0, 7.0 + math.random() * 0.9, 0)','local fling = cam.LookVector * (7.6 + math.random() * 1.2) - cam.RightVector * (0.9 + math.random() * 0.8) + Vector3.new(0, 4.7 + math.random() * 0.6, 0)')
r('cam.RightVector * (13 + math.random() * 4) + cam.UpVector * (4 + math.random() * 4), 44)','cam.RightVector * (8 + math.random() * 4) + cam.LookVector * (14 + math.random() * 5) + cam.UpVector * (math.random() * 4), 40)')
open(OUT,'w').write(s); print(OUT,len(s))
