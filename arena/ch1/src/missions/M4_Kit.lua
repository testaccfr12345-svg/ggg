-- M4 THE TRAP?: small tools of its client half. A play = one box of things, thrown away together.
--   Kit.play() -> p: p:on(signal, fn) · p:step(fn(dt)) every frame after the camera · p:keep(thing) destroyed, freed, cancelled or called at the end · p:stop()
--   Kit.flag(name) · Kit.at(mark) · Kit.eye() · Kit.lead(place, seconds) turns his look softly there, call it every frame · Kit.thing(name, parent) a copy out of RS.Things · Kit.sound(name, where, o) · Kit.event(word)
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Control, Places = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places"))
local Mix = require(RS:WaitForChild("Late")).get("Mix")
local Kit = {}
local Play = {}
Play.__index = Play
local count = 0

function Kit.play()
	return setmetatable({ things = {} }, Play)
end
function Play:keep(x)
	table.insert(self.things, x)
	return x
end
function Play:on(signal, fn)
	return self:keep(signal:Connect(fn))
end
function Play:step(fn)
	count += 1
	local name = "M4_" .. count
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function(dt)
		if not Control.still() then
			fn(math.min(dt, 0.1))
		end
	end)
	self:keep(function()
		RunService:UnbindFromRenderStep(name)
	end)
end
function Play:stop()
	for i = #self.things, 1, -1 do
		local x = self.things[i]
		if type(x) == "function" then
			x()
		elseif type(x) == "thread" then
			pcall(task.cancel, x)
		elseif typeof(x) == "RBXScriptConnection" then
			x:Disconnect()
		elseif typeof(x) == "Instance" then
			x:Destroy()
		else
			x:free({})
		end
	end
	table.clear(self.things)
end

function Kit.flag(name)
	local m = Places.map()
	local v = m and m:GetAttribute("F_" .. name)
	return v ~= false and v or nil
end
function Kit.at(name)
	local cf = Places.mark(name)
	return cf and cf.Position
end
function Kit.eye()
	return workspace.CurrentCamera.CFrame
end
function Kit.event(word)
	RS.Mission:FireServer("event", word)
end
function Kit.sound(name, where, o)
	Mix.at(where, name, o)
end
function Kit.lead(at, dt, seconds)
	if not at or not Control.free("look") then
		return
	end
	local cam = Kit.eye()
	local d = at - cam.Position
	if d.Magnitude < 0.5 then
		return
	end
	local yaw = (math.atan2(-d.X, -d.Z) - math.atan2(-cam.LookVector.X, -cam.LookVector.Z) + math.pi) % (2 * math.pi) - math.pi
	local pitch = math.asin(math.clamp(d.Unit.Y, -1, 1)) - math.asin(math.clamp(cam.LookVector.Y, -1, 1))
	local k = 1 - math.exp(-dt * 3 / (seconds or 0.7))
	Control.turn(math.deg(yaw) * k, math.deg(pitch) * k)
end
function Kit.thing(name, scale)
	local box = RS:FindFirstChild("Things")
	local from = box and box:FindFirstChild(name)
	local m = from and from:Clone() or Instance.new("Model")
	if scale and from then
		m:ScaleTo(scale)
	end
	m.Parent = workspace.CurrentCamera
	return m
end
return Kit
