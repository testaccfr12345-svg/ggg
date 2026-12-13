local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("GunRemote")

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 90,
	Spread = 1.4,
	Range = 1000,
	Fov = 80,
	Skin = Color3.fromRGB(234, 184, 146),
	TracerSpeed = 750,
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.5 } },
}

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, lag = { p = Vector3.zero, v = Vector3.zero }, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, shotsInBurst = 0, reloadStart = 0, lastLook = nil, shake = CFrame.new(), tailToken = 0, played = {}, shots = {}, mv = { mode = "hold", t = 0, cur = CFrame.new(), curArm = 0, from = CFrame.new(), fromArm = 0, fade = 1 } }

local vm = ReplicatedStorage:WaitForChild("AKM_Viewmodel"):Clone()
vm.Name = "ViewModel"
for _, d in ipairs(vm:GetDescendants()) do
	if d:IsA("AnimationController") or d.Name == "ReviewLight" then d:Destroy() end
end
local saves = vm:FindFirstChild("AnimSaves")
if saves then saves.Parent = nil end
local root = vm:WaitForChild("HumanoidRootPart")
local handle = vm:WaitForChild("Gun")
local muzzle = handle:WaitForChild("Muzzle")
local muzzleTip = handle:WaitForChild("MuzzleTip")
local motors = { Gun = root:WaitForChild("Gun"), Mag = handle:WaitForChild("Mag"), LeftArm = handle:WaitForChild("LeftArm"), RightArm = handle:WaitForChild("RightArm") }
root.Anchored = true

local function emitter(texture)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = 0
	pe.Speed = NumberRange.new(0)
	pe.Lifetime = NumberRange.new(0.04)
	pe.Rotation = NumberRange.new(0, 360)
	pe.LockedToPart = true
	pe.Parent = muzzle
	return pe
end
local core = emitter(CFG.Flash[1])
local glow = emitter(CFG.Glow)
glow.Lifetime = NumberRange.new(0.06)
glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
local sparks = emitter(CFG.Spark)
sparks.LockedToPart = false
sparks.Speed = NumberRange.new(14, 26)
sparks.Lifetime = NumberRange.new(0.05, 0.11)
sparks.SpreadAngle = Vector2.new(22, 22)
sparks.Drag = 8
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.045), NumberSequenceKeypoint.new(1, 0.01) })
sparks.EmissionDirection = Enum.NormalId.Front
local side = Instance.new("Beam")
side.Attachment0 = muzzle
side.Attachment1 = muzzleTip
side.FaceCamera = true
side.LightInfluence = 0
side.LightEmission = 1
side.Segments = 1
side.TextureMode = Enum.TextureMode.Stretch
side.Transparency = NumberSequence.new(0)
side.Enabled = false
side.Parent = handle
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 180, 90)
light.Range = 12
light.Brightness = 0
light.Shadows = false
light.Parent = muzzle
local smoke = Instance.new("ParticleEmitter")
smoke.Texture = CFG.Smoke
smoke.Color = ColorSequence.new(Color3.fromRGB(170, 170, 170))
smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.6) })
smoke.Lifetime = NumberRange.new(0.35, 0.6)
smoke.Speed = NumberRange.new(0.6, 1.4)
smoke.SpreadAngle = Vector2.new(18, 18)
smoke.Acceleration = Vector3.new(0, 1.5, 0)
smoke.Rotation = NumberRange.new(0, 360)
smoke.RotSpeed = NumberRange.new(-40, 40)
smoke.LightInfluence = 0.4
smoke.Rate = 0
smoke.EmissionDirection = Enum.NormalId.Front
smoke.Parent = muzzle

local sounds = {}
for name, d in pairs(CFG.Sounds) do
	local s = Instance.new("Sound")
	s.Name = "AK_" .. name
	s.SoundId = d[1]
	s.Volume = d[2]
	s.Parent = SoundService
	sounds[name] = s
end
local function play(name, pitch)
	local s = sounds[name]
	if not s then return end
	if name == "Shot" then
		local c = s:Clone()
		c.PlaybackSpeed = pitch or 1
		c.Parent = SoundService
		c:Play()
		Debris:AddItem(c, 2.3)
	else
		s.PlaybackSpeed = pitch or 1
		s.TimePosition = 0
		s:Play()
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "GunHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local ammoLabel = Instance.new("TextLabel")
ammoLabel.AnchorPoint = Vector2.new(1, 1)
ammoLabel.Position = UDim2.new(1, -24, 1, -18)
ammoLabel.Size = UDim2.fromOffset(200, 40)
ammoLabel.BackgroundTransparency = 1
ammoLabel.Font = Enum.Font.GothamBold
ammoLabel.TextSize = 30
ammoLabel.TextColor3 = Color3.new(1, 1, 1)
ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
ammoLabel.Parent = gui
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Parent = gui
local dc = Instance.new("UICorner")
dc.CornerRadius = UDim.new(1, 0)
dc.Parent = dot

local function refreshAmmo()
	ammoLabel.Text = (S.reloading and "RELOADING" or tostring(S.ammo)) .. "  /  " .. S.reserve
end

local REST = CFrame.new()
local PIVOT = CFrame.new(0.42, -0.72, -0.5)
local LAG_MAX = math.rad(4)

local ANIM = { Enter = {{0.0000,0.0000,-0.0000,1.0000,-0.0000,0.0000,-0.0000,1.0000,0.0000,-0.0000,0.0000,1.0000,0.0000,0.0000},{-0.0084,0.0007,0.0151,0.9997,-0.0075,0.0227,0.0074,0.9999,0.0069,-0.0228,-0.0067,0.9997,0.0000,0.0000},{-0.0165,0.0033,0.0343,0.9989,-0.0127,0.0461,0.0120,0.9998,0.0156,-0.0462,-0.0150,0.9988,0.0000,0.0000},{-0.0244,0.0075,0.0564,0.9974,-0.0162,0.0700,0.0145,0.9996,0.0256,-0.0704,-0.0245,0.9972,0.0000,0.0000},{-0.0324,0.0128,0.0800,0.9953,-0.0189,0.0946,0.0154,0.9992,0.0367,-0.0953,-0.0351,0.9948,0.0000,0.0000},{-0.0409,0.0167,0.1146,0.9923,-0.0185,0.1223,0.0127,0.9988,0.0481,-0.1231,-0.0462,0.9913,0.0000,0.0000},{-0.0493,0.0194,0.1594,0.9882,-0.0150,0.1525,0.0058,0.9982,0.0604,-0.1531,-0.0588,0.9865,0.0000,0.0000},{-0.0570,0.0246,0.1984,0.9835,-0.0117,0.1805,-0.0020,0.9971,0.0755,-0.1809,-0.0746,0.9807,0.0000,0.0000},{-0.0632,0.0359,0.2157,0.9794,-0.0117,0.2015,-0.0078,0.9954,0.0955,-0.2017,-0.0951,0.9748,0.0000,0.0000},{-0.0720,0.0633,0.2132,0.9768,-0.0156,0.2137,-0.0118,0.9919,0.1261,-0.2140,-0.1257,0.9687,0.0000,0.0000},{-0.0816,0.0972,0.2076,0.9747,-0.0209,0.2226,-0.0151,0.9872,0.1586,-0.2231,-0.1579,0.9619,0.0000,0.0000},{-0.0822,0.1135,0.2068,0.9718,-0.0253,0.2346,-0.0162,0.9847,0.1735,-0.2354,-0.1724,0.9565,0.0000,0.0000},{-0.0634,-0.0118,0.2142,0.9616,-0.0947,0.2576,0.0718,0.9927,0.0969,-0.2649,-0.0747,0.9614,0.0000,0.0000},{-0.0110,-0.1841,0.2270,0.9430,-0.1373,0.3033,0.1570,0.9867,-0.0416,-0.2935,0.0869,0.9520,0.0283,0.1562},{-0.0051,-0.2635,0.2783,0.9508,-0.0847,0.2981,0.1456,0.9712,-0.1885,-0.2736,0.2227,0.9357,0.1220,0.5000},{0.0514,-0.4350,0.2649,0.9446,-0.0798,0.3185,0.1895,0.9247,-0.3303,-0.2681,0.3723,0.8885,0.2505,0.8438},{0.0605,-0.5711,0.1777,0.9581,-0.0815,0.2744,0.2167,0.8329,-0.5093,-0.1871,0.5475,0.8157,0.4049,1.0000},{0.0490,-0.7213,0.0986,0.9809,-0.0376,0.1907,0.1553,0.7414,-0.6528,-0.1168,0.6700,0.7331,0.5298,1.0000},{0.1708,-1.0070,-0.0630,0.9813,0.0228,0.1914,0.1468,0.5549,-0.8189,-0.1248,0.8316,0.5411,0.7506,1.0000},{0.1719,-1.0702,-0.1141,0.9860,0.0356,0.1627,0.1250,0.4873,-0.8642,-0.1101,0.8725,0.4760,0.8113,1.0000},{0.1675,-1.0836,-0.1358,0.9903,0.0452,0.1317,0.0963,0.4603,-0.8825,-0.1005,0.8866,0.4514,0.8341,1.0000},{0.1737,-1.0537,-0.1089,0.9922,0.0545,0.1121,0.0730,0.4746,-0.8771,-0.1010,0.8785,0.4670,0.8170,1.0000},{0.1871,-1.0252,-0.0766,0.9929,0.0616,0.1020,0.0591,0.4888,-0.8704,-0.1035,0.8702,0.4816,0.7999,1.0000},{0.2398,-1.0383,-0.0979,0.9905,0.0783,0.1130,0.0655,0.4538,-0.8887,-0.1209,0.8877,0.4443,0.8281,1.0000},{0.3245,-1.0837,-0.1533,0.9854,0.0998,0.1383,0.0902,0.3831,-0.9193,-0.1447,0.9183,0.3685,0.8828,1.0000},{0.4095,-1.1490,-0.2115,0.9800,0.1048,0.1695,0.1283,0.3192,-0.9390,-0.1525,0.9419,0.2994,0.9294,1.0000},{0.4444,-1.2279,-0.2644,0.9823,0.0856,0.1669,0.1401,0.2573,-0.9561,-0.1247,0.9625,0.2407,0.9642,1.0000},{0.3805,-1.2816,-0.2948,0.9924,0.0321,0.1189,0.1109,0.1874,-0.9760,-0.0536,0.9818,0.1824,0.9899,1.0000},{0.3060,-1.2624,-0.3263,0.9969,-0.0102,0.0780,0.0787,0.1424,-0.9867,-0.0010,0.9898,0.1428,1.0000,1.0000},{0.2871,-1.2429,-0.3083,0.9965,-0.0241,0.0796,0.0821,0.1331,-0.9877,0.0132,0.9908,0.1346,1.0000,1.0000},{0.3075,-1.2410,-0.3012,0.9948,-0.0289,0.0980,0.1010,0.1327,-0.9860,0.0155,0.9907,0.1349,1.0000,1.0000},{0.3261,-1.2443,-0.2969,0.9933,-0.0292,0.1117,0.1147,0.1348,-0.9842,0.0137,0.9904,0.1372,1.0000,1.0000},{0.3209,-1.2457,-0.2929,0.9935,-0.0297,0.1096,0.1126,0.1346,-0.9845,0.0145,0.9905,0.1371,1.0000,1.0000},{0.2587,-1.2372,-0.2984,0.9971,-0.0389,0.0647,0.0691,0.1264,-0.9896,0.0304,0.9912,0.1287,1.0000,1.0000},{0.2081,-1.2299,-0.3002,0.9987,-0.0424,0.0287,0.0336,0.1219,-0.9920,0.0386,0.9916,0.1231,1.0000,1.0000},{0.1787,-1.2257,-0.3029,0.9991,-0.0426,0.0062,0.0113,0.1201,-0.9927,0.0415,0.9919,0.1204,1.0000,1.0000},{0.1819,-1.2286,-0.3054,0.9993,-0.0364,0.0070,0.0114,0.1220,-0.9925,0.0353,0.9919,0.1224,1.0000,1.0000},{0.1899,-1.2293,-0.3133,0.9995,-0.0302,0.0091,0.0127,0.1236,-0.9922,0.0288,0.9919,0.1240,1.0000,1.0000},{0.2289,-1.2357,-0.3267,0.9993,-0.0193,0.0306,0.0328,0.1289,-0.9911,0.0152,0.9915,0.1295,1.0000,1.0000},{0.2820,-1.2427,-0.3451,0.9982,-0.0089,0.0594,0.0600,0.1360,-0.9889,0.0007,0.9907,0.1362,1.0000,1.0000},{0.3410,-1.2481,-0.3603,0.9955,0.0050,0.0951,0.0933,0.1452,-0.9850,-0.0187,0.9894,0.1441,1.0000,1.0000},{0.3672,-1.2492,-0.3645,0.9936,0.0121,0.1127,0.1096,0.1500,-0.9826,-0.0288,0.9886,0.1477,1.0000,1.0000},{0.3955,-1.2479,-0.3651,0.9905,0.0238,0.1356,0.1303,0.1564,-0.9791,-0.0445,0.9874,0.1518,1.0000,1.0000},{0.4099,-1.2424,-0.3615,0.9874,0.0377,0.1534,0.1455,0.1618,-0.9760,-0.0617,0.9861,0.1543,1.0000,1.0000},{0.3981,-1.2303,-0.3566,0.9863,0.0510,0.1566,0.1465,0.1623,-0.9758,-0.0752,0.9854,0.1526,1.0000,1.0000},{0.3360,-1.2138,-0.3466,0.9907,0.0546,0.1248,0.1153,0.1518,-0.9817,-0.0726,0.9869,0.1441,1.0000,1.0000},{0.2861,-1.2006,-0.3349,0.9931,0.0606,0.1000,0.0904,0.1446,-0.9853,-0.0741,0.9876,0.1382,1.0000,1.0000},{0.2542,-1.1939,-0.3202,0.9937,0.0698,0.0871,0.0766,0.1422,-0.9869,-0.0813,0.9874,0.1360,1.0000,1.0000},{0.2380,-1.1931,-0.3171,0.9940,0.0771,0.0781,0.0666,0.1419,-0.9876,-0.0873,0.9869,0.1359,1.0000,1.0000},{0.2276,-1.1951,-0.3214,0.9944,0.0807,0.0681,0.0562,0.1415,-0.9883,-0.0894,0.9866,0.1362,1.0000,1.0000},{0.2420,-1.2047,-0.3273,0.9939,0.0826,0.0736,0.0610,0.1456,-0.9875,-0.0923,0.9859,0.1396,1.0000,1.0000},{0.2536,-1.2137,-0.3315,0.9938,0.0806,0.0769,0.0644,0.1482,-0.9869,-0.0910,0.9857,0.1421,1.0000,1.0000},{0.2588,-1.2212,-0.3381,0.9945,0.0743,0.0735,0.0618,0.1485,-0.9870,-0.0842,0.9861,0.1431,1.0000,1.0000},{0.2617,-1.2292,-0.3399,0.9952,0.0676,0.0701,0.0594,0.1489,-0.9871,-0.0772,0.9865,0.1442,1.0000,1.0000}}, Exit = {{0.1005,-1.2025,-0.2968,0.9987,0.0402,-0.0328,-0.0376,0.1240,-0.9916,-0.0358,0.9915,0.1253,1.0000,1.0000},{0.1328,-1.2207,-0.3089,0.9979,0.0626,-0.0141,-0.0224,0.1333,-0.9908,-0.0601,0.9891,0.1345,1.0000,1.0000},{0.1468,-1.2188,-0.3153,0.9970,0.0768,-0.0023,-0.0127,0.1362,-0.9906,-0.0758,0.9877,0.1368,1.0000,1.0000},{0.2034,-1.2106,-0.3033,0.9949,0.0956,0.0322,0.0160,0.1658,-0.9860,-0.0996,0.9815,0.1635,0.9919,1.0000},{0.2572,-1.1777,-0.2639,0.9922,0.1089,0.0607,0.0353,0.2220,-0.9744,-0.1196,0.9689,0.2164,0.9721,1.0000},{0.2773,-1.1316,-0.2181,0.9907,0.1161,0.0705,0.0353,0.2809,-0.9591,-0.1311,0.9527,0.2742,0.9506,1.0000},{0.2165,-1.0739,-0.2070,0.9937,0.1088,0.0266,-0.0082,0.3069,-0.9517,-0.1117,0.9455,0.3059,0.9367,1.0000},{0.1833,-1.0541,-0.1989,0.9943,0.1065,0.0055,-0.0288,0.3172,-0.9479,-0.1027,0.9424,0.3184,0.9323,0.9854},{0.1901,-1.0312,-0.1790,0.9941,0.1082,0.0051,-0.0323,0.3408,-0.9396,-0.1035,0.9339,0.3423,0.9137,0.9446},{0.1973,-0.9907,-0.1473,0.9938,0.1109,0.0041,-0.0388,0.3817,-0.9235,-0.1040,0.9176,0.3836,0.8811,0.8819},{0.1969,-0.9636,-0.1269,0.9936,0.1126,0.0009,-0.0466,0.4190,-0.9068,-0.1025,0.9010,0.4216,0.8531,0.8017},{0.1964,-0.9349,-0.1035,0.9935,0.1142,-0.0024,-0.0554,0.4634,-0.8844,-0.0999,0.8788,0.4667,0.8192,0.7085},{0.2000,-0.8853,-0.0649,0.9933,0.1156,-0.0024,-0.0628,0.5224,-0.8504,-0.0970,0.8448,0.5261,0.7698,0.6064},{0.2034,-0.8205,-0.0229,0.9932,0.1166,-0.0017,-0.0709,0.5922,-0.8027,-0.0926,0.7973,0.5964,0.7083,0.5000},{0.1857,-0.7419,0.0064,0.9932,0.1163,-0.0073,-0.0840,0.6710,-0.7367,-0.0808,0.7323,0.6762,0.6349,0.3936},{0.1691,-0.6548,0.0296,0.9933,0.1150,-0.0092,-0.0925,0.7467,-0.6587,-0.0689,0.6552,0.7523,0.5566,0.2915},{0.1711,-0.5742,0.0594,0.9938,0.1112,-0.0013,-0.0910,0.8067,-0.5839,-0.0639,0.5804,0.8118,0.4847,0.1983},{0.1719,-0.4974,0.0824,0.9945,0.1049,0.0073,-0.0869,0.8589,-0.5047,-0.0592,0.5013,0.8633,0.4136,0.1181},{0.1478,-0.4167,0.0850,0.9954,0.0931,0.0220,-0.0755,0.9055,-0.4177,-0.0588,0.4141,0.9083,0.3412,0.0554},{0.1634,-0.3793,0.0895,0.9955,0.0941,0.0151,-0.0810,0.9186,-0.3868,-0.0502,0.3838,0.9220,0.3156,0.0146},{0.1049,-0.2608,0.0751,0.9978,0.0654,0.0057,-0.0612,0.9590,-0.2769,-0.0236,0.2759,0.9609,0.2249,0.0000},{0.0487,-0.1613,0.0484,0.9992,0.0406,-0.0054,-0.0410,0.9842,-0.1720,-0.0017,0.1721,0.9851,0.1411,0.0000},{0.0686,-0.1358,0.0491,0.9976,0.0634,0.0283,-0.0593,0.9901,-0.1273,-0.0361,0.1254,0.9915,0.1126,0.0000},{0.0817,-0.1012,0.0675,0.9925,0.0980,0.0737,-0.0915,0.9920,-0.0869,-0.0816,0.0795,0.9935,0.0741,0.0000},{0.0647,-0.0532,0.0826,0.9891,0.1085,0.0999,-0.1039,0.9933,-0.0497,-0.1046,0.0388,0.9938,0.0333,0.0000},{0.0402,-0.0180,0.0838,0.9890,0.1041,0.1053,-0.1022,0.9945,-0.0234,-0.1072,0.0124,0.9942,0.0077,0.0000},{0.0244,-0.0044,0.0744,0.9915,0.0873,0.0968,-0.0867,0.9962,-0.0105,-0.0973,0.0020,0.9953,0.0000,0.0000},{0.0164,-0.0035,0.0578,0.9942,0.0787,0.0733,-0.0783,0.9969,-0.0079,-0.0737,0.0021,0.9973,0.0000,0.0000},{0.0116,-0.0029,0.0423,0.9957,0.0767,0.0523,-0.0766,0.9971,-0.0045,-0.0525,0.0005,0.9986,0.0000,0.0000},{0.0083,-0.0020,0.0289,0.9964,0.0766,0.0358,-0.0766,0.9971,-0.0009,-0.0358,-0.0018,0.9994,0.0000,0.0000},{0.0062,-0.0009,0.0215,0.9973,0.0682,0.0280,-0.0682,0.9977,0.0010,-0.0278,-0.0029,0.9996,0.0000,0.0000},{0.0057,-0.0006,0.0163,0.9979,0.0609,0.0219,-0.0610,0.9981,0.0030,-0.0217,-0.0043,0.9998,0.0000,0.0000},{0.0056,-0.0016,0.0134,0.9985,0.0520,0.0153,-0.0520,0.9986,0.0025,-0.0152,-0.0033,0.9999,0.0000,0.0000},{0.0054,-0.0026,0.0106,0.9991,0.0423,0.0088,-0.0424,0.9991,0.0016,-0.0088,-0.0019,1.0000,0.0000,0.0000},{0.0051,-0.0029,0.0081,0.9994,0.0341,0.0047,-0.0341,0.9994,0.0014,-0.0047,-0.0016,1.0000,0.0000,0.0000},{0.0046,-0.0028,0.0060,0.9996,0.0277,0.0019,-0.0277,0.9996,0.0012,-0.0019,-0.0013,1.0000,0.0000,0.0000},{0.0039,-0.0025,0.0038,0.9998,0.0222,-0.0005,-0.0222,0.9998,0.0012,0.0006,-0.0012,1.0000,0.0000,0.0000},{0.0031,-0.0022,0.0022,0.9998,0.0180,-0.0018,-0.0180,0.9998,0.0009,0.0019,-0.0008,1.0000,0.0000,0.0000},{0.0024,-0.0015,0.0014,0.9999,0.0135,-0.0015,-0.0135,0.9999,0.0010,0.0015,-0.0010,1.0000,0.0000,0.0000},{0.0019,-0.0008,0.0007,1.0000,0.0093,-0.0007,-0.0093,1.0000,0.0016,0.0007,-0.0016,1.0000,0.0000,0.0000},{0.0014,-0.0004,0.0001,1.0000,0.0061,-0.0005,-0.0061,1.0000,0.0016,0.0006,-0.0016,1.0000,0.0000,0.0000},{0.0012,-0.0004,0.0005,1.0000,0.0041,-0.0001,-0.0041,1.0000,0.0012,0.0001,-0.0012,1.0000,0.0000,0.0000},{0.0000,0.0000,-0.0000,1.0000,0.0000,-0.0000,-0.0000,1.0000,0.0000,-0.0000,0.0000,1.0000,0.0000,0.0000}}, Loop = {{0.2876,-1.2061,-0.3548,0.9952,0.0468,0.0860,0.0786,0.1415,-0.9868,-0.0584,0.9888,0.1371},{0.2741,-1.2131,-0.3505,0.9968,0.0355,0.0723,0.0667,0.1388,-0.9881,-0.0451,0.9897,0.1360},{0.2516,-1.2179,-0.3498,0.9986,0.0197,0.0500,0.0469,0.1341,-0.9899,-0.0262,0.9908,0.1330},{0.2469,-1.2235,-0.3534,0.9992,0.0052,0.0393,0.0382,0.1318,-0.9905,-0.0103,0.9913,0.1315},{0.2523,-1.2267,-0.3570,0.9993,-0.0094,0.0370,0.0379,0.1298,-0.9908,0.0046,0.9915,0.1301},{0.2648,-1.2284,-0.3579,0.9988,-0.0237,0.0422,0.0449,0.1280,-0.9908,0.0180,0.9915,0.1289},{0.2887,-1.2295,-0.3595,0.9977,-0.0386,0.0556,0.0600,0.1263,-0.9902,0.0312,0.9912,0.1283},{0.3153,-1.2291,-0.3618,0.9961,-0.0521,0.0711,0.0771,0.1243,-0.9892,0.0427,0.9909,0.1278},{0.3505,-1.2292,-0.3663,0.9937,-0.0646,0.0911,0.0985,0.1228,-0.9875,0.0526,0.9903,0.1284},{0.3623,-1.2272,-0.3808,0.9928,-0.0809,0.0887,0.0980,0.1186,-0.9881,0.0695,0.9896,0.1257},{0.3500,-1.2221,-0.4027,0.9928,-0.1007,0.0651,0.0764,0.1124,-0.9907,0.0925,0.9885,0.1193},{0.3262,-1.2135,-0.4246,0.9922,-0.1198,0.0339,0.0467,0.1064,-0.9932,0.1154,0.9871,0.1112},{0.3088,-1.2058,-0.4391,0.9912,-0.1319,0.0120,0.0257,0.1028,-0.9944,0.1299,0.9859,0.1053},{0.2897,-1.1996,-0.4470,0.9906,-0.1370,-0.0063,0.0076,0.1012,-0.9948,0.1369,0.9854,0.1013},{0.2732,-1.1974,-0.4415,0.9909,-0.1341,-0.0138,-0.0002,0.1012,-0.9949,0.1348,0.9858,0.1003},{0.2557,-1.1967,-0.4284,0.9917,-0.1273,-0.0167,-0.0036,0.1020,-0.9948,0.1283,0.9866,0.1007},{0.2371,-1.1973,-0.4097,0.9929,-0.1176,-0.0168,-0.0046,0.1032,-0.9947,0.1187,0.9877,0.1019},{0.2113,-1.1964,-0.3943,0.9937,-0.1090,-0.0247,-0.0133,0.1042,-0.9945,0.1109,0.9886,0.1021},{0.1950,-1.1988,-0.3764,0.9949,-0.0977,-0.0247,-0.0143,0.1061,-0.9943,0.0998,0.9895,0.1042},{0.1965,-1.2055,-0.3570,0.9965,-0.0830,-0.0111,-0.0020,0.1094,-0.9940,0.0837,0.9905,0.1088},{0.2088,-1.2124,-0.3413,0.9977,-0.0679,0.0079,0.0155,0.1133,-0.9934,0.0666,0.9912,0.1141},{0.2187,-1.2141,-0.3366,0.9982,-0.0570,0.0193,0.0258,0.1158,-0.9929,0.0544,0.9916,0.1170},{0.2355,-1.2130,-0.3413,0.9984,-0.0475,0.0311,0.0365,0.1179,-0.9924,0.0435,0.9919,0.1194},{0.2686,-1.2120,-0.3529,0.9980,-0.0368,0.0517,0.0558,0.1213,-0.9910,0.0302,0.9919,0.1231},{0.3050,-1.2101,-0.3703,0.9971,-0.0269,0.0717,0.0746,0.1251,-0.9893,0.0176,0.9918,0.1268},{0.3486,-1.2101,-0.3815,0.9948,-0.0136,0.1007,0.1016,0.1317,-0.9861,0.0002,0.9912,0.1324},{0.3850,-1.2081,-0.3850,0.9916,0.0012,0.1296,0.1282,0.1389,-0.9820,-0.0192,0.9903,0.1376},{0.4045,-1.2045,-0.3832,0.9886,0.0149,0.1496,0.1459,0.1448,-0.9786,-0.0363,0.9893,0.1410},{0.3997,-1.1993,-0.3766,0.9876,0.0259,0.1547,0.1494,0.1470,-0.9778,-0.0481,0.9888,0.1413},{0.3686,-1.1899,-0.3660,0.9890,0.0339,0.1438,0.1376,0.1440,-0.9800,-0.0539,0.9890,0.1378},{0.3328,-1.1796,-0.3537,0.9906,0.0420,0.1298,0.1228,0.1403,-0.9825,-0.0595,0.9892,0.1338},{0.3105,-1.1734,-0.3422,0.9911,0.0509,0.1233,0.1152,0.1392,-0.9835,-0.0672,0.9890,0.1321},{0.2988,-1.1725,-0.3370,0.9911,0.0590,0.1193,0.1101,0.1401,-0.9840,-0.0748,0.9884,0.1324},{0.2964,-1.1758,-0.3394,0.9910,0.0658,0.1167,0.1065,0.1423,-0.9841,-0.0814,0.9876,0.1340},{0.2952,-1.1809,-0.3432,0.9911,0.0697,0.1130,0.1021,0.1441,-0.9843,-0.0849,0.9871,0.1357},{0.2846,-1.1848,-0.3442,0.9924,0.0676,0.1024,0.0919,0.1427,-0.9855,-0.0812,0.9875,0.1354},{0.2691,-1.1869,-0.3448,0.9942,0.0615,0.0877,0.0785,0.1394,-0.9871,-0.0729,0.9883,0.1338},{0.2733,-1.1949,-0.3480,0.9949,0.0552,0.0848,0.0764,0.1398,-0.9872,-0.0664,0.9886,0.1349}}, Shot = {{0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000},{0.0326,0.0012,0.0476,0.9973,-0.0299,0.0674,0.0279,0.9992,0.0302,-0.0683,-0.0283,0.9973},{0.0615,0.0045,0.0712,0.9937,-0.0400,0.1046,0.0348,0.9981,0.0515,-0.1065,-0.0475,0.9932},{0.0503,0.0039,0.0562,0.9959,-0.0314,0.0848,0.0273,0.9984,0.0495,-0.0862,-0.0470,0.9952},{0.0365,0.0022,0.0384,0.9981,-0.0203,0.0588,0.0179,0.9990,0.0413,-0.0596,-0.0402,0.9974},{0.0276,-0.0012,0.0249,0.9994,-0.0060,0.0343,0.0049,0.9995,0.0308,-0.0344,-0.0306,0.9989},{0.0193,-0.0049,0.0136,0.9999,0.0080,0.0104,-0.0082,0.9998,0.0176,-0.0102,-0.0177,0.9998},{0.0130,-0.0042,0.0086,1.0000,0.0059,0.0038,-0.0059,0.9999,0.0111,-0.0037,-0.0111,0.9999},{0.0083,-0.0025,0.0057,1.0000,0.0003,0.0028,-0.0003,1.0000,0.0076,-0.0028,-0.0076,1.0000},{0.0048,-0.0023,0.0040,1.0000,-0.0019,0.0004,0.0019,1.0000,0.0027,-0.0004,-0.0027,1.0000},{0.0006,-0.0013,-0.0040,0.9999,0.0074,-0.0083,-0.0074,1.0000,-0.0004,0.0083,0.0005,1.0000},{-0.0044,0.0004,-0.0114,0.9998,0.0144,-0.0149,-0.0145,0.9999,-0.0049,0.0148,0.0051,0.9999},{-0.0076,-0.0009,-0.0068,0.9998,0.0128,-0.0137,-0.0130,0.9998,-0.0138,0.0135,0.0140,0.9998},{-0.0082,-0.0019,-0.0022,0.9999,0.0093,-0.0104,-0.0095,0.9998,-0.0174,0.0103,0.0175,0.9998},{-0.0096,-0.0013,-0.0033,0.9999,0.0065,-0.0106,-0.0067,0.9998,-0.0187,0.0104,0.0188,0.9998},{-0.0096,-0.0015,-0.0069,0.9998,0.0105,-0.0162,-0.0108,0.9998,-0.0187,0.0160,0.0189,0.9997},{-0.0089,-0.0013,-0.0083,0.9998,0.0105,-0.0171,-0.0108,0.9998,-0.0166,0.0169,0.0168,0.9997},{-0.0082,0.0007,-0.0104,0.9999,0.0065,-0.0138,-0.0066,0.9999,-0.0115,0.0138,0.0116,0.9998},{-0.0066,0.0022,-0.0089,1.0000,-0.0031,-0.0069,0.0031,1.0000,-0.0058,0.0069,0.0057,1.0000},{-0.0053,0.0023,-0.0041,1.0000,-0.0094,-0.0000,0.0094,0.9999,-0.0040,0.0001,0.0040,1.0000},{-0.0039,0.0003,0.0026,0.9999,-0.0129,0.0034,0.0129,0.9999,-0.0066,-0.0033,0.0066,1.0000},{-0.0030,0.0009,0.0007,0.9999,-0.0111,0.0026,0.0111,0.9999,-0.0036,-0.0026,0.0036,1.0000},{-0.0016,0.0016,-0.0001,0.9999,-0.0112,0.0038,0.0112,0.9999,0.0003,-0.0038,-0.0003,1.0000},{-0.0003,0.0020,0.0013,0.9999,-0.0133,0.0071,0.0133,0.9999,0.0032,-0.0071,-0.0031,1.0000},{0.0005,0.0028,0.0013,0.9999,-0.0145,0.0092,0.0144,0.9999,0.0061,-0.0093,-0.0060,0.9999},{0.0016,0.0022,0.0030,0.9998,-0.0150,0.0101,0.0149,0.9999,0.0064,-0.0102,-0.0062,0.9999},{0.0024,0.0005,0.0060,0.9998,-0.0147,0.0094,0.0147,0.9999,0.0035,-0.0095,-0.0034,0.9999},{0.0021,0.0001,0.0053,0.9999,-0.0143,0.0074,0.0143,0.9999,0.0024,-0.0074,-0.0023,1.0000},{0.0022,0.0004,0.0037,0.9999,-0.0109,0.0061,0.0109,0.9999,0.0035,-0.0062,-0.0035,1.0000},{0.0009,-0.0001,0.0032,1.0000,-0.0074,0.0041,0.0074,1.0000,0.0007,-0.0041,-0.0006,1.0000},{0.0004,-0.0001,0.0019,1.0000,-0.0039,0.0023,0.0039,1.0000,0.0001,-0.0023,-0.0001,1.0000},{0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000}} }
for _, k in ipairs({ "Enter", "Exit", "Loop", "Shot" }) do
	for i, r in ipairs(ANIM[k]) do
		ANIM[k][i] = { cf = CFrame.new(r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], r[10], r[11], r[12]), w = r[13] or 0, a = r[14] or 0 }
	end
end
local LDOWN = CFrame.new(-2.4930, -2.8868, -1.7433, 0.7071, 0.6645, 0.2418, -0.7071, 0.6645, 0.2418, 0, -0.3420, 0.9397)
local FADE = 0.1

local function sampleAnim(tab, f)
	local n = #tab
	local i = math.clamp(math.floor(f), 0, n - 1)
	local j = math.min(i + 1, n - 1)
	local t = math.clamp(f - i, 0, 1)
	local A, B = tab[i + 1], tab[j + 1]
	return A.cf:Lerp(B.cf, t), A.w + (B.w - A.w) * t, A.a + (B.a - A.a) * t
end

local function sampleLoop(f)
	local n = #ANIM.Loop
	f = f % n
	local i = math.floor(f)
	return ANIM.Loop[i + 1].cf:Lerp(ANIM.Loop[(i + 1) % n + 1].cf, f - i)
end

local function shotCF(f)
	local n = #ANIM.Shot
	if f >= n - 1.5 then return nil end
	local x = f < 0.5 and f * 2 or f + 0.5
	local i = math.floor(x)
	return ANIM.Shot[i + 1].cf:Lerp(ANIM.Shot[i + 2].cf, x - i)
end

local function progressIndex(tab, w, descending)
	for i, r in ipairs(tab) do
		if (descending and r.w <= w) or (not descending and r.w >= w) then return i - 1 end
	end
	return #tab - 1
end

local function setMode(mode, t)
	local mv = S.mv
	mv.from, mv.fromArm, mv.fade = mv.cur, mv.curArm, 0
	mv.mode, mv.t = mode, t
end
local function spring(sp, k, dt)
	local c = 2 * math.sqrt(k)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * c) * h
		sp.p += sp.v * h
	end
end

local function loadClip(kfs)
	local clip = { length = 0, tracks = {}, markers = {} }
	local frames = kfs:GetKeyframes()
	table.sort(frames, function(a, b) return a.Time < b.Time end)
	for _, kf in ipairs(frames) do
		clip.length = math.max(clip.length, kf.Time)
		for _, pose in ipairs(kf:GetDescendants()) do
			if pose:IsA("Pose") and motors[pose.Name] then
				local tr = clip.tracks[pose.Name] or {}
				clip.tracks[pose.Name] = tr
				table.insert(tr, { t = kf.Time, cf = pose.CFrame, style = pose.EasingStyle, dir = pose.EasingDirection })
			end
		end
		for _, m in ipairs(kf:GetMarkers()) do
			table.insert(clip.markers, { t = kf.Time, name = m.Name })
		end
	end
	return clip
end
local function alpha(a, style, dir)
	if style == Enum.PoseEasingStyle.Constant then return 0 end
	if style == Enum.PoseEasingStyle.Linear then return a end
	local es = Enum.EasingStyle.Cubic
	if style == Enum.PoseEasingStyle.Elastic then es = Enum.EasingStyle.Elastic elseif style == Enum.PoseEasingStyle.Bounce then es = Enum.EasingStyle.Bounce end
	return TweenService:GetValue(a, es, Enum.EasingDirection[dir.Name])
end
local function sampleTrack(tr, t)
	if t <= tr[1].t then return tr[1].cf end
	for i = 1, #tr - 1 do
		local a, b = tr[i], tr[i + 1]
		if t <= b.t then
			return a.cf:Lerp(b.cf, alpha((t - a.t) / (b.t - a.t), a.style, a.dir))
		end
	end
	return tr[#tr].cf
end
local CLIPS = {}
if saves then
	for _, k in ipairs(saves:GetChildren()) do
		if k:IsA("KeyframeSequence") then CLIPS[k.Name] = loadClip(k) end
	end
end
local JOLT = { MagOut = 0.35, MagIn = 0.8, BoltPull = 0.3, BoltRelease = 1.0 }

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped then return end
	S.clip = S.ammo <= 0 and CLIPS.ReloadEmpty or CLIPS.ReloadTactical
	if not S.clip then return end
	S.reloading = true
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
	refreshAmmo()
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
if touch then
	local function btn(name, text, pos, size)
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = pos
		b.Size = UDim2.fromOffset(size, size)
		b.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
		b.BackgroundTransparency = 0.45
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 16
		b.TextColor3 = Color3.fromRGB(237, 232, 220)
		b.AutoButtonColor = false
		b.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(237, 232, 220)
		s.Transparency = 0.7
		s.Thickness = 1.5
		s.Parent = b
		return b
	end
	for _, b in ipairs({ btn("Fire", "FIRE", UDim2.new(1, -110, 1, -150), 84), btn("Fire2", "FIRE", UDim2.new(0, 110, 0.5, -10), 70) }) do
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then S.firing = true end
		end)
		b.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then S.firing = false end
		end)
	end
	btn("Reload", "R", UDim2.new(1, -60, 1, -250), 52).Activated:Connect(reload)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function tracer(from, to)
	local dist = (to - from).Magnitude
	if dist < 3 then return end
	local len = math.min(3, dist * 0.4)
	local t = Instance.new("Part")
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.CanTouch = false
	t.CastShadow = false
	t.Material = Enum.Material.Neon
	t.Color = Color3.fromRGB(255, 205, 140)
	t.Size = Vector3.new(0.035, 0.035, len)
	t.Transparency = 0.05
	local dir = (to - from).Unit
	t.CFrame = CFrame.lookAt(from + dir * len / 2, to)
	t.Parent = workspace
	local time = dist / CFG.TracerSpeed
	TweenService:Create(t, TweenInfo.new(time, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to - dir * len / 2, to + dir) }):Play()
	task.delay(time, function()
		TweenService:Create(t, TweenInfo.new(0.05), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(t, time + 0.1)
end

local function impact(pos, normal)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Size = Vector3.new(0.15, 0.15, 0.02)
	p.Color = Color3.fromRGB(30, 28, 26)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.lookAt(pos + normal * 0.01, pos + normal)
	p.Parent = workspace
	Debris:AddItem(p, 6)
end

local function muzzleFlash()
	core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	local s = 0.32 + math.random() * 0.22
	core.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s * 1.15) })
	core:Emit(1)
	if math.random() < 0.6 then
		core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
		core.Size = NumberSequence.new(s * (0.55 + math.random() * 0.3))
		core:Emit(1)
	end
	local g = 0.7 + math.random() * 0.3
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, g), NumberSequenceKeypoint.new(1, g * 1.3) })
	glow:Emit(1)
	sparks:Emit(math.random(0, 4))
	side.Texture = CFG.FlashSide[math.random(1, #CFG.FlashSide)]
	local w = 0.14 + math.random() * 0.1
	side.Width0 = w
	side.Width1 = w * (0.4 + math.random() * 0.4)
	muzzleTip.Position = Vector3.new(0, 0, -(0.3 + math.random() * 0.25))
	side.Enabled = math.random() > 0.15
	light.Brightness = 2 + math.random() * 1.5
	smoke:Emit(math.random(1, 2))
	task.delay(1 / 40, function()
		side.Enabled = false
		light.Brightness = 0
	end)
end

local function scheduleTail()
	S.tailToken += 1
	local my = S.tailToken
	task.delay(60 / CFG.RPM + 0.03, function()
		if my == S.tailToken and not S.firing then
			play("Tail", 0.97 + math.random() * 0.06)
		end
	end)
end

local function shoot()
	S.ammo -= 1
	S.lastShot = os.clock()
	refreshAmmo()
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local spread = math.rad(CFG.Spread)
	local cf = camera.CFrame * CFrame.Angles((math.random() - 0.5) * spread, (math.random() - 0.5) * spread, 0)
	local dir = cf.LookVector * CFG.Range
	local hit = workspace:Raycast(cf.Position, dir, params)
	local endPos = hit and hit.Position or (cf.Position + dir)
	tracer(muzzle.WorldPosition, endPos)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			remote:FireServer("hit", model, hit.Instance.Name == "Head", cf.Position, endPos)
		else
			impact(hit.Position, hit.Normal)
		end
	end
	play("Shot", 0.96 + math.random() * 0.08)
	muzzleFlash()
	table.insert(S.shots, S.lastShot)
	S.cam.v += Vector3.new(math.rad(22), math.rad((math.random() - 0.5) * 12), 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.3), math.rad((math.random() - 0.5) * 0.25), 0)
	scheduleTail()
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not S.equipped then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not gp then S.firing = true end
	if i.KeyCode == Enum.KeyCode.R and not gp then reload() end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then S.firing = false end
end)

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped then return end
	camera.CFrame = camera.CFrame * S.shake:Inverse()
	local now = os.clock()
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.lag.p += Vector3.new(d.Y * 0.35, -d.X * 0.35, 0)
		S.lag.p = Vector3.new(math.clamp(S.lag.p.X, -LAG_MAX, LAG_MAX), math.clamp(S.lag.p.Y, -LAG_MAX, LAG_MAX), 0)
	end
	if S.firing and not S.reloading and S.ammo > 0 and now - S.lastShot >= 60 / CFG.RPM then
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		reload()
	end
	S.lastLook = camera.CFrame.LookVector
	spring(S.rp, 420, dt)
	spring(S.rr, 330, dt)
	spring(S.cam, 220, dt)
	spring(S.lag, 90, dt)
	local pose = nil
	if S.reloading then
		local t = now - S.reloadStart
		local clip = S.clip
		for i, m in ipairs(clip.markers) do
			if t >= m.t and not S.played[i] then
				S.played[i] = true
				if m.name == "Refill" then
					local take = math.min(CFG.Mag - S.ammo, S.reserve)
					S.ammo += take
					S.reserve -= take
				else
					play(m.name, 0.97 + math.random() * 0.06)
				end
				local e = JOLT[m.name] or 0
				if e > 0 then
					S.rp.v += Vector3.new(0, 0.2 * e, 1.0 * e)
					S.rr.v += Vector3.new(math.rad(50 * e), math.rad((math.random() - 0.5) * 20 * e), math.rad((math.random() - 0.5) * 30 * e))
					S.cam.v += Vector3.new(math.rad(6 * e), 0, 0)
				end
			end
		end
		if t >= clip.length then
			S.reloading = false
			refreshAmmo()
		else
			pose = {}
			for name, tr in pairs(clip.tracks) do pose[name] = sampleTrack(tr, t) end
		end
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local want = hum ~= nil and hum.MoveDirection.Magnitude > 0.1 and not S.reloading and not S.firing and now - S.lastShot > 0.3
	local mv = S.mv
	mv.t += dt
	local f = mv.t * 60
	if mv.mode == "enter" then
		if not want then
			local _, w = sampleAnim(ANIM.Enter, f)
			setMode(S.firing and "hold" or "exit", progressIndex(ANIM.Exit, w, true) / 60)
		elseif f >= #ANIM.Enter - 1 then
			setMode("loop", (f - (#ANIM.Enter - 1)) / 60)
		end
	elseif mv.mode == "loop" then
		if not want then setMode(S.firing and "hold" or "exit", 0) end
	elseif mv.mode == "exit" then
		if S.firing then
			setMode("hold", 0)
		elseif want then
			local _, w = sampleAnim(ANIM.Exit, f)
			setMode("enter", progressIndex(ANIM.Enter, w, false) / 60)
		elseif f >= #ANIM.Exit - 1 then
			setMode("hold", 0)
		end
	elseif want then
		setMode("enter", 0)
	end
	f = mv.t * 60
	local W, arm = CFrame.new(), 0
	if mv.mode == "enter" then
		W, _, arm = sampleAnim(ANIM.Enter, f)
	elseif mv.mode == "exit" then
		W, _, arm = sampleAnim(ANIM.Exit, f)
	elseif mv.mode == "loop" then
		W, arm = sampleLoop(f), 1
	end
	if mv.fade < 1 then
		mv.fade = math.min(1, mv.fade + dt / FADE)
		local a = mv.fade * mv.fade * (3 - 2 * mv.fade)
		W = mv.from:Lerp(W, a)
		arm = mv.fromArm + (arm - mv.fromArm) * a
	end
	mv.cur, mv.curArm = W, arm
	local K = CFrame.new()
	for i = #S.shots, 1, -1 do
		local c = shotCF((now - S.shots[i]) * 60)
		if c then K = c * K else table.remove(S.shots, i) end
	end
	root.CFrame = camera.CFrame * K * W * CFrame.Angles(S.lag.p.X, S.lag.p.Y, 0) * PIVOT * CFrame.Angles(S.rr.p.X, S.rr.p.Y, S.rr.p.Z) * PIVOT:Inverse() * CFrame.new(S.rp.p)
	for name, m in pairs(motors) do
		m.Transform = pose and pose[name] or REST
	end
	if arm > 0.001 then
		local gunCF = root.CFrame * motors.Gun.C0 * (pose and pose.Gun or REST)
		local base = gunCF * motors.LeftArm.C0
		local target = (base * (pose and pose.LeftArm or REST)):Lerp(camera.CFrame * LDOWN, arm)
		motors.LeftArm.Transform = base:Inverse() * target
	end
	S.shake = CFrame.Angles(S.cam.p.X, S.cam.p.Y, 0)
	camera.CFrame = camera.CFrame * S.shake
	camera.FieldOfView = CFG.Fov
end)

local function equip(on)
	S.equipped = on
	gui.Enabled = on
	vm.Parent = on and camera or nil
	if not on then
		S.firing = false
		S.reloading = false
		for _, m in pairs(motors) do m.Transform = REST end
		camera.CFrame = camera.CFrame * S.shake:Inverse()
		S.shake = CFrame.new()
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "AKM" then
		tool.Equipped:Connect(function() equip(true) end)
		tool.Unequipped:Connect(function() equip(false) end)
	end
end
local function hookChar(char)
	S.ammo, S.reserve, S.reloading = CFG.Mag, CFG.Reserve, false
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild("AKM") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
player.CameraMode = Enum.CameraMode.LockFirstPerson
