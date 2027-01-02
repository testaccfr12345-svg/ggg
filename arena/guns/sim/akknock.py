"""akknock.py : puts the magazine knock into AKClient (start = git HEAD, so it can be run again after changing numbers here)"""
import subprocess
F='/home/user/ggg/arena/guns/AKClient.client.lua'; s=subprocess.run(['git','-C','/home/user/ggg','show','f5dc02f:arena/guns/AKClient.client.lua'],capture_output=True,text=True).stdout
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:120]); s=s.replace(a,b)
r('''local magVis = motors.Mag.Part1
local function setMagHidden(hidden)
	if magVis then
		magVis.LocalTransparencyModifier = hidden and 1 or 0
		for _, d in ipairs(magVis:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = hidden and 1 or 0 end
		end
	end
end
local function dropMag()
	if not magVis then return end
	local m = magVis:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") then d:Destroy() end
	end
''','''local magVis = motors.Mag.Part1
local function bareMag() -- a magazine without the joints that hold it in the gun
	local m = magVis:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") then d:Destroy() end
	end
	return m
end
-- the new magazine is already in the hand while the old one still sits in the gun, so there are two
local newMag, newJoint = bareMag(), Instance.new("Motor6D")
newMag.Name, newMag.LocalTransparencyModifier, newMag.Parent = "NewMag", 1, vm
newJoint.Name, newJoint.Part0, newJoint.Part1, newJoint.C0, newJoint.Parent = "NewMag", handle, newMag, motors.Mag.C0, handle
local function showNewMag(on)
	newMag.LocalTransparencyModifier = on and 0 or 1
end
local function dropMag() -- the old magazine, hit by the new one: it flies off forward and tumbles
	local m = bareMag()
''')
r('''	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) - cam.RightVector * 1.2 + Vector3.new(0, -4.5, 0), cam.RightVector * 2.5) -- it leaves the hand with the speed of the hand
	setMagHidden(true)
''','''	local fling = cam.LookVector * (6.2 + math.random() * 1.6) - cam.RightVector * (0.9 + math.random() * 0.8) + Vector3.new(0, 7.0 + math.random() * 0.9, 0)
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + fling, cam.RightVector * (13 + math.random() * 4) + cam.UpVector * (4 + math.random() * 4), 44) -- light at first, so the eye can follow it
''')
r('local RELOAD = { length = 2.550, refill = 1.700, magOut = 0.460, magIn = 1.680 }\nlocal NEW_MAG = 0.85\nlocal MAG_GONE = 0.76 -- the hand lets go of the old magazine\n',
  '''local RELOAD = { length = 2.550, refill = 1.700, magOut = 0.715, magIn = 1.680 }
local NEW_MAG, TAP, KNOCK = 0.30, 0.565, 0.735 -- the new one is in the hand (below the picture), it touches the catch, it throws the old one out
''')
i=s.index('	-- left hand while it is not carrying a magazine (gun space)\n'); j=s.index('	-- after the click: palm stays on it')
s=s[:i]+'''	-- the left hand lets go and drops to the pouch
	PATH.reach = Motion.path({
		{ 0, L_HAND }, { 0.06, L_HAND + V3(-0.030, -0.018, 0.045) }, { 0.13, V3(-0.170, -0.330, -0.860) }, { 0.21, V3(-0.300, -0.860, -0.560) }, { 0.30, V3(-0.392, -1.190, -0.292), "rest" },
	})
	-- the NEW magazine from the pouch to the click: way from its place in the gun, and how it is turned (degrees: tilt like it rocks in, yaw, roll).
	-- It comes up lying on its side with the lips under the receiver, presses the catch behind the old one, whips forward, swings out with it, comes back
	PATH.magP = Motion.path({
		{ 0.30, V3(-0.232, -1.080, 0.200), "rest" }, { 0.42, V3(-0.262, -0.520, 0.222) }, { 0.51, V3(-0.270, -0.075, 0.228) }, { TAP, V3(-0.258, -0.030, 0.200), "hit" }, { 0.62, V3(-0.256, -0.032, 0.190) }, { 0.685, V3(-0.256, -0.034, 0.180) },
		{ KNOCK, V3(-0.268, -0.012, 0.010) }, { 0.785, V3(-0.385, 0.012, -0.235) }, { 0.86, V3(-0.545, -0.060, -0.350) }, { 0.96, V3(-0.615, -0.170, -0.330) }, { 1.08, V3(-0.560, -0.265, -0.262) }, { 1.24, V3(-0.292, -0.318, -0.160) },
		{ 1.38, V3(-0.030, -0.262, -0.101) }, { 1.46, V3(0.012, -0.152, -0.117) }, { 1.535, V3(-0.002, -0.104, -0.106) },
		{ 1.595, V3(0, -0.087, -0.096), "hit" }, { 1.64, V3(0, -0.074, -0.076) }, { 1.68, ZERO, "hit" },
	})
	PATH.magR = Motion.path({
		{ 0.30, 0 }, { TAP, 2 }, { 0.685, 4 }, { KNOCK, 2 }, { 0.86, 14 }, { 1.08, 24 }, { 1.24, 24 },
		{ 1.38, 21.5 }, { 1.46, 18.5 }, { 1.535, 17.6 }, { 1.595, 17, "hit" }, { 1.64, 13.5 }, { 1.68, 0, "hit" },
	})
	PATH.magT = Motion.path({
		{ 0.30, V3(0, 8, -58) }, { 0.42, V3(0, 6, -76) }, { TAP, V3(0, 0, -83), "hit" }, { 0.685, V3(0, 2, -82) }, { KNOCK, V3(0, 14, -78) }, { 0.785, V3(0, 20, -62) }, { 0.86, V3(0, 16, -42) }, { 0.96, V3(0, 10, -30) }, { 1.08, V3(0, 5, -24) }, { 1.24, V3(0, 1, -10) }, { 1.38, ZERO, "rest" },
	})
	-- the OLD magazine: gives a little under the push, then rocks out over its front lug
	PATH.oldP = Motion.path({ { TAP, ZERO }, { 0.60, V3(0, -0.002, -0.005) }, { 0.685, V3(0, -0.006, -0.012) }, { 0.712, V3(0, -0.028, -0.050) }, { KNOCK, V3(0, -0.070, -0.105) } })
	PATH.oldR = Motion.path({ { TAP, 0 }, { 0.60, 1.2 }, { 0.685, 2.6 }, { 0.712, 12 }, { KNOCK, 27 } })
'''+s[j:]
r('''{ 0.25, V3(-0.018, 0.042, 0.024) }, { 0.34, V3(-0.022, 0.040, 0.022) }, { 0.44, V3(-0.024, 0.022, 0.008) }, { 0.54, V3(-0.018, 0.056, 0.032) }, { 0.66, V3(-0.022, 0.044, 0.030) },
		{ 0.96, V3(-0.009, 0.028, 0.040) }, { 1.20, V3(-0.024, 0.052, 0.026) }, { 1.40,''','''{ 0.25, V3(-0.020, 0.060, 0.020) }, { 0.42, V3(-0.034, 0.098, 0.012) }, { 0.54, V3(-0.038, 0.108, 0.010) }, { 0.60, V3(-0.034, 0.098, 0.002) }, { 0.69, V3(-0.037, 0.092, -0.006) },
		{ 0.76, V3(-0.028, 0.124, 0.034) }, { 0.86, V3(-0.036, 0.100, 0.016) }, { 1.04, V3(-0.034, 0.088, 0.022) }, { 1.22, V3(-0.032, 0.066, 0.026) }, { 1.40,''')
r('''{ 0.28, V3(4.5, 2.7, -11.2) }, { 0.36, V3(3.2, 3.0, -9.6) }, { 0.45, V3(0.2, 2.8, -10.8) }, { 0.55, V3(6.2, 1.9, -11.4) }, { 0.67, V3(4.2, 1.8, -9.6) },
		{ 0.96, V3(2.0, 0.4, -7.0) }, { 1.19, V3(5.2, 3.0, -11.0) }, { 1.40,''','''{ 0.28, V3(4.6, 2.8, -12.0) }, { 0.42, V3(6.2, 3.6, -17.0) }, { 0.54, V3(6.8, 3.9, -18.5) }, { 0.60, V3(5.2, 4.3, -17.4) }, { 0.69, V3(4.0, 4.7, -18.4) },
		{ 0.76, V3(9.6, 2.4, -14.6) }, { 0.86, V3(6.4, 3.5, -17.2) }, { 1.04, V3(6.6, 3.4, -15.6) }, { 1.22, V3(5.8, 3.6, -13.6) }, { 1.40,''')
r('''{ 0.42, V3(-0.70, 0, -1.00) }, { 0.55, V3(-0.35, 0, -0.90) }, { 0.75, V3(-0.85, 0, -0.35) }, { 0.95, V3(-1.35, 0, 0.15) }, { 1.20, V3(-1.05, 0, -0.45) },''',
  '''{ 0.42, V3(-0.55, 0, -0.95) }, { 0.57, V3(-0.80, 0, -1.20) }, { 0.69, V3(-0.95, 0, -1.30) }, { 0.78, V3(-0.35, 0, -0.60) }, { 0.95, V3(-0.55, 0, -0.45) }, { 1.20, V3(-0.95, 0, -0.60) },''')
r('''{ 0, 1 }, { 0.05, 0.9 }, { 0.14, 0.4 }, { 0.24, 1, "rest" }, { 0.47, 1, "rest" }, { 0.64, 0.1 }, { 0.80, 0, "rest" }, { 1.22, 0, "rest" }, { 1.48, 0.7 },''',
  '''{ 0, 1 }, { 0.05, 0.9 }, { 0.14, 0.4 }, { 0.24, 0, "rest" }, { 0.36, 0, "rest" }, { 0.50, 0.7 }, { TAP, 1, "rest" }, { 0.72, 1, "rest" }, { 0.80, 0.5 }, { 0.95, 0.15 }, { 1.22, 0.15 }, { 1.48, 0.7 },''')
r('''{ 0, 1 }, { 0.09, 0.2 }, { 0.27, 0.65 }, { 0.44, 0.6 }, { 0.56, 0, "rest" }, { 1.44, 0, "rest" },''','''{ 0, 1 }, { 0.09, 0.2 }, { 0.20, 0, "rest" }, { 0.52, 0, "rest" }, { 0.62, 0.3 }, { 0.70, 0.35 }, { 0.77, 0, "rest" }, { 1.44, 0, "rest" },''')
r('''	if once("grab", 0.265) then
		knock:hit(V3(0.004, 0.007, 0), deg(0.6, 0.3, 1.1))
		head:hit(0.12, 0, 0.10)
	end
	if once("out", RELOAD.magOut) then
		play("MagOut", 0.97 + math.random() * 0.06)
		knock:hit(V3(0, 0.006, 0.010), deg(1.4, wob(0.3), -1.8 + wob(0.4))) -- magazine rocks out: the hand twists the gun with it
		head:hit(0.30, 0, -0.20)
	end
	if once("let go", MAG_GONE) then -- the hand is below the picture by now
		dropMag()
		S.magHidden = true
	end
	if once("new", NEW_MAG) then
		S.magHidden = false
		setMagHidden(false)
	end
''','''	S.knocked = t >= KNOCK
	showNewMag(t >= NEW_MAG and not S.knocked)
	if once("tap", TAP) then -- steel on steel: the new magazine lands on the catch
		knock:hit(V3(0.003, 0.004, -0.008), deg(-0.9, 0.7 + wob(0.2), 0.8))
		head:hit(0.14, 0, 0.10)
	end
	if once("out", RELOAD.magOut) then
		play("MagOut", 0.97 + math.random() * 0.06)
		knock:hit(V3(0.002, 0.010, 0.014), deg(2.2, wob(0.4), -2.0 + wob(0.4))) -- the catch gives, the whole gun jumps with the flick
		head:hit(0.42, 0, -0.26)
	end
	if once("knock", KNOCK) then
		dropMag()
	end
''')
r('''local function magPose(t)
	return CFrame.new(MC0.Position + PATH.magP:at(t)) * MC0.Rotation * CFrame.Angles(math.rad(PATH.magR:at(t)), 0, 0)
end''','''local function magPose(t)
	local turn = PATH.magT:at(t)
	return CFrame.new(MC0.Position + PATH.magP:at(t)) * CFrame.Angles(0, 0, math.rad(turn.Z)) * CFrame.Angles(0, math.rad(turn.Y), 0) * MC0.Rotation * CFrame.Angles(math.rad(PATH.magR:at(t)), 0, 0)
end
local function oldPose(t)
	return CFrame.new(MC0.Position + PATH.oldP:at(t)) * MC0.Rotation * CFrame.Angles(math.rad(PATH.oldR:at(t)), 0, 0)
end''')
r('''-- everything the reload wants at time t: gun move, gun turn, left hand (gun space), magazine (gun space or nil), touch, help, head, bolt, elbow
''','''-- everything the reload wants at time t: gun move, gun turn, left hand (gun space), magazine in the hand (gun space or nil), touch, help, head, bolt, elbow
''')
r('	if t < 0.33 then\n		hand = PATH.reach:at(t)','	if t < NEW_MAG then\n		hand = PATH.reach:at(t)')
# render step
r('''	motors.Mag.Transform = magover:step(MC0_INV * inv * (mag and held * mag or gun * MC0), dt)
''','''	local inGun = gun * MC0
	if mag and not S.knocked then -- two magazines: the old one gives under the push, the new one is in the hand
		inGun = gun * oldPose(math.max(t, TAP))
		newJoint.Transform = MC0_INV * inv * held * mag
	end
	motors.Mag.Transform = magover:step(MC0_INV * inv * (mag and S.knocked and held * mag or inGun), dt)
''')
r('''	S.magHidden = nil
	refreshAmmo()''','''	S.knocked = false
	refreshAmmo()''')
r('''	S.poseT, S.magHidden = nil, nil
	setMagHidden(false)
	setBolt(0)''','''	S.poseT, S.knocked = nil, false
	showNewMag(false)
	setBolt(0)''')
r('''				S.poseT, S.magHidden = nil, nil
				setMagHidden(false)''','''				S.poseT, S.knocked = nil, false
				showNewMag(false)''')
open(F,'w').write(s); print('written',len(s))
