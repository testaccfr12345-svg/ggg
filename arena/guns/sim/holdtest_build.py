"""makes the five approved (round 1) gun scripts with a live hold switch: _G.HoldPick = NOW / A / B. TEMP, only for his test, never saved"""
import re,os,holdlab as H
BW=os.path.abspath('../fx/before_wire')+'/'; OUT=os.path.abspath('../fx/holdtest')+'/'; exec(open('h_final.py').read())
H.G=BW
def once(s,a,b): assert s.count(a)==1,(s.count(a),a[:90]); return s.replace(a,b)
v=lambda p:'V3(%s)'%', '.join('%.4f'%x for x in p)
POLL='	if _G.HoldPick and _G.HoldPick ~= S.holdName then\n		S.holdName = _G.HoldPick\n		useHold(S.holdName)\n	end\n'
def tab(k):
    o='local HOLDS = { -- TEMP hold test\n'
    for n in('A','B'):
        q=PICK[k][n]; o+='	%s = { d = %s, r = %s, el = %s },\n'%(n,v(q['d']),v(q['r']),v(q['el']))
    return o+'}\n'
X='CFrame.new(PIVOT) * CFrame.Angles(math.rad(h.r.X), math.rad(h.r.Y), math.rad(h.r.Z)) * CFrame.new(-PIVOT0)'
# AK
s=open(BW+'AKClient.client.lua').read(); a='local L_LOW = V3(-0.24, -1.45, -0.95) -- left hand below the picture (view space)\n'
s=once(s,a,a+tab('AKM')+'''local PIVOT0, TILT0, L_ARM0, L_SHOULDER0 = PIVOT, TILT, L_ARM, L_SHOULDER
local function useHold(name)
	local h = HOLDS[name]
	PIVOT, TILT, L_ARM, L_SHOULDER = PIVOT0, TILT0, L_ARM0, L_SHOULDER0
	if h then
		PIVOT = PIVOT0 + h.d
		TILT = %s * TILT0
		local G = TILT * HOLD * GC0
		local hand = G * (L_ARM0 * V3(0, L_HALF, 0))
		local dir = (hand - h.el).Unit
		local x = G:VectorToWorldSpace(L_ARM0.RightVector)
		x = (x - dir * x:Dot(dir)).Unit
		L_ARM = G:Inverse() * CFrame.fromMatrix(hand - dir * L_HALF, x, dir)
		L_SHOULDER = h.el
	end
	GUN_REST = TILT * HOLD * GC0
	L_REST, R_REST = GUN_REST * L_ARM, GUN_REST * R_ARM
	R_SHOULDER = R_REST * V3(0, -R_HALF, 0)
end
'''%X)
a='RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)\n	if not S.equipped and not S.holsterAt then return end\n'; s=once(s,a,a+POLL); open(OUT+'AKClient.client.lua','w').write(s)
# shotgun
s=open(BW+'ShotgunClient.client.lua').read(); i=s.index('local SH_HI, SH_LO, L_REST'); j=s.index('\nend\n',i)+5
s=s[:j]+tab('R870')+'''local PIVOT0, REST0, SH_HI0 = PIVOT, GUN_REST, SH_HI
local function useHold(name)
	local h = HOLDS[name]
	PIVOT, GUN_REST, SH_HI = PIVOT0, REST0, SH_HI0
	if h then
		PIVOT = PIVOT0 + h.d
		GUN_REST = %s * REST0
		SH_HI = h.el
	end
	local hand = GUN_REST * (PUMP_HAND + V3(-0.030, -0.050, -0.020))
	local dir = (hand - SH_HI).Unit
	local x = GUN_REST:VectorToWorldSpace(V3(0.9288, -0.3586, 0.0931))
	x = (x - dir * x:Dot(dir)).Unit
	L_REST = CFrame.fromMatrix(hand - dir * L_LEN, x, dir)
end
'''%X+s[j:]
a='RunService:BindToRenderStep("ShotgunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)\n	if not S.equipped and not S.holsterAt then return end\n'; s=once(s,a,a+POLL); open(OUT+'ShotgunClient.client.lua','w').write(s)
# pistols
for f,k,blk in(('PistolClient.client.lua','USP',0),('DeagleClient.client.lua','DEAGLE',1)):
    s=open(BW+f).read(); t='local HOLDS = { -- TEMP hold test: gun, right arm, left arm\n	NOW = { HIP, R_ARM, L_ARM },\n'
    for n in('A','B'):
        _,cfg=H.patch(k,PICK[k][n]); c=[list(re.finditer(nm+r' = (CFrame\.new\([^)]*\))',cfg))[blk].group(1) for nm in('HipCF','RightArmCF','LeftArmCF')]; t+='	%s = { %s, %s, %s },\n'%(n,*c)
    m=re.search(r'local L_ELBOW = [^\n]*\n',s); s=s[:m.end()]+t+'''}
local function useHold(name)
	HIP, R_ARM, L_ARM = unpack(HOLDS[name] or HOLDS.NOW)
	R_HAND, L_HAND = R_ARM * V3(0, R_HALF, 0), L_ARM * V3(0, L_HALF, 0)
	HAND_V, L_REST = HIP * R_HAND, HIP * L_ARM
	L_ELBOW = L_REST * V3(0, -L_HALF * 1.3, 0)
end
'''+s[m.end():]
    m=re.search(r'RunService:BindToRenderStep\("\w+", Enum\.RenderPriority\.Camera\.Value \+ 1, function\(dt\)\n',s); s=s[:m.end()]+POLL+s[m.end():]; open(OUT+f,'w').write(s)
# uzi
s=open(BW+'UziClient.client.lua').read(); m=re.search(r'local L_PARK_V = [^\n]*\n',s); t='local HOLDS = { -- TEMP hold test\n	NOW = { sh = TUNE.sh, arot = TUNE.arot, grip = TUNE.grip },\n'
for n in('A','B'): q=PICK['UZI'][n]['tune']; t+='	%s = { sh = %s, arot = %s, grip = %s },\n'%(n,v(q['sh']),v(q['arot']),v(q['grip']))
s=s[:m.end()]+t+'''}
local function useHold(name)
	local h = HOLDS[name] or HOLDS.NOW
	TUNE.sh, TUNE.arot, TUNE.grip = h.sh, h.arot, h.grip
	GRIP_V = TUNE.grip
	L_REST_V = holdU() * GC0 * armTo(PARK, holdU())
	L_PARK_V = CFrame.new(L_REST_V * V3(0, L_LEN, 0))
end
'''+s[m.end():]
a='RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)\n	if not S.equipped and not S.holsterAt then return end\n'; s=once(s,a,a+POLL); open(OUT+'UziClient.client.lua','w').write(s)
open(OUT+'HoldTest.client.lua','w').write('''-- TEMP: switch between the old hold and the two new ones while playing. Delete after the pick
local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "HoldTest", false, 50
local row = Instance.new("Frame")
row.AnchorPoint, row.Position, row.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 6), UDim2.fromOffset(222, 38)
row.BackgroundTransparency = 1
row.Parent = gui
local list = Instance.new("UIListLayout")
list.FillDirection, list.Padding, list.SortOrder = Enum.FillDirection.Horizontal, UDim.new(0, 6), Enum.SortOrder.LayoutOrder
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Parent = row
local all = {}
local function pick(name)
	_G.HoldPick = name
	for n, b in all do
		local on = n == name
		b.BackgroundColor3 = on and Color3.fromRGB(216, 69, 42) or Color3.fromRGB(28, 32, 28)
		b.BackgroundTransparency = on and 0 or 0.4
	end
end
for i, name in ipairs({ "NOW", "A", "B" }) do
	local b = Instance.new("TextButton")
	b.Size, b.LayoutOrder, b.AutoButtonColor = UDim2.fromOffset(70, 38), i, false
	b.Text, b.TextSize, b.TextColor3 = name == "NOW" and "OLD" or name, 18, Color3.new(1, 1, 1)
	b.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
	b.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	b.Parent = row
	b.Activated:Connect(function()
		pick(name)
	end)
	all[name] = b
end
gui.Parent = player:WaitForChild("PlayerGui")
pick("A")
''')
print('built')
