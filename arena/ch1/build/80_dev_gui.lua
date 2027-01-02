-- only with --dev: the buttons BUG and FLY. Their scripts: dev/BugClient.client.lua, dev/BugReportServer.server.lua, dev/FlyClient.client.lua (90_scripts.lua puts them in)
local SG = game:GetService("StarterGui")
local old = SG:FindFirstChild("BugReport") if old then old:Destroy() end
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
g.Parent = SG
