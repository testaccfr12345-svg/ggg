-- M3 HIS EYES: small tools of its special plays (client). One play = one box of things, thrown away together.
--   Kit.new() -> play: play:on(signal, fn) · play:step(fn(dt), name, priority) every frame · play:keep(thing) destroyed, freed or called at the end · play:stop()
--   Kit.pad(play, o) -> { on, down, up, gui } a button under a thumb with its keys. o = { name, word, icon, red, left | right, bottom, size, keys = { [KeyCode or UserInputType] = true }, area = true (the whole lower left counts), turn = true (dragging turns the view) }
--       HitHUD does the same: it also hears the BindableEvents <name>Down and <name>Up in its gui
--   Kit.gui() · Kit.event(name) to the mission · Kit.flag(name) · Kit.at(mark) · Kit.back() black and again from the last checkpoint · Kit.angles(direction) -> yaw, pitch in degrees · Kit.clear(from, to, more) nothing in between
--   Kit.arm(play, side) -> fn(shoulder, hand) draws one block arm between two points · Kit.sound(name, where, o)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Clock, Control, Places, Ui = require(RS:WaitForChild("Clock")), require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places")), require(RS:WaitForChild("Ui"))
local Late = require(RS:WaitForChild("Late"))
local HudText, Mix = Late.get("HudText"), Late.get("Mix")
local player = Players.LocalPlayer
local remote = RS:WaitForChild("Mission")
local Kit = { now = Clock.now }

local Play = {}
Play.__index = Play
local count = 0
function Kit.new()
	return setmetatable({ things = {}, alive = true }, Play)
end
function Play:keep(x)
	table.insert(self.things, x)
	return x
end
function Play:on(signal, fn)
	return self:keep(signal:Connect(fn))
end
function Play:step(fn, priority)
	count += 1
	local name = "M3_" .. count
	RunService:BindToRenderStep(name, priority or Enum.RenderPriority.Camera.Value + 5, function(dt)
		if self.alive and not Control.still() then
			fn(math.min(dt, 0.1))
		end
	end)
	self:keep(function()
		RunService:UnbindFromRenderStep(name)
	end)
end
function Play:stop()
	if not self.alive then
		return
	end
	self.alive = false
	for i = #self.things, 1, -1 do
		local x = self.things[i]
		local ok, err = pcall(function()
			if type(x) == "function" then
				x()
			elseif typeof(x) == "RBXScriptConnection" then
				x:Disconnect()
			elseif typeof(x) == "Instance" then
				x:Destroy()
			else
				x:free({})
			end
		end)
		if not ok then
			warn("M3_Kit: " .. tostring(err))
		end
	end
	table.clear(self.things)
end

function Kit.gui()
	return Ui.gui("M3", 5, "full")
end
function Kit.event(name)
	remote:FireServer("event", name)
end
function Kit.flag(name)
	local m = Places.map()
	local v = m and m:GetAttribute("F_" .. name)
	return v ~= false and v or nil
end
function Kit.at(mark)
	local cf = Places.mark(mark)
	return cf and cf.Position
end
function Kit.root()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c
end
function Kit.sound(name, where, o)
	Mix.at(where, name, o)
end
local going = false
function Kit.back() -- black, then the last checkpoint. No fall is shown
	if going then
		return
	end
	going = true
	HudText.fade(1, 0.35)
	task.wait(0.45)
	if workspace:GetAttribute("Phase") == "play" then
		remote:FireServer("retry", workspace:GetAttribute("Run"))
	end
	task.wait(1)
	going = false
end
function Kit.angles(d)
	return math.deg(math.atan2(-d.X, -d.Z)), math.deg(math.asin(math.clamp(d.Unit.Y, -1, 1)))
end
function Kit.off(a, b) -- degrees from a to b, the short way
	return (b - a + 180) % 360 - 180
end
local ray = RaycastParams.new()
ray.FilterType, ray.IgnoreWater = Enum.RaycastFilterType.Exclude, true
pcall(function()
	ray.CollisionGroup = "Sight"
end)
function Kit.clear(from, to)
	ray.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("Crowd"), workspace.CurrentCamera }
	local d = to - from
	local hit = workspace:Raycast(from, d * 0.985, ray)
	return hit == nil
end

-- ===== a button under a thumb
function Kit.pad(play, o)
	local gui = Kit.gui()
	local left, top, right, bottom = Ui.safe()
	local self = { on = false, press = Instance.new("BindableEvent"), let = Instance.new("BindableEvent") }
	self.down, self.up = self.press.Event, self.let.Event
	local fingers = 0
	local function set(n)
		fingers = math.max(0, n)
		local on = fingers > 0
		if on ~= self.on then
			self.on = on
			if self.button then
				self.button:on(on)
			end
			(on and self.press or self.let):Fire()
		end
	end
	local touch = Ui.device() == "touch"
	local k = Ui.k()
	if o.area and touch then -- the whole corner where the stick was: nobody has to aim with the left thumb
		local a = Instance.new("TextButton")
		a.Name, a.Text, a.AutoButtonColor, a.BackgroundTransparency, a.Active, a.Selectable = o.name .. "Area", "", false, 1, true, false
		a.AnchorPoint, a.Position, a.Size = Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(0.42, 0.66)
		a.Parent = gui
		play:keep(a)
		local mine = {}
		play:on(a.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.Touch and not mine[i] then
				mine[i] = true
				set(fingers + 1)
			end
		end)
		play:on(UIS.InputEnded, function(i)
			if mine[i] then
				mine[i] = nil
				set(fingers - 1)
			end
		end)
	end
	if touch then
		self.button = Ui.round(gui, { name = o.name, icon = o.icon, word = o.word, red = o.red, size = o.size, left = o.left and o.left + left / k, right = o.right and o.right + right / k, bottom = o.bottom })
		play:keep(self.button.gui)
		if not o.area then
			local last
			play:on(self.button.down, function(i)
				last = i.Position
				set(fingers + 1)
			end)
			play:on(self.button.up, function()
				set(fingers - 1)
			end)
			if o.turn then
				play:on(UIS.InputChanged, function(i)
					if i == self.button.held and last then
						local d = i.Position - last
						last = i.Position
						Control.drag(d.X, d.Y)
					end
				end)
			end
		else
			self.button.gui.Active, self.button.gui.Interactable = false, false -- only a picture, the area hears the thumb
		end
	else -- the word and its key
		local text = Ui.text(gui, { text = (o.key and o.key .. "   " or "") .. o.word, css = 15, weight = "SemiBold", color = o.red and Ui.C.RED or Ui.C.SAY, caps = true, space = 1, shadow = true, name = o.name })
		text.gui.AnchorPoint = Vector2.new(o.left and 0 or 1, 1)
		text.gui.Position = UDim2.new(o.left and 0 or 1, (o.left and 1 or -1) * Ui.px(48), 1, -Ui.px(o.bottom))
		play:keep(text.gui)
		self.text = text
	end
	local keys = {}
	local function key(i)
		return o.keys and (o.keys[i.KeyCode] or o.keys[i.UserInputType])
	end
	play:on(UIS.InputBegan, function(i, taken)
		if key(i) and not keys[i.KeyCode] and not (taken and i.UserInputType == Enum.UserInputType.MouseButton1 and GuiService.MenuIsOpen) then
			keys[i.KeyCode] = true
			set(fingers + 1)
		end
	end)
	play:on(UIS.InputEnded, function(i)
		if key(i) and keys[i.KeyCode] then
			keys[i.KeyCode] = nil
			set(fingers - 1)
		end
	end)
	play:on(UIS.WindowFocusReleased, function()
		table.clear(keys)
		set(0)
	end)
	for name, n in pairs({ [o.name .. "Down"] = 1, [o.name .. "Up"] = -1 }) do
		local e = Instance.new("BindableEvent")
		e.Name, e.Parent = name, gui
		play:keep(e)
		play:on(e.Event, function()
			set(fingers + n)
		end)
	end
	function self:show(on)
		if self.button then
			self.button.gui.Visible = on
		elseif self.text then
			self.text.gui.Visible = on
		end
		if not on then
			set(0)
		end
	end
	play:keep(self.press)
	play:keep(self.let)
	return self
end

-- ===== his left arm: sleeve and hand, a block between two points
local SLEEVE, SKIN = Color3.fromRGB(38, 40, 46), Color3.fromRGB(196, 150, 118)
function Kit.arm(play)
	local parts = {}
	for i, p in ipairs({ { "Sleeve", SLEEVE, Vector3.new(0.86, 0.86, 1) }, { "Hand", SKIN, Vector3.new(0.8, 0.8, 0.62) } }) do
		local x = Instance.new("Part")
		x.Name, x.Color, x.Size, x.Material = p[1], p[2], p[3], i == 1 and Enum.Material.Fabric or Enum.Material.SmoothPlastic
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow = true, false, false, false, false
		x.Parent = workspace.CurrentCamera
		parts[i] = play:keep(x)
	end
	return function(shoulder, hand)
		local d = hand - shoulder
		local long = math.max(0.4, d.Magnitude - 0.5)
		local cf = CFrame.lookAt(shoulder, hand)
		parts[1].Size = Vector3.new(0.86, 0.86, long)
		parts[1].CFrame = cf * CFrame.new(0, 0, -long / 2)
		parts[2].CFrame = cf * CFrame.new(0, 0, -long - 0.3)
	end
end
return Kit
