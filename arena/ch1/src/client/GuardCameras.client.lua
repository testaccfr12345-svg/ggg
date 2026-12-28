-- THE HIT: guard cameras as one sees and hears them (StarterPlayerScripts). Who is seen is decided by the server (Stealth), both ask the same clock (Sweep), so nothing is sent while they only swing to and fro.
-- A camera = Model in the map with the attribute GuardCamera = "<id>" and a child Head (part or model), lens along -Z, turned around its pivot. Numbers: Sweep Turn Wait Start (RS.Sweep).
-- What the server writes: Yaw (it follows somebody), Aware 0..1, Off. The small lamp: slow red blink = it only looks, fast = it has seen something move, steady = alarm, dark = off (hacked, shot, no power).
-- Shot down it is drawn by Props (Kind = "camera"): then I keep my hands off it.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Clock = require(RS:WaitForChild("Clock"))
local Places = require(RS:WaitForChild("Places"))
local Sweep = require(RS:WaitForChild("Sweep"))
local Mix = require(RS:WaitForChild("Mix"))
local Ids = require(RS:WaitForChild("Ids"))

local RED = Color3.fromRGB(255, 58, 44)
local cams, camsOf = {}, nil

local function lamp(head, size) -- a drop of red light beside the lens
	local led = Instance.new("Part")
	led.Name, led.Shape, led.Size, led.Color, led.Material = "Led", Enum.PartType.Ball, Vector3.new(0.12, 0.12, 0.12), RED, Enum.Material.Neon
	led.Anchored, led.CanCollide, led.CanQuery, led.CanTouch, led.CastShadow = true, false, false, false, false
	local board = Instance.new("BillboardGui")
	board.Size, board.LightInfluence, board.MaxDistance, board.Adornee = UDim2.fromScale(0.9, 0.9), 0, 160, led
	local glow = Instance.new("ImageLabel")
	glow.Size, glow.BackgroundTransparency, glow.Image, glow.ImageColor3, glow.Parent = UDim2.fromScale(1, 1), 1, Ids.Glow or "", RED, board
	board.Parent = led
	led.Parent = head
	return { part = led, glow = glow, at = CFrame.new(size.X * 0.3, size.Y * 0.28, -size.Z / 2 - 0.02), on = true }
end
local function read(map)
	camsOf, cams = map, {}
	for _, m in ipairs(map and map:GetDescendants() or {}) do
		if m:IsA("Model") and m:GetAttribute("GuardCamera") then
			local head = m:FindFirstChild("Head")
			local model = head and head:IsA("Model")
			if model or head and head:IsA("BasePart") then
				local size = model and head:GetExtentsSize() or head.Size
				local c = { m = m, head = head, rest = head:GetPivot(), n = Sweep.numbers(m), yaw = 0, a = m:GetAttributes(), acc = 0, slot = #cams % 3 }
				c.yaw = Sweep.yaw(c.n)
				c.led = lamp(head, size)
				m.AttributeChanged:Connect(function(name)
					local was = c.a[name]
					c.a[name] = m:GetAttribute(name)
					if name == "Aware" and (was or 0) < 0.3 and (c.a.Aware or 0) >= 0.3 then
						Mix.at(c.led.part, "cam_notice", { near = 10, far = 70 }) -- the motor stops, one short tone
					elseif name == "Off" and c.a.Off then
						Mix.at(c.led.part, "cam_off", { near = 8, far = 50 })
					end
				end)
				table.insert(cams, c)
			end
		end
	end
end
local function light(c, on)
	local l = c.led
	if l.on ~= on then
		l.on = on
		l.part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		l.part.Color = on and RED or Color3.fromRGB(46, 14, 12)
		l.glow.Visible = on
	end
end
local frame = 0
RunService:BindToRenderStep("GuardCameras", 199, function(dt)
	local map = Places.map()
	if map ~= camsOf then
		read(map)
	end
	if #cams == 0 then
		return
	end
	frame += 1
	local eye, t = workspace.CurrentCamera.CFrame.Position, Clock.now()
	for _, c in ipairs(cams) do
		c.acc += dt
		local far = (c.rest.Position - eye).Magnitude
		if far < 60 or (frame + c.slot) % 3 == 0 and far < 260 then
			local a, step = c.a, c.acc
			c.acc = 0
			local id = a.GuardCamera
			local shot = map:GetAttribute("F_broke_" .. tostring(id))
			if not shot then
				if not a.Off then -- hacked it stops where it is
					local want = a.Yaw or Sweep.yaw(c.n, t)
					c.yaw += (want - c.yaw) * (a.Yaw and 1 - math.exp(-10 * step) or 1 - math.exp(-16 * step))
				end
				local cf = c.rest * CFrame.Angles(0, math.rad(c.yaw), 0)
				c.head:PivotTo(cf)
			end
			c.led.part.CFrame = c.head:GetPivot() * c.led.at
			local aware = a.Aware or 0
			light(c, not shot and not a.Off and (aware >= 1 or aware >= 0.3 and t % 0.24 < 0.12 or aware < 0.3 and t % 1.6 < 0.22))
		end
	end
end)
