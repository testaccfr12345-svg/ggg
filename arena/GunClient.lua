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

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, lag = { p = Vector3.zero, v = Vector3.zero }, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, shotsInBurst = 0, reloadStart = 0, lastLook = nil, shake = CFrame.new(), tailToken = 0, played = {}, shots = {}, mv = { mode = "hold", t = 0, cur = nil, curArm = 0, off = nil, offArm = 0, blend = 0.22, fade = 1, on = 0, idle = 0 } }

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

local HOLD = CFrame.new(-0.2598,0.2565,-0.1546,0.9796,0.1405,-0.1436,-0.1337,0.9894,0.0561,0.1499,-0.0357,0.9880)
local ANIM = { Enter = {{-0.2598,0.2565,-0.1546,0.9796,0.1405,-0.1436,-0.1337,0.9894,0.0561,0.1499,-0.0357,0.9880,0.0000,0.0000},{-0.2682,0.2592,-0.1395,0.9840,0.1356,-0.1158,-0.1286,0.9895,0.0661,0.1236,-0.0501,0.9911,0.0000,0.0000},{-0.2740,0.2617,-0.1264,0.9866,0.1331,-0.0948,-0.1262,0.9892,0.0746,0.1037,-0.0616,0.9927,0.0000,0.0000},{-0.2804,0.2647,-0.1092,0.9888,0.1314,-0.0702,-0.1253,0.9885,0.0852,0.0805,-0.0755,0.9939,0.0000,0.0000},{-0.2867,0.2678,-0.0869,0.9904,0.1311,-0.0431,-0.1264,0.9872,0.0973,0.0554,-0.0910,0.9943,0.0000,0.0000},{-0.2927,0.2710,-0.0596,0.9911,0.1327,-0.0143,-0.1303,0.9853,0.1108,0.0288,-0.1080,0.9937,0.0000,0.0000},{-0.2981,0.2757,-0.0307,0.9906,0.1359,0.0148,-0.1367,0.9825,0.1264,0.0026,-0.1272,0.9919,0.0000,0.0000},{-0.3028,0.2849,-0.0074,0.9893,0.1401,0.0414,-0.1447,0.9787,0.1454,-0.0202,-0.1498,0.9885,0.0000,0.0000},{-0.3073,0.3004,0.0040,0.9876,0.1437,0.0631,-0.1525,0.9738,0.1686,-0.0372,-0.1761,0.9837,0.0000,0.0000},{-0.3114,0.3176,0.0034,0.9864,0.1435,0.0802,-0.1565,0.9689,0.1917,-0.0502,-0.2016,0.9782,0.0000,0.0000},{-0.3130,0.3189,-0.0013,0.9866,0.1310,0.0970,-0.1483,0.9684,0.2005,-0.0677,-0.2122,0.9749,0.0000,0.0000},{-0.3068,0.2774,0.0026,0.9882,0.0957,0.1198,-0.1156,0.9782,0.1725,-0.1006,-0.1843,0.9777,0.0000,0.0000},{-0.2856,0.1746,0.0251,0.9874,0.0396,0.1529,-0.0541,0.9943,0.0915,-0.1484,-0.0986,0.9840,0.0000,0.0000},{-0.2463,0.0173,0.0627,0.9812,-0.0157,0.1922,0.0237,0.9990,-0.0391,-0.1913,0.0429,0.9806,0.0977,0.1562},{-0.1943,-0.1696,0.0953,0.9735,-0.0506,0.2231,0.0966,0.9749,-0.2004,-0.2074,0.2167,0.9540,0.2139,0.5000},{-0.1365,-0.3648,0.0977,0.9703,-0.0629,0.2336,0.1490,0.9161,-0.3723,-0.1906,0.3960,0.8982,0.3681,0.8438},{-0.0750,-0.5600,0.0586,0.9732,-0.0572,0.2226,0.1718,0.8245,-0.5391,-0.1527,0.5629,0.8123,0.5106,1.0000},{-0.0087,-0.7527,-0.0141,0.9792,-0.0379,0.1994,0.1671,0.7083,-0.6858,-0.1152,0.7049,0.6999,0.6107,1.0000},{0.0551,-0.9218,-0.0974,0.9846,-0.0129,0.1744,0.1484,0.5892,-0.7943,-0.0925,0.8079,0.5820,0.8541,1.0000},{0.1013,-1.0322,-0.1596,0.9885,0.0091,0.1511,0.1264,0.4998,-0.8569,-0.0833,0.8661,0.4929,0.8959,1.0000},{0.1265,-1.0754,-0.1844,0.9912,0.0249,0.1302,0.1047,0.4550,-0.8843,-0.0813,0.8901,0.4484,0.9102,1.0000},{0.1459,-1.0780,-0.1826,0.9926,0.0371,0.1155,0.0875,0.4398,-0.8938,-0.0839,0.8973,0.4333,0.8904,1.0000},{0.1779,-1.0743,-0.1771,0.9925,0.0492,0.1117,0.0801,0.4278,-0.9003,-0.0921,0.9025,0.4207,0.8707,1.0000},{0.2312,-1.0869,-0.1848,0.9908,0.0623,0.1203,0.0856,0.4007,-0.9122,-0.1050,0.9141,0.3917,0.8969,1.0000},{0.2974,-1.1210,-0.2085,0.9881,0.0729,0.1353,0.1009,0.3565,-0.9288,-0.1160,0.9314,0.3449,0.9422,1.0000},{0.3532,-1.1686,-0.2401,0.9867,0.0739,0.1449,0.1162,0.3033,-0.9458,-0.1138,0.9500,0.2906,0.9700,1.0000},{0.3759,-1.2151,-0.2697,0.9884,0.0600,0.1393,0.1202,0.2492,-0.9610,-0.0924,0.9666,0.2391,0.9841,1.0000},{0.3628,-1.2454,-0.2919,0.9921,0.0341,0.1206,0.1115,0.2008,-0.9733,-0.0574,0.9790,0.1955,0.9952,1.0000},{0.3345,-1.2544,-0.3042,0.9948,0.0064,0.1020,0.0995,0.1651,-0.9812,-0.0231,0.9863,0.1636,1.0000,1.0000},{0.3147,-1.2510,-0.3066,0.9955,-0.0136,0.0941,0.0951,0.1448,-0.9849,-0.0002,0.9894,0.1455,1.0000,1.0000},{0.3091,-1.2461,-0.3032,0.9951,-0.0243,0.0956,0.0980,0.1364,-0.9858,0.0109,0.9904,0.1381,1.0000,1.0000},{0.3055,-1.2435,-0.2993,0.9949,-0.0295,0.0962,0.0993,0.1333,-0.9861,0.0162,0.9906,0.1356,1.0000,1.0000},{0.2895,-1.2413,-0.2975,0.9957,-0.0331,0.0861,0.0897,0.1308,-0.9873,0.0214,0.9909,0.1332,1.0000,1.0000},{0.2588,-1.2376,-0.2983,0.9972,-0.0365,0.0645,0.0687,0.1275,-0.9895,0.0279,0.9912,0.1296,1.0000,1.0000},{0.2250,-1.2332,-0.3005,0.9985,-0.0388,0.0399,0.0445,0.1243,-0.9912,0.0334,0.9915,0.1259,1.0000,1.0000},{0.2020,-1.2303,-0.3039,0.9990,-0.0381,0.0221,0.0267,0.1228,-0.9921,0.0351,0.9917,0.1237,1.0000,1.0000},{0.1971,-1.2302,-0.3093,0.9993,-0.0342,0.0161,0.0202,0.1234,-0.9921,0.0319,0.9918,0.1240,1.0000,1.0000},{0.2111,-1.2327,-0.3177,0.9994,-0.0273,0.0221,0.0254,0.1261,-0.9917,0.0243,0.9916,0.1267,1.0000,1.0000},{0.2418,-1.2371,-0.3293,0.9991,-0.0182,0.0386,0.0406,0.1306,-0.9906,0.0130,0.9913,0.1312,1.0000,1.0000},{0.2829,-1.2419,-0.3422,0.9980,-0.0078,0.0621,0.0625,0.1366,-0.9886,-0.0008,0.9906,0.1369,1.0000,1.0000},{0.3247,-1.2455,-0.3531,0.9961,0.0030,0.0876,0.0863,0.1433,-0.9859,-0.0155,0.9897,0.1425,1.0000,1.0000},{0.3589,-1.2464,-0.3596,0.9937,0.0138,0.1109,0.1077,0.1495,-0.9829,-0.0302,0.9887,0.1471,1.0000,1.0000},{0.3806,-1.2439,-0.3613,0.9913,0.0250,0.1292,0.1239,0.1545,-0.9802,-0.0444,0.9877,0.1501,1.0000,1.0000},{0.3850,-1.2374,-0.3589,0.9896,0.0362,0.1390,0.1317,0.1571,-0.9788,-0.0573,0.9869,0.1507,1.0000,1.0000},{0.3690,-1.2275,-0.3532,0.9895,0.0463,0.1369,0.1282,0.1563,-0.9794,-0.0667,0.9866,0.1487,1.0000,1.0000},{0.3363,-1.2159,-0.3448,0.9908,0.0546,0.1241,0.1145,0.1524,-0.9817,-0.0725,0.9868,0.1448,1.0000,1.0000},{0.2988,-1.2057,-0.3352,0.9923,0.0618,0.1069,0.0968,0.1478,-0.9843,-0.0767,0.9871,0.1407,1.0000,1.0000},{0.2679,-1.1992,-0.3272,0.9934,0.0687,0.0918,0.0811,0.1445,-0.9862,-0.0810,0.9871,0.1380,1.0000,1.0000},{0.2488,-1.1973,-0.3232,0.9939,0.0745,0.0814,0.0701,0.1432,-0.9872,-0.0852,0.9869,0.1371,1.0000,1.0000},{0.2418,-1.1998,-0.3238,0.9941,0.0783,0.0758,0.0640,0.1437,-0.9876,-0.0882,0.9865,0.1378,1.0000,1.0000},{0.2440,-1.2056,-0.3272,0.9941,0.0794,0.0740,0.0619,0.1452,-0.9875,-0.0891,0.9862,0.1395,1.0000,1.0000},{0.2502,-1.2129,-0.3317,0.9942,0.0777,0.0737,0.0617,0.1469,-0.9872,-0.0876,0.9861,0.1413,1.0000,1.0000},{0.2559,-1.2198,-0.3356,0.9946,0.0744,0.0729,0.0613,0.1481,-0.9871,-0.0842,0.9862,0.1427,1.0000,1.0000},{0.2617,-1.2292,-0.3399,0.9952,0.0677,0.0701,0.0594,0.1489,-0.9871,-0.0772,0.9865,0.1442,1.0000,1.0000}}, Exit = {{0.1004,-1.2028,-0.2966,0.9986,0.0405,-0.0328,-0.0376,0.1241,-0.9916,-0.0361,0.9914,0.1254,1.0000,1.0000},{0.1349,-1.2111,-0.3034,0.9980,0.0629,-0.0113,-0.0199,0.1374,-0.9903,-0.0608,0.9885,0.1384,1.0000,1.0000},{0.1625,-1.2070,-0.3001,0.9970,0.0772,0.0060,-0.0061,0.1548,-0.9879,-0.0772,0.9849,0.1548,1.0000,1.0000},{0.1932,-1.1901,-0.2859,0.9956,0.0905,0.0247,0.0076,0.1850,-0.9827,-0.0935,0.9786,0.1835,0.9944,1.0000},{0.2144,-1.1584,-0.2614,0.9943,0.0996,0.0370,0.0136,0.2259,-0.9741,-0.1053,0.9691,0.2233,0.9789,1.0000},{0.2140,-1.1158,-0.2341,0.9940,0.1033,0.0354,0.0064,0.2683,-0.9633,-0.1091,0.9578,0.2661,0.9606,1.0000},{0.1943,-1.0713,-0.2108,0.9944,0.1034,0.0214,-0.0112,0.3042,-0.9525,-0.1050,0.9470,0.3036,0.9449,1.0000},{0.1704,-1.0313,-0.1914,0.9947,0.1024,0.0045,-0.0301,0.3338,-0.9422,-0.0980,0.9371,0.3351,0.9373,0.9854},{0.1537,-0.9952,-0.1723,0.9947,0.1021,-0.0077,-0.0445,0.3635,-0.9305,-0.0922,0.9260,0.3661,0.9198,0.9446},{0.1436,-0.9589,-0.1515,0.9946,0.1026,-0.0154,-0.0553,0.3982,-0.9156,-0.0878,0.9115,0.4017,0.8904,0.8819},{0.1344,-0.9193,-0.1288,0.9944,0.1037,-0.0217,-0.0654,0.4397,-0.8958,-0.0834,0.8921,0.4440,0.8641,0.8017},{0.1226,-0.8719,-0.1032,0.9940,0.1054,-0.0285,-0.0768,0.4894,-0.8687,-0.0776,0.8657,0.4946,0.8322,0.7085},{0.1056,-0.8107,-0.0740,0.9935,0.1079,-0.0366,-0.0902,0.5488,-0.8311,-0.0695,0.8290,0.5549,0.7864,0.6064},{0.0811,-0.7325,-0.0439,0.9926,0.1117,-0.0470,-0.1063,0.6168,-0.7799,-0.0581,0.7792,0.6241,0.7278,0.5000},{0.0502,-0.6395,-0.0173,0.9914,0.1172,-0.0589,-0.1239,0.6886,-0.7144,-0.0432,0.7156,0.6972,0.6513,0.3936},{0.0181,-0.5385,0.0034,0.9898,0.1240,-0.0699,-0.1399,0.7572,-0.6380,-0.0262,0.6413,0.7669,0.5690,0.2915},{-0.0110,-0.4369,0.0172,0.9884,0.1308,-0.0777,-0.1519,0.8171,-0.5561,-0.0092,0.5615,0.8274,0.4987,0.1983},{-0.0374,-0.3392,0.0230,0.9871,0.1368,-0.0830,-0.1598,0.8658,-0.4741,0.0070,0.4813,0.8765,0.4288,0.1181},{-0.0639,-0.2461,0.0197,0.9860,0.1412,-0.0888,-0.1650,0.9038,-0.3948,0.0245,0.4039,0.9145,0.3520,0.0554},{-0.0944,-0.1536,0.0065,0.9847,0.1444,-0.0975,-0.1682,0.9339,-0.3156,0.0455,0.3272,0.9439,0.3273,0.0146},{-0.1299,-0.0586,-0.0156,0.9830,0.1490,-0.1072,-0.1705,0.9578,-0.2313,0.0682,0.2457,0.9670,0.2439,0.0000},{-0.1637,0.0329,-0.0416,0.9808,0.1602,-0.1116,-0.1754,0.9739,-0.1439,0.0857,0.1607,0.9833,0.1587,0.0000},{-0.1879,0.1118,-0.0642,0.9780,0.1797,-0.1057,-0.1869,0.9804,-0.0622,0.0924,0.0806,0.9925,0.1144,0.0000},{-0.2034,0.1753,-0.0801,0.9750,0.2025,-0.0913,-0.2028,0.9792,0.0060,0.0906,0.0126,0.9958,0.0688,0.0000},{-0.2154,0.2225,-0.0913,0.9726,0.2196,-0.0761,-0.2157,0.9749,0.0558,0.0864,-0.0378,0.9955,0.0292,0.0000},{-0.2262,0.2529,-0.1003,0.9716,0.2267,-0.0673,-0.2208,0.9716,0.0852,0.0847,-0.0679,0.9941,0.0065,0.0000},{-0.2344,0.2682,-0.1089,0.9717,0.2261,-0.0677,-0.2191,0.9708,0.0975,0.0878,-0.0799,0.9929,0.0000,0.0000},{-0.2388,0.2736,-0.1182,0.9719,0.2229,-0.0754,-0.2150,0.9715,0.1000,0.0956,-0.0809,0.9921,0.0000,0.0000},{-0.2404,0.2745,-0.1277,0.9717,0.2198,-0.0862,-0.2112,0.9724,0.0988,0.1055,-0.0778,0.9914,0.0000,0.0000},{-0.2411,0.2737,-0.1360,0.9715,0.2164,-0.0965,-0.2072,0.9735,0.0967,0.1148,-0.0739,0.9906,0.0000,0.0000},{-0.2420,0.2723,-0.1421,0.9718,0.2111,-0.1054,-0.2016,0.9749,0.0940,0.1226,-0.0701,0.9900,0.0000,0.0000},{-0.2435,0.2705,-0.1463,0.9724,0.2039,-0.1137,-0.1942,0.9768,0.0907,0.1295,-0.0661,0.9894,0.0000,0.0000},{-0.2452,0.2684,-0.1492,0.9731,0.1956,-0.1218,-0.1859,0.9787,0.0870,0.1362,-0.0620,0.9887,0.0000,0.0000},{-0.2471,0.2663,-0.1513,0.9738,0.1871,-0.1293,-0.1774,0.9806,0.0831,0.1423,-0.0580,0.9881,0.0000,0.0000},{-0.2489,0.2644,-0.1530,0.9745,0.1791,-0.1354,-0.1696,0.9823,0.0791,0.1472,-0.0542,0.9876,0.0000,0.0000},{-0.2506,0.2628,-0.1542,0.9751,0.1721,-0.1398,-0.1628,0.9838,0.0754,0.1505,-0.0508,0.9873,0.0000,0.0000},{-0.2521,0.2615,-0.1551,0.9758,0.1660,-0.1426,-0.1570,0.9850,0.0720,0.1524,-0.0479,0.9872,0.0000,0.0000},{-0.2536,0.2604,-0.1556,0.9764,0.1607,-0.1440,-0.1521,0.9860,0.0689,0.1531,-0.0454,0.9872,0.0000,0.0000},{-0.2550,0.2594,-0.1558,0.9772,0.1558,-0.1445,-0.1476,0.9868,0.0661,0.1529,-0.0433,0.9873,0.0000,0.0000},{-0.2563,0.2585,-0.1558,0.9778,0.1515,-0.1444,-0.1436,0.9876,0.0637,0.1523,-0.0415,0.9875,0.0000,0.0000},{-0.2574,0.2578,-0.1555,0.9784,0.1478,-0.1442,-0.1402,0.9882,0.0614,0.1516,-0.0399,0.9876,0.0000,0.0000},{-0.2584,0.2572,-0.1552,0.9789,0.1447,-0.1440,-0.1375,0.9887,0.0594,0.1510,-0.0383,0.9878,0.0000,0.0000},{-0.2598,0.2565,-0.1546,0.9796,0.1405,-0.1436,-0.1337,0.9894,0.0561,0.1499,-0.0357,0.9880,0.0000,0.0000}}, Loop = {{0.2744,-1.2044,-0.3503,0.9960,0.0441,0.0782,0.0714,0.1392,-0.9877,-0.0545,0.9893,0.1355},{0.2684,-1.2116,-0.3512,0.9972,0.0328,0.0677,0.0626,0.1373,-0.9885,-0.0417,0.9900,0.1349},{0.2604,-1.2175,-0.3520,0.9982,0.0195,0.0559,0.0528,0.1348,-0.9895,-0.0269,0.9907,0.1336},{0.2565,-1.2221,-0.3536,0.9989,0.0053,0.0470,0.0459,0.1323,-0.9901,-0.0115,0.9912,0.1319},{0.2605,-1.2255,-0.3557,0.9990,-0.0092,0.0444,0.0452,0.1301,-0.9905,0.0034,0.9915,0.1304},{0.2732,-1.2276,-0.3580,0.9985,-0.0237,0.0487,0.0513,0.1282,-0.9904,0.0172,0.9915,0.1292},{0.2928,-1.2286,-0.3607,0.9976,-0.0380,0.0583,0.0627,0.1263,-0.9900,0.0302,0.9913,0.1284},{0.3156,-1.2287,-0.3651,0.9962,-0.0522,0.0694,0.0754,0.1241,-0.9894,0.0431,0.9909,0.1276},{0.3349,-1.2276,-0.3732,0.9948,-0.0671,0.0760,0.0838,0.1211,-0.9891,0.0571,0.9904,0.1261},{0.3437,-1.2250,-0.3860,0.9939,-0.0830,0.0726,0.0821,0.1171,-0.9897,0.0737,0.9896,0.1232},{0.3395,-1.2204,-0.4025,0.9933,-0.0995,0.0582,0.0693,0.1123,-0.9913,0.0921,0.9887,0.1185},{0.3259,-1.2142,-0.4190,0.9927,-0.1144,0.0376,0.0500,0.1078,-0.9929,0.1096,0.9876,0.1127},{0.3085,-1.2078,-0.4314,0.9920,-0.1252,0.0172,0.0304,0.1045,-0.9941,0.1227,0.9866,0.1075},{0.2905,-1.2026,-0.4367,0.9915,-0.1303,0.0013,0.0148,0.1027,-0.9946,0.1294,0.9862,0.1037},{0.2725,-1.1993,-0.4337,0.9915,-0.1296,-0.0090,0.0043,0.1021,-0.9948,0.1299,0.9863,0.1018},{0.2541,-1.1979,-0.4238,0.9921,-0.1246,-0.0149,-0.0021,0.1025,-0.9947,0.1255,0.9869,0.1015},{0.2353,-1.1978,-0.4094,0.9930,-0.1167,-0.0183,-0.0061,0.1035,-0.9946,0.1179,0.9878,0.1021},{0.2184,-1.1990,-0.3930,0.9941,-0.1068,-0.0192,-0.0079,0.1050,-0.9944,0.1083,0.9887,0.1035},{0.2075,-1.2018,-0.3761,0.9953,-0.0954,-0.0158,-0.0055,0.1071,-0.9942,0.0965,0.9897,0.1060},{0.2055,-1.2059,-0.3607,0.9965,-0.0827,-0.0069,0.0022,0.1097,-0.9940,0.0830,0.9905,0.1095},{0.2119,-1.2098,-0.3494,0.9975,-0.0700,0.0057,0.0136,0.1126,-0.9935,0.0689,0.9912,0.1133},{0.2254,-1.2121,-0.3449,0.9981,-0.0582,0.0200,0.0266,0.1155,-0.9929,0.0555,0.9916,0.1169},{0.2460,-1.2127,-0.3476,0.9982,-0.0472,0.0358,0.0412,0.1185,-0.9921,0.0426,0.9918,0.1203},{0.2742,-1.2121,-0.3560,0.9979,-0.0364,0.0544,0.0585,0.1220,-0.9908,0.0294,0.9919,0.1239},{0.3078,-1.2110,-0.3665,0.9968,-0.0249,0.0763,0.0788,0.1265,-0.9888,0.0150,0.9917,0.1280},{0.3419,-1.2094,-0.3752,0.9949,-0.0125,0.1000,0.1008,0.1318,-0.9861,-0.0008,0.9912,0.1324},{0.3695,-1.2068,-0.3794,0.9925,0.0004,0.1219,0.1207,0.1373,-0.9832,-0.0171,0.9905,0.1362},{0.3835,-1.2026,-0.3786,0.9905,0.0127,0.1372,0.1341,0.1415,-0.9808,-0.0319,0.9899,0.1384},{0.3804,-1.1967,-0.3732,0.9894,0.0237,0.1430,0.1382,0.1434,-0.9800,-0.0437,0.9894,0.1386},{0.3633,-1.1895,-0.3647,0.9896,0.0332,0.1401,0.1341,0.1431,-0.9806,-0.0526,0.9892,0.1371},{0.3402,-1.1825,-0.3552,0.9902,0.0419,0.1330,0.1259,0.1417,-0.9819,-0.0600,0.9890,0.1351},{0.3198,-1.1776,-0.3471,0.9908,0.0501,0.1259,0.1178,0.1409,-0.9830,-0.0670,0.9888,0.1337},{0.3060,-1.1761,-0.3424,0.9911,0.0573,0.1203,0.1112,0.1410,-0.9837,-0.0733,0.9883,0.1334},{0.2975,-1.1775,-0.3413,0.9914,0.0627,0.1152,0.1054,0.1418,-0.9843,-0.0780,0.9879,0.1340},{0.2908,-1.1807,-0.3424,0.9919,0.0651,0.1090,0.0989,0.1422,-0.9849,-0.0796,0.9877,0.1346},{0.2841,-1.1849,-0.3441,0.9928,0.0641,0.1011,0.0912,0.1418,-0.9857,-0.0775,0.9878,0.1349},{0.2790,-1.1901,-0.3462,0.9939,0.0599,0.0931,0.0839,0.1409,-0.9865,-0.0722,0.9882,0.1350},{0.2767,-1.1968,-0.3485,0.9949,0.0532,0.0860,0.0778,0.1402,-0.9871,-0.0645,0.9887,0.1353}}, Shot = {{0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000},{0.0025,0.0013,0.0291,0.9989,-0.0446,0.0126,0.0442,0.9984,0.0350,-0.0141,-0.0344,0.9993},{0.0063,0.0019,0.0414,0.9976,-0.0676,0.0113,0.0668,0.9959,0.0602,-0.0153,-0.0593,0.9981},{0.0053,0.0020,0.0334,0.9985,-0.0537,0.0082,0.0531,0.9969,0.0572,-0.0112,-0.0566,0.9983},{0.0039,0.0017,0.0237,0.9993,-0.0360,0.0033,0.0358,0.9982,0.0481,-0.0050,-0.0480,0.9988},{0.0028,0.0010,0.0163,0.9999,-0.0156,-0.0062,0.0158,0.9990,0.0410,0.0055,-0.0411,0.9991},{0.0018,0.0003,0.0102,0.9999,0.0047,-0.0162,-0.0042,0.9995,0.0322,0.0164,-0.0321,0.9994},{0.0010,0.0001,0.0071,0.9999,0.0041,-0.0145,-0.0038,0.9998,0.0219,0.0146,-0.0219,0.9997},{0.0005,0.0000,0.0049,1.0000,-0.0014,-0.0097,0.0015,0.9999,0.0133,0.0097,-0.0133,0.9999},{-0.0000,-0.0001,0.0037,1.0000,-0.0026,-0.0079,0.0026,1.0000,0.0064,0.0079,-0.0064,0.9999},{0.0002,-0.0002,-0.0019,0.9999,0.0086,-0.0069,-0.0086,1.0000,0.0027,0.0070,-0.0027,1.0000},{0.0004,-0.0003,-0.0077,0.9998,0.0173,-0.0031,-0.0173,0.9998,-0.0039,0.0030,0.0040,1.0000},{-0.0006,-0.0003,-0.0049,0.9998,0.0179,-0.0004,-0.0179,0.9998,-0.0118,0.0002,0.0118,0.9999},{-0.0011,-0.0003,-0.0019,0.9999,0.0151,0.0011,-0.0151,0.9998,-0.0148,-0.0013,0.0148,0.9999},{-0.0012,-0.0003,-0.0030,0.9999,0.0122,0.0026,-0.0122,0.9998,-0.0181,-0.0028,0.0181,0.9998},{-0.0010,-0.0004,-0.0050,0.9999,0.0167,-0.0014,-0.0167,0.9997,-0.0172,0.0011,0.0172,0.9999},{-0.0008,-0.0004,-0.0059,0.9999,0.0162,-0.0025,-0.0162,0.9997,-0.0155,0.0023,0.0155,0.9999},{-0.0004,-0.0003,-0.0077,0.9999,0.0100,0.0005,-0.0100,0.9999,-0.0139,-0.0007,0.0139,0.9999},{-0.0003,-0.0002,-0.0069,1.0000,-0.0024,0.0037,0.0024,0.9999,-0.0122,-0.0037,0.0122,0.9999},{-0.0005,-0.0001,-0.0038,0.9999,-0.0097,0.0065,0.0098,0.9999,-0.0113,-0.0063,0.0114,0.9999},{-0.0010,-0.0002,0.0011,0.9999,-0.0128,0.0046,0.0128,0.9999,-0.0115,-0.0045,0.0115,0.9999},{-0.0007,-0.0001,-0.0001,0.9999,-0.0116,0.0040,0.0116,0.9999,-0.0086,-0.0039,0.0086,1.0000},{-0.0003,-0.0000,-0.0005,0.9999,-0.0127,0.0040,0.0127,0.9999,-0.0053,-0.0039,0.0053,1.0000},{-0.0002,0.0001,0.0003,0.9999,-0.0158,0.0050,0.0158,0.9999,-0.0029,-0.0050,0.0030,1.0000},{0.0001,0.0002,0.0002,0.9998,-0.0180,0.0063,0.0180,0.9998,-0.0010,-0.0063,0.0011,1.0000},{0.0000,0.0002,0.0016,0.9998,-0.0185,0.0049,0.0185,0.9998,0.0003,-0.0049,-0.0002,1.0000},{-0.0003,0.0001,0.0039,0.9998,-0.0174,0.0018,0.0174,0.9998,0.0000,-0.0018,0.0000,1.0000},{-0.0004,-0.0000,0.0036,0.9999,-0.0166,0.0003,0.0166,0.9999,-0.0007,-0.0002,0.0007,1.0000},{-0.0002,0.0000,0.0025,0.9999,-0.0132,0.0002,0.0132,0.9999,0.0009,-0.0002,-0.0009,1.0000},{-0.0003,-0.0000,0.0022,1.0000,-0.0084,0.0004,0.0084,1.0000,-0.0008,-0.0004,0.0008,1.0000},{-0.0002,-0.0000,0.0013,1.0000,-0.0044,0.0004,0.0044,1.0000,-0.0006,-0.0004,0.0006,1.0000},{0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000,0.0000,0.0000,0.0000,1.0000}} }
for _, k in ipairs({ "Enter", "Exit", "Loop", "Shot" }) do
	for i, r in ipairs(ANIM[k]) do
		ANIM[k][i] = { cf = CFrame.new(r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], r[10], r[11], r[12]), w = r[13] or 0, a = r[14] or 0 }
	end
end
local LDOWN = CFrame.new(-0.7548, -1.2289, -0.2868, 0.9659, 0.0885, 0.2432, -0.2588, 0.3304, 0.9077, 0, -0.9397, 0.3420)
local ARM_SCALE = 0.702
local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
local LLEN, RLEN = lArm.Size.Y, rArm.Size.Y
lArm.Size *= ARM_SCALE
rArm.Size *= ARM_SCALE
local LSHIFT = CFrame.new(0, (LLEN - lArm.Size.Y) / 2, 0)
local RSHIFT = CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local LREST = motors.LeftArm.C0:Inverse() * CFrame.new(-0.2184, -0.3684, -0.3220, 0.9527, 0.0918, 0.2899, -0.3017, 0.4024, 0.8643, -0.0373, -0.9109, 0.4110)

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
	if f ~= f then f = 0 end
	local i = math.floor(f)
	local a = f - i
	i %= n
	return ANIM.Loop[i + 1].cf:Lerp(ANIM.Loop[(i + 1) % n + 1].cf, a)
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

local GUN_C0 = motors.Gun.C0

local function poseAt(mode, t)
	local f = t * 60
	if mode == "enter" then
		local W, _, a = sampleAnim(ANIM.Enter, f)
		return W, a
	elseif mode == "exit" then
		local W, _, a = sampleAnim(ANIM.Exit, f)
		return W, a
	elseif mode == "loop" then
		return sampleLoop(f), 1
	end
	return HOLD, 0
end

local function setMode(mode, t, blend)
	local mv = S.mv
	local W, a = poseAt(mode, t)
	local cur = mv.cur or HOLD
	mv.off = (W * GUN_C0):Inverse() * (cur * GUN_C0)
	mv.offArm = mv.curArm - a
	mv.blend, mv.fade = blend or 0.22, 0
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
	local mv = S.mv
	if hum ~= nil and hum.MoveDirection.Magnitude > 0.1 then
		mv.on, mv.idle = mv.on + dt, 0
	else
		mv.on, mv.idle = 0, mv.idle + dt
	end
	local moving = (mv.mode == "hold" or mv.mode == "exit") and mv.on > 0.08 or (mv.mode ~= "hold" and mv.mode ~= "exit" and mv.idle < 0.15)
	local want = moving and not S.reloading and not S.firing and now - S.lastShot > 0.3
	mv.t += dt
	local f = mv.t * 60
	if mv.mode == "enter" then
		if S.firing then
			setMode("hold", 0, 0.16)
		elseif not want then
			local _, w = sampleAnim(ANIM.Enter, f)
			setMode("exit", progressIndex(ANIM.Exit, w, true) / 60)
		elseif f >= #ANIM.Enter - 1 then
			setMode("loop", (f - (#ANIM.Enter - 1)) / 60, 0.3)
		end
	elseif mv.mode == "loop" then
		if S.firing then
			setMode("hold", 0, 0.16)
		elseif not want then
			setMode("exit", 0, 0.25)
		end
	elseif mv.mode == "exit" then
		if S.firing then
			setMode("hold", 0, 0.16)
		elseif want then
			local _, w = sampleAnim(ANIM.Exit, f)
			setMode("enter", progressIndex(ANIM.Enter, w, false) / 60)
		elseif f >= #ANIM.Exit - 1 then
			setMode("hold", 0)
		end
	elseif want then
		setMode("enter", 0)
	end
	local W, arm = poseAt(mv.mode, mv.t)
	if mv.fade < 1 then
		mv.fade = math.min(1, mv.fade + dt / mv.blend)
		local x = mv.fade
		local k = 1 - x * x * x * (x * (x * 6 - 15) + 10)
		W = W * GUN_C0 * CFrame.new():Lerp(mv.off, k) * GUN_C0:Inverse()
		arm = math.clamp(arm + mv.offArm * k, 0, 1)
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
	local rb = 0
	if pose then
		local rt = now - S.reloadStart
		rb = math.clamp(math.min(rt, S.clip.length - rt) / 0.15, 0, 1)
	end
	motors.RightArm.Transform = motors.RightArm.Transform * RSHIFT
	motors.LeftArm.Transform = LREST:Lerp(motors.LeftArm.Transform * LSHIFT, rb)
	if arm > 0.001 then
		local gunCF = root.CFrame * motors.Gun.C0 * (pose and pose.Gun or REST)
		local base = gunCF * motors.LeftArm.C0
		local target = (base * motors.LeftArm.Transform):Lerp(camera.CFrame * LDOWN, arm)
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
