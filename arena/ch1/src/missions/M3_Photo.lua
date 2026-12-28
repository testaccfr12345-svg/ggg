-- M3 HIS EYES: the picture of you (client). Your phone comes up with what he has just taken: this roof, these sheets, and you exactly as you stand there, the edge of his yellow awning in the corner.
-- It is no picture file: a small stage with copies of the roof and of your own body, so it is true for everybody.
--   Photo.start() -> play      stays 1.7 s, then the hand goes down
local RS = game:GetService("ReplicatedStorage")
local Lines, Places, Ui = require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Kit = require(script.Parent:WaitForChild("M3_Kit"))
local Photo = {}
local V = Vector3.new

local function copy(p, stage)
	local was = p.Archivable
	p.Archivable = true
	local c = p:Clone()
	p.Archivable = was
	if c then
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
		if c:IsA("BasePart") then
			c.LocalTransparencyModifier = 0
			for _, d in ipairs(c:GetChildren()) do -- joints to parts that are not in the picture
				if d:IsA("JointInstance") or d:IsA("Constraint") then
					d:Destroy()
				end
			end
		end
		c.Parent = stage
	end
	return c
end
function Photo.start()
	local play = Kit.new()
	local gui = Kit.gui()
	local root, char = Kit.root()
	local map = Places.map()
	if not (root and map) then
		return play
	end
	local h = Ui.px(270)
	local w = h * 0.52
	local phone = Instance.new("Frame")
	phone.Name, phone.BackgroundColor3, phone.BorderSizePixel, phone.AnchorPoint = "Photo", Color3.fromRGB(16, 17, 19), 0, Vector2.new(0.5, 0.5)
	phone.Size, phone.Position, phone.Rotation, phone.ZIndex = UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 1.4, 0), -5, 5
	Instance.new("UICorner", phone).CornerRadius = UDim.new(0, Ui.px(16))
	local view = Instance.new("ViewportFrame")
	view.Name, view.Size, view.Position = "Shot", UDim2.new(1, -Ui.px(12), 1, -Ui.px(58)), UDim2.fromOffset(Ui.px(6), Ui.px(18))
	view.BackgroundColor3, view.BorderSizePixel, view.ZIndex = Color3.fromRGB(150, 184, 212), 0, 6
	view.Ambient, view.LightColor, view.LightDirection = Color3.fromRGB(150, 156, 170), Color3.fromRGB(255, 244, 224), V(-0.4, -1, 0.5)
	view.Parent = phone
	local at = Places.mark("CamPhoto")
	local box = map:FindFirstChild("Marks") and map.Marks:FindFirstChild("CamPhoto")
	local eye = box and box.Position or at and at.Position or root.Position + V(-19, -36, -118)
	eye += V(0, 16, 0) -- from the square itself the low wall hides everything behind you: a little higher the white sheets are in the picture
	local cam = Instance.new("Camera")
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 8
	local face = root.Position + V(0, 0.2, 0)
	local far = (face - eye).Magnitude
	cam.CFrame = CFrame.lookAt(eye, face) * CFrame.Angles(math.rad(0.5), math.rad(0.4), 0)
	cam.Parent = view
	view.CurrentCamera = cam
	-- the roof he sees behind you: what lies in the cone of his lens
	local look = (face - eye).Unit
	for _, p in ipairs(map:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 1 and p.Position.Y > 25 then
			local d = p.Position - eye
			local along = d:Dot(look)
			if along > far - 26 and along < far + 60 and (d - look * along).Magnitude < 14 + p.Size.Magnitude * 0.5 then
				copy(p, view)
			end
		end
	end
	copy(char, view)
	local awning = Instance.new("Part") -- the edge of his awning, too near to be sharp
	awning.Size, awning.Color, awning.Material = V(4, 0.5, 2), Color3.fromRGB(238, 192, 62), Enum.Material.Fabric
	awning.CFrame = cam.CFrame * CFrame.new(-1.2, 1.95, -30) * CFrame.Angles(0.5, 0, 0.34)
	awning.Parent = view
	local message = Lines.phone("M3_R01") -- on Tito's phone, under the picture
	phone.Parent = gui
	play:keep(phone)
	local text = Ui.text(phone, { text = message and message.text or "", css = 10, color = Ui.C.LABEL, wrap = 118, align = "center", lines = 2, name = "Words" })
	text.gui.AnchorPoint, text.gui.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -Ui.px(9))
	Kit.sound("phone_buzz")
	local t = 0
	play:step(function(dt)
		t += dt
		local up = 1 - (1 - math.min(1, t / 0.28)) ^ 3
		local down = math.clamp((t - 1.75) / 0.3, 0, 1)
		local k = up * (1 - down * down)
		local buzz = t < 0.5 and math.sin(t * 90) * (0.5 - t) * 3 or 0
		phone.Position = UDim2.new(0.5, buzz, 1.45 - 0.95 * k, 0)
		phone.Rotation = -5 * k + (1 - k) * 8
		if t > 2.1 then
			play:stop()
		end
	end)
	return play
end
return Photo
