local FLY=[==[local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local gui = script.Parent
local button = gui:WaitForChild("Fly")
local flying = false
local bv, bg
local SPEED = 50

local function stop()
	flying = false
	if bv then bv:Destroy() bv = nil end
	if bg then bg:Destroy() bg = nil end
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
	button.Text = "FLY"
end

local function start()
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h then return end
	flying = true
	h.PlatformStand = true
	bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	bg.P = 2e4
	bg.CFrame = root.CFrame
	bg.Parent = root
	button.Text = "STOP"
end

button.Activated:Connect(function()
	if flying then stop() else start() end
end)

player.CharacterAdded:Connect(stop)

RunService.RenderStepped:Connect(function()
	if not flying then return end
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not h or not bv then return end
	local cam = workspace.CurrentCamera.CFrame
	local look = cam.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local right = Vector3.new(cam.RightVector.X, 0, cam.RightVector.Z).Unit
	local md = h.MoveDirection
	local f = md:Dot(flat)
	local r = md:Dot(right)
	local v = look * f + right * r
	bv.Velocity = v.Magnitude > 0.01 and v.Unit * SPEED * math.min(1, md.Magnitude) or Vector3.zero
	bg.CFrame = CFrame.lookAt(Vector3.zero, flat)
end)
]==]
local CLIENT=[==[local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("BugReport")
local player = Players.LocalPlayer
local gui = script.Parent
local button = gui:WaitForChild("Bug")
local count = button:WaitForChild("Count")
local panel = gui:WaitForChild("Panel")
local box = panel:WaitForChild("Box")
local send = panel:WaitForChild("Send")
local close = panel:WaitForChild("Close")
local toast = gui:WaitForChild("Toast")
local shot
local sent = 0

local function capture()
	local cam = workspace.CurrentCamera
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local cf = cam.CFrame
	local id = tostring(os.time() % 100000) .. "-" .. tostring(math.random(100, 999))
	remote:FireServer({ shot = id })
	shot = {
		id = id,
		cam = { cf:GetComponents() },
		pos = root and { root.Position.X, root.Position.Y, root.Position.Z } or nil,
		map = workspace:GetAttribute("MapReady"),
		fov = cam.FieldOfView,
	}
end

local function show(t)
	toast.Text = t
	toast.TextTransparency = 0
	toast.Visible = true
	task.delay(1.2, function()
		TweenService:Create(toast, TweenInfo.new(0.3), { TextTransparency = 1 }).Completed:Wait()
		toast.Visible = false
	end)
end

button.Activated:Connect(function()
	if panel.Visible then return end
	capture()
	box.Text = ""
	panel.Visible = true
	box:CaptureFocus()
end)

close.Activated:Connect(function()
	box:ReleaseFocus()
	panel.Visible = false
end)

send.Activated:Connect(function()
	local text = box.Text
	if #text:gsub("%s", "") == 0 then return end
	box:ReleaseFocus()
	panel.Visible = false
	shot = shot or {}
	shot.text = text:sub(1, 900)
	remote:FireServer(shot)
	shot = nil
	sent += 1
	count.Text = tostring(sent)
	count.Visible = true
	show("Sent")
end)
]==]
local SERVER=[==[local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local remote = RS:FindFirstChild("BugReport") or Instance.new("RemoteEvent")
remote.Name = "BugReport"
remote.Parent = RS

local last = {}
local n = 0

local function nums(t, k)
	if typeof(t) ~= "table" or #t ~= k then return nil end
	for i = 1, k do
		if typeof(t[i]) ~= "number" or t[i] ~= t[i] then return nil end
	end
	return t
end

local function okId(v)
	return typeof(v) == "string" and #v <= 16 and v:match("^[%w%-]+$") ~= nil
end

remote.OnServerEvent:Connect(function(player, data)
	if typeof(data) ~= "table" then return end
	if okId(data.shot) then
		print("BUGSHOT " .. data.shot)
		return
	end
	if typeof(data.text) ~= "string" then return end
	local now = os.clock()
	if last[player] and now - last[player] < 2 then return end
	last[player] = now
	n += 1
	local report = {
		n = n,
		id = okId(data.id) and data.id or nil,
		time = os.date("%H:%M:%S"),
		text = data.text:sub(1, 900),
		map = typeof(data.map) == "string" and data.map:sub(1, 40) or nil,
		cam = nums(data.cam, 12),
		pos = nums(data.pos, 3),
		fov = typeof(data.fov) == "number" and data.fov or nil,
	}
	print("BUGREPORT " .. HttpService:JSONEncode(report))
end)

game:GetService("Players").PlayerRemoving:Connect(function(p) last[p] = nil end)
]==]
local SG = game:GetService("StarterGui")
local old = SG:FindFirstChild("BugReport") if old then old:Destroy() end
local oldS = game.ServerScriptService:FindFirstChild("BugReportServer") if oldS then oldS:Destroy() end
local C = Color3.fromRGB
local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = r c.Parent = p end
local g = Instance.new("ScreenGui")
g.Name = "BugReport"
g.ResetOnSpawn = false
g.DisplayOrder = 60
g.IgnoreGuiInset = true
g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local b = Instance.new("TextButton")
b.Name = "Bug"
b.Size = UDim2.fromOffset(46, 46)
b.AnchorPoint = Vector2.new(1, 0)
b.Position = UDim2.new(1, -16, 0, 70)
b.BackgroundColor3 = C(20, 20, 22)
b.BackgroundTransparency = 0.25
b.Text = "BUG"
b.TextColor3 = C(235, 80, 64)
b.Font = Enum.Font.GothamBold
b.TextSize = 13
b.AutoButtonColor = true
b.Parent = g
corner(b, UDim.new(1, 0))
local cnt = Instance.new("TextLabel")
cnt.Name = "Count"
cnt.Size = UDim2.fromOffset(20, 20)
cnt.AnchorPoint = Vector2.new(0.5, 0.5)
cnt.Position = UDim2.new(1, -4, 0, 4)
cnt.BackgroundColor3 = C(220, 60, 50)
cnt.TextColor3 = C(255, 255, 255)
cnt.Font = Enum.Font.GothamBold
cnt.TextSize = 11
cnt.Text = "0"
cnt.Visible = false
cnt.Parent = b
corner(cnt, UDim.new(1, 0))
local p = Instance.new("Frame")
p.Name = "Panel"
p.AnchorPoint = Vector2.new(0.5, 0)
p.Position = UDim2.new(0.5, 0, 0, 24)
p.Size = UDim2.new(0.55, 0, 0, 188)
p.BackgroundColor3 = C(18, 18, 20)
p.BackgroundTransparency = 0.08
p.Visible = false
p.ZIndex = 5
p.Parent = g
corner(p, UDim.new(0, 10))
local sc = Instance.new("UISizeConstraint") sc.MinSize = Vector2.new(300, 0) sc.MaxSize = Vector2.new(520, 9999) sc.Parent = p
local st = Instance.new("UIStroke") st.Color = C(255, 255, 255) st.Transparency = 0.85 st.Parent = p
local box = Instance.new("TextBox")
box.Name = "Box"
box.Size = UDim2.new(1, -24, 0, 112)
box.Position = UDim2.fromOffset(12, 12)
box.BackgroundColor3 = C(32, 32, 36)
box.TextColor3 = C(240, 240, 240)
box.PlaceholderText = "What's the bug?"
box.PlaceholderColor3 = C(130, 130, 136)
box.Text = ""
box.Font = Enum.Font.Gotham
box.TextSize = 16
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
box.TextWrapped = true
box.MultiLine = true
box.ClearTextOnFocus = false
box.ZIndex = 6
box.Parent = p
corner(box, UDim.new(0, 6))
local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 8) pad.PaddingRight = UDim.new(0, 8) pad.PaddingTop = UDim.new(0, 6) pad.Parent = box
local send = Instance.new("TextButton")
send.Name = "Send"
send.Size = UDim2.fromOffset(110, 40)
send.AnchorPoint = Vector2.new(1, 1)
send.Position = UDim2.new(1, -12, 1, -12)
send.BackgroundColor3 = C(240, 240, 240)
send.TextColor3 = C(16, 16, 18)
send.Text = "SEND"
send.Font = Enum.Font.GothamBold
send.TextSize = 15
send.ZIndex = 6
send.Parent = p
corner(send, UDim.new(0, 8))
local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(40, 40)
close.AnchorPoint = Vector2.new(0, 1)
close.Position = UDim2.new(0, 12, 1, -12)
close.BackgroundColor3 = C(44, 44, 48)
close.TextColor3 = C(220, 220, 220)
close.Text = "X"
close.Font = Enum.Font.GothamBold
close.TextSize = 15
close.ZIndex = 6
close.Parent = p
corner(close, UDim.new(0, 8))
local t = Instance.new("TextLabel")
t.Name = "Toast"
t.Size = UDim2.fromOffset(80, 22)
t.AnchorPoint = Vector2.new(1, 0)
t.Position = UDim2.new(1, -16, 0, 176)
t.BackgroundTransparency = 1
t.TextColor3 = C(255, 255, 255)
t.Font = Enum.Font.GothamBold
t.TextSize = 14
t.TextXAlignment = Enum.TextXAlignment.Right
t.Visible = false
t.Parent = g
local fb = b:Clone()
fb.Name = "Fly"
fb.Text = "FLY"
fb.TextColor3 = C(235, 235, 235)
fb.Position = UDim2.new(1, -16, 0, 124)
local fc = fb:FindFirstChild("Count") if fc then fc:Destroy() end
fb.Parent = g
local fs = Instance.new("LocalScript")
fs.Name = "FlyClient"
fs.Source = FLY
fs.Parent = g
local ls = Instance.new("LocalScript")
ls.Name = "BugClient"
ls.Source = CLIENT
ls.Parent = g
g.Parent = SG
local ss = Instance.new("Script")
ss.Name = "BugReportServer"
ss.Source = SERVER
ss.Parent = game.ServerScriptService
return #ls.Source, #ss.Source
