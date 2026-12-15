local TweenService = game:GetService("TweenService")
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
local flash = gui:WaitForChild("Flash")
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
	flash.BackgroundTransparency = 0.3
	flash.Visible = true
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }).Completed:Connect(function()
		flash.Visible = false
	end)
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
