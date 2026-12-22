-- THE HIT: who owns the camera, the look, the legs, the buttons, the arms and the HUD (ReplicatedStorage.Control, only on the client).
-- Everybody asks here, nobody takes anything behind somebody's back, and everything comes back by itself.
local Control = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

-- who wins when two want the same thing. Same rank: the one who has it keeps it
local RANK = { pickup = 20, read = 30, takedown = 40, down = 60, scene = 70, menu = 90 }
-- seconds after which it is given back even if its script broke: the player can never be stuck
local LONGEST = { pickup = 6, read = 120, takedown = 9, scene = 240 }
local THINGS = { "camera", "look", "move", "act", "arms", "hud" }
local CUSTOM, SCRIPTED = Enum.CameraType.Custom, Enum.CameraType.Scriptable

local turnYaw, turnPitch = 0, 0 -- asked for since the last frame
-- turns where he looks, for good: a thumb that drags on a button, the view that softly follows a man in a fist fight. Degrees, yaw + = left, pitch + = up
function Control.turn(yaw, pitch)
	turnYaw, turnPitch = turnYaw + yaw, turnPitch + pitch
end

local held = {} -- all tokens that are alive, highest rank first
local owner = {} -- thing -> token, nil = the normal game ("play")
local listeners = {}
local stowed -- the tool that was put away for somebody
local back = 0.5 -- how far the first person camera sits behind the head, measured while playing
local before -- the view just before Roblox's own camera moved it in this frame
local home -- the way from somebody's camera back to the player's eyes
local took = false -- we switched Roblox's camera off
local function trace(...) -- one line per change of an owner, only in tests
	if workspace:GetAttribute("Trace") then
		print("CONTROL", string.format("%.2f", workspace:GetServerTimeNow() % 10000), ...)
	end
end
-- his own body. Roblox hides it in first person, but that script sleeps while somebody else has the camera: then we do it, or he stands in the film as a third man
local mine = {} -- parts and pictures of his character, tools left out
local function collect(c)
	table.clear(mine)
	local function add(x)
		if (x:IsA("BasePart") or x:IsA("Decal")) and not x:FindFirstAncestorOfClass("Tool") then
			mine[x] = true
		end
	end
	for _, x in ipairs(c:GetDescendants()) do
		add(x)
	end
	c.DescendantAdded:Connect(add)
	c.DescendantRemoving:Connect(function(x)
		mine[x] = nil
	end)
end
if player.Character then
	collect(player.Character)
end

Control.lookSpeed = 1 -- setting "look speed", 1 = like Roblox
Control.slow = 1 -- aim help: factor on every look by finger or stick right now (AimHelp writes it every frame, only for touch and pad)
Control.shake = 1 -- setting "camera shake": 1, 0.5 or 0
Control.pace = nil -- how fast he walks at most right now, studs per second (a fist fight, a phone in the hand), nil = as always. Running stays as fast as it is
local leans, leant = {}, nil
-- small turns of the head on top of the view (a blow, a hard landing): everybody gives his own under his name, they are added up once
-- and taken off again before Roblox's camera reads its own picture back, so nothing ever stays in the aim
function Control.lean(name, turn) -- turn = degrees (pitch, yaw, roll), nil = nothing any more
	leans[name] = turn
end

function Control.owner(thing)
	return owner[thing] and owner[thing].who or "play"
end
function Control.free(thing) -- true = the normal game may use it
	return owner[thing] == nil
end
function Control.onChange(fn) -- fn(thing, who) after every change of an owner
	table.insert(listeners, fn)
end
local function body()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid"), c
end
function Control.eye(look) -- where the first person camera is when the player looks this way
	local root, hum = body()
	if not (root and hum) then
		return workspace.CurrentCamera.CFrame
	end
	local at = root.CFrame * (Vector3.new(0, 1.5, 0) + hum.CameraOffset) - look * back
	return CFrame.lookAt(at, at + look)
end
function Control.armsReady() -- the gun or the knife is out of the picture
	return not player:GetAttribute("Holding")
end

local function settle() -- who has what now? Tell everybody
	local now, stick, changed = {}, true, {}
	for _, t in ipairs(held) do
		stick = stick and not t.noStick
		for _, thing in ipairs(t.things) do
			now[thing] = now[thing] or t
		end
	end
	for _, thing in ipairs(THINGS) do
		if now[thing] ~= owner[thing] then
			owner[thing] = now[thing]
			table.insert(changed, thing)
			trace(thing, "->", owner[thing] and owner[thing].name or "play")
		end
	end
	pcall(function()
		if GuiService.TouchControlsEnabled ~= stick then
			GuiService.TouchControlsEnabled = stick
		end
	end)
	for _, thing in ipairs(changed) do
		for _, fn in ipairs(listeners) do
			task.spawn(fn, thing, Control.owner(thing))
		end
	end
	if stowed and not owner.arms then -- the arms are his again: back to what he held
		Control.hand(stowed)
	end
end
-- takes something in the hand: a Tool, the name of one that may still be on its way from the server, or false = empty hands
function Control.hand(what)
	stowed = nil
	task.spawn(function()
		local tool, pack = what, player:FindFirstChild("Backpack")
		if type(what) == "string" then
			local c = player.Character
			tool = c and c:FindFirstChild(what) or pack and pack:WaitForChild(what, 1.5)
		end
		local _, hum = body()
		if not hum or hum.Health <= 0 or owner.arms then
			return
		elseif tool and tool.Parent == pack then
			hum:EquipTool(tool)
		elseif not tool then
			hum:UnequipTools()
		end
	end)
end
local function drop(t, stolen)
	t.alive = false
	table.remove(held, table.find(held, t))
	if stolen and t.lost then
		task.spawn(t.lost)
	end
end

local Token = {}
Token.__index = Token
function Token:has(thing)
	return self.alive and owner[thing] == self
end
-- opts: look = direction the player looks afterwards, blend = seconds of the way back to his eyes,
-- tool = what he holds then: a name ("USP Compact", may still be on its way), false = nothing, not given = what he had
function Token:free(opts)
	if not self.alive then
		return
	end
	opts = opts or {}
	if owner.arms == self and opts.tool ~= nil then
		stowed = opts.tool or nil
	end
	local cam = owner.camera == self
	drop(self)
	settle()
	if cam and not owner.camera then
		local now = workspace.CurrentCamera.CFrame
		local look = opts.look or now.LookVector
		look = Vector3.new(look.X, math.clamp(look.Y, -0.98, 0.98), look.Z).Unit
		home = { from = now, look = look, t = 0, T = opts.blend or 0 }
	end
end

-- things = any of camera, look, move, act, arms, hud. Returns nil when somebody just as or more important has one of them: then do nothing at all.
-- opts: tag = what it is for ("choke", "intro", "phone"), for the trace and the warning.
--       cam = function(dt) -> CFrame, field of view (asked every frame while the camera is yours), lost = function() (somebody more important took over: stop now),
--       keep = true leaves the tool in the hand (a knife kill with the knife that is out), noStick = true hides the thumbstick, longest = seconds that were really drawn (an hour in another app counts as nothing)
function Control.take(who, things, opts)
	local rank = assert(RANK[who], "Control: nobody is called " .. tostring(who))
	local out = {}
	for _, thing in ipairs(things) do
		local o = owner[thing]
		if o and RANK[o.who] >= rank then
			return nil
		elseif o and not table.find(out, o) then
			table.insert(out, o)
		end
	end
	local t = setmetatable({ who = who, things = things, alive = true, age = 0 }, Token)
	for k, v in pairs(opts or {}) do
		t[k] = v
	end
	t.longest = t.longest or LONGEST[who] or math.huge
	t.name = t.tag and who .. ":" .. t.tag or who
	local arms = table.find(things, "arms") ~= nil
	local _, hum, c = body()
	local tool = arms and not t.keep and c and c:FindFirstChildOfClass("Tool")
	stowed = tool or stowed
	for _, o in ipairs(out) do
		drop(o, true)
	end
	local at = 1
	while held[at] and RANK[held[at].who] >= rank do
		at += 1
	end
	table.insert(held, at, t)
	if table.find(things, "camera") then
		home = nil
	end
	settle()
	if tool then
		hum:UnequipTools()
	end
	return t
end
function Control.reset() -- retry, restart, new character: everything is normal again, only an open menu stays
	stowed, home, Control.pace, Control.slow = nil, nil, nil, 1
	for i = #held, 1, -1 do
		if held[i].who ~= "menu" then
			drop(held[i], true)
		end
	end
	settle()
end

local function angles(cf)
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
end
RunService:BindToRenderStep("ControlBefore", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = workspace.CurrentCamera
	if leant then
		camera.CFrame *= leant:Inverse()
		leant = nil
	end
	before = camera.CFrame
end)
RunService:BindToRenderStep("ControlLean", Enum.RenderPriority.Camera.Value + 4, function()
	local sum = Vector3.zero
	for _, turn in pairs(leans) do
		sum += turn
	end
	sum *= Control.shake
	if sum.Magnitude > 0.002 and not owner.camera and not home then
		leant = CFrame.Angles(math.rad(sum.X), math.rad(sum.Y), math.rad(sum.Z))
		workspace.CurrentCamera.CFrame *= leant
	end
end)
RunService:BindToRenderStep("ControlCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local t = owner.camera
	if t or home then
		took = true
		if camera.CameraType ~= SCRIPTED then
			camera.CameraType = SCRIPTED
		end
		for x in pairs(mine) do
			if x.LocalTransparencyModifier ~= 1 then
				x.LocalTransparencyModifier = 1
			end
		end
	end
	if t then -- set anew every frame: what others put on top of it can not pile up
		local cf, fov
		if t.cam then
			cf, fov = t.cam(dt)
		end
		t.view = cf or t.view or before
		camera.CFrame, camera.FieldOfView = t.view, fov or 70
		camera.Focus = t.view * CFrame.new(0, 0, -8) -- lamps are only drawn around the focus, and it does not move by itself with a scripted camera
	elseif home then
		home.t += dt
		local u = home.T > 0 and math.clamp(home.t / home.T, 0, 1) or 1
		camera.CFrame = home.from:Lerp(Control.eye(home.look), u * u * (3 - 2 * u))
		camera.Focus = camera.CFrame * CFrame.new(0, 0, -8)
		if u >= 1 then
			home = nil
		end
	elseif took then
		took = false
		camera.CFrame = before -- one frame in between, then Roblox's camera goes on from exactly this view
		camera.CameraType = CUSTOM
	else
		local k = owner.look and 0 or Control.lookSpeed * Control.slow
		if k ~= 1 or turnYaw ~= 0 or turnPitch ~= 0 then
			local y0, p0 = angles(before)
			local y1, p1 = angles(camera.CFrame)
			local yaw = y0 + ((y1 - y0 + math.pi) % (2 * math.pi) - math.pi) * k
			local pitch = p0 + (p1 - p0) * k
			if not owner.look then
				yaw, pitch = yaw + math.rad(turnYaw), pitch + math.rad(turnPitch)
			end
			pitch = math.clamp(pitch, -1.39, 1.39)
			camera.CFrame = Control.eye((CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector)
		else
			local root, hum = body()
			if root and hum then
				local d = (root.CFrame * (Vector3.new(0, 1.5, 0) + hum.CameraOffset) - camera.CFrame.Position):Dot(camera.CFrame.LookVector)
				back = d > -0.1 and d < 1.5 and d or back
			end
		end
	end
	turnYaw, turnPitch = 0, 0
end)
RunService.Heartbeat:Connect(function(dt)
	for _, t in ipairs(held) do
		t.age += math.min(dt, 0.1) -- film and takedown count the same way
	end
	for _, t in ipairs(held) do
		if t.age > t.longest then
			warn(string.format("Control: %s never gave it back (%.1f s, beat %s)", t.name, t.age, tostring(workspace:GetAttribute("Beat"))))
			if t.lost then
				task.spawn(t.lost)
			end
			t:free()
			break
		end
	end
end)
player.CharacterAdded:Connect(function(c)
	collect(c)
	Control.reset()
end)

return Control
