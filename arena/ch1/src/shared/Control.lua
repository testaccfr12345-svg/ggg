-- THE HIT: who owns the camera, the look, the legs, the buttons, the arms and the HUD (ReplicatedStorage.Control, only on the client).
-- Everybody asks here, nobody takes anything behind somebody's back, and everything comes back by itself.
--
-- THINGS   camera · look (turning the view) · move (walk, run, jump) · act (fire, reload, use, swap) · arms (what is seen of him, the tool in his hand) · hud
-- TOKEN    t = Control.take(who, things, opts) -> token, or nil when somebody just as or more important has one of them: then do nothing at all
--   who    ride 10, talk 15, pickup 20, read 30, puzzle 35, takedown 40, down 60, scene 70, menu 90 (the higher one wins, same rank: the one who has it keeps it)
--   opts   tag = what it is for ("choke", "intro", "phone"), for the warning
--          cam = function(dt) -> CFrame, field of view (asked every frame while the camera is yours)
--          lost = function() (somebody more important took over, or it took too long: stop now) · keep = true leaves the tool in the hand · noStick = true hides the thumbstick
--          longest = seconds that were really drawn, then it is taken away (pickup 6, read 120, puzzle 180, takedown 9, scene 240) · pace = he walks at most so fast while it lives, no running
--          stay = true: somebody more important does not end me. I sleep below him and go on afterwards (the lock of a talk, a ride)
--          over = true: only for the pause. Everybody below sleeps, his picture stands still, and goes on afterwards. Nobody is lost
--          asleep = function(on) (I sleep now / I go on) · wait = seconds: yields until it can be had (a scene that begins while the pause is open)
--   t:has(thing) · t:free({ look = direction he looks afterwards, blend = seconds back to his eyes, tool = name | false = empty hands | nothing = what he had })
-- ASK      Control.reach() -> may he take and open things (also in the peace of a mission, where act is not free) · Control.free(thing) · owner(thing) -> who or "play" · may(who, things) · still() = the pause lies over everything · armsReady() · eye(look) -> CFrame of his eyes
--          onChange(function(thing, who) end) after every change of an owner. It gives back a function that ends it
-- LEGS     Control.speed(wanted) -> what he may walk now, 0 without legs · mayRun() · mayJump() · Control.pace = at most so fast, for somebody without a token (nil = as always)
-- VIEW     Control.turn(yaw, pitch) degrees, for good · drag(dx, dy) a finger on a button went so many points: the view turns as with Roblox's own look finger
--          face(direction, seconds) his eyes go there · lean(name, degrees or nil) small turns on top (a blow), never in the aim · lens(degrees or nil, seconds) another field of view, the look slows down with it
--          zoom() -> 1 without a lens, smaller with one · Control.lookSpeed, Control.shake = settings · Control.slow = aim help, written every frame
-- HANDS    Control.hand(name | Tool | false) · reset() a new start: everything is normal again
local Control = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local RANK = { ride = 10, talk = 15, pickup = 20, read = 30, puzzle = 35, takedown = 40, down = 60, scene = 70, menu = 90 }
local LONGEST = { pickup = 6, read = 120, puzzle = 180, takedown = 9, scene = 240 } -- then it is given back even if its script broke: the player can never be stuck
local THINGS = { "camera", "look", "move", "act", "arms", "hud" }
local CUSTOM, SCRIPTED = Enum.CameraType.Custom, Enum.CameraType.Scriptable
local FOV = 70

Control.lookSpeed = 1 -- setting "look speed", 1 = like Roblox
Control.slow = 1 -- aim help: factor on every look by finger or stick right now
Control.shake = 1 -- setting "camera shake": 0 to 1
Control.pace = nil

local held = {} -- all tokens that are alive, highest rank first
local owner = {} -- thing -> token, nil = the normal game ("play")
local frozen = false -- the pause lies over everything
local listeners = {}
local stowed -- the tool that was put away for somebody
local back = 0.5 -- how far the first person camera sits behind the head, measured while playing
local before = workspace.CurrentCamera.CFrame -- the view just before Roblox's own camera moved it in this frame
local home -- the way from somebody's camera back to the player's eyes
local took = false -- we switched Roblox's camera off
local turnYaw, turnPitch = 0, 0 -- asked for since the last frame
local leans, leant = {}, nil
local lens = nil -- { from, to, t, T }
local narrow = 1 -- how much slower the look is through the lens
local function body()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid"), c
end

-- ===== asking =====
function Control.owner(thing)
	return owner[thing] and owner[thing].who or "play"
end
function Control.free(thing) -- true = the normal game may use it
	return owner[thing] == nil
end
function Control.reach() -- he may take and open things: nobody has his hands, or only the peace of a mission (no gun, no fist)
	return owner.act == nil or owner.act.tag == "peace"
end
function Control.still()
	return frozen
end
function Control.may(who, things) -- could he have them right now?
	local rank = assert(RANK[who], "Control: nobody is called " .. tostring(who))
	for _, thing in ipairs(things) do
		local o = owner[thing]
		if o and RANK[o.who] >= rank then
			return false
		end
	end
	return true
end
function Control.onChange(fn)
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end
function Control.armsReady() -- the gun or the knife is out of the picture
	return not player:GetAttribute("Holding")
end
function Control.eye(look) -- where the first person camera is when the player looks this way
	local root, hum = body()
	if not (root and hum) then
		return workspace.CurrentCamera.CFrame
	end
	local at = root.CFrame * (Vector3.new(0, 1.5, 0) + hum.CameraOffset) - look * back
	return CFrame.lookAt(at, at + look)
end

-- ===== legs: PlayerController asks every frame =====
local function slowest() -- the smallest pace somebody set, nil = nobody
	local p = Control.pace
	for _, t in ipairs(held) do
		if t.pace and not t.sleeps then
			p = math.min(p or t.pace, t.pace)
		end
	end
	return p
end
function Control.speed(wanted)
	if owner.move or frozen then
		return 0
	end
	local p = slowest()
	return p and math.min(wanted, p) or wanted
end
function Control.mayRun()
	return not owner.move and not frozen and not Control.winded and slowest() == nil -- winded: out of breath (HitHUD)
end
function Control.mayJump()
	return not owner.move and not owner.act and not frozen
end

-- ===== the view =====
function Control.turn(yaw, pitch) -- the view that softly follows a man: degrees since the last frame, yaw + = left, pitch + = up
	turnYaw, turnPitch = turnYaw + yaw, turnPitch + pitch
end
function Control.drag(dx, dy) -- the numbers of Roblox's own look finger: 1 and 0.66 degrees per point, up and down less the farther he looks up or down
	local k = Control.lookSpeed * Control.slow * narrow
	local pitch = math.asin(math.clamp(workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1))
	local v = -0.66 * dy
	if v * pitch > 0 then
		v *= 0.25 + 0.75 * (1 - (2 * math.abs(pitch) / math.pi) ^ 0.75)
	end
	Control.turn(-dx * k, v * k)
end
function Control.lean(name, turn) -- turn = degrees (pitch, yaw, roll). Everybody gives his own under his name, they are added up once and taken off again before Roblox's camera reads its picture back
	leans[name] = turn
end
function Control.lens(fov, seconds)
	local now = workspace.CurrentCamera.FieldOfView
	if fov == nil and not lens then
		return
	end
	lens = { from = lens and lens.now or now, to = fov or FOV, t = 0, T = seconds or 0, now = lens and lens.now or now, ends = fov == nil }
end
function Control.zoom() -- how much narrower the picture is right now
	return narrow
end
local function flatten(v) -- nobody looks straight up or down
	return Vector3.new(v.X, math.clamp(v.Y, -0.98, 0.98), v.Z).Unit
end
function Control.face(look, seconds)
	if not owner.camera then
		home = { from = workspace.CurrentCamera.CFrame, look = flatten(look.Unit), t = 0, T = seconds or 0 }
	end
end

-- his own body. Roblox hides it in first person, but that script sleeps while somebody else has the camera: then we do it, or he stands in the film as a third man
local mine = {} -- parts and pictures of his character, tools left out
local function put(tool) -- somebody has his arms: a tool that comes into the hand now (a key, the wheel, the server) goes away again and is given back afterwards
	local t = owner.arms
	if not t or tool == t.kept then
		return
	end
	stowed = t.kept and stowed or tool
	task.defer(function() -- not inside of Equipped
		local _, hum, c = body()
		if hum and owner.arms and tool.Parent == c then
			if owner.arms.kept and owner.arms.kept:IsDescendantOf(player) then
				hum:EquipTool(owner.arms.kept)
			else
				hum:UnequipTools()
			end
		end
	end)
end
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
	c.ChildAdded:Connect(function(x)
		if x:IsA("Tool") then
			put(x)
		end
	end)
end
if player.Character then
	collect(player.Character)
end

-- ===== who has what now? Tell everybody =====
local function settle()
	local now, stick, changed, told = {}, true, {}, {}
	frozen = held[1] ~= nil and held[1].over == true
	for i, t in ipairs(held) do
		stick = stick and not t.noStick
		local sleeps = frozen and i > 1
		for _, thing in ipairs(t.things) do
			if now[thing] then
				sleeps = true
			else
				now[thing] = t
			end
		end
		if sleeps ~= (t.sleeps == true) then
			t.sleeps = sleeps
			if t.asleep then
				table.insert(told, t)
			end
		end
	end
	for _, thing in ipairs(THINGS) do
		if now[thing] ~= owner[thing] then
			local a, b = owner[thing], now[thing]
			owner[thing] = b
			if (a and a.who) ~= (b and b.who) then
				table.insert(changed, thing)
			end
		end
	end
	pcall(function()
		if GuiService.TouchControlsEnabled ~= stick then
			GuiService.TouchControlsEnabled = stick
		end
	end)
	for _, t in ipairs(told) do
		task.spawn(t.asleep, t.sleeps)
	end
	for _, thing in ipairs(changed) do
		for _, fn in ipairs(table.clone(listeners)) do
			task.spawn(fn, thing, Control.owner(thing))
		end
	end
	if stowed and not owner.arms then -- the arms are his again: back to what he held
		Control.hand(stowed)
	end
end
-- takes something in the hand: a Tool, the name of one that may still be on its way from the server, or false = empty hands. While somebody has the arms: as soon as they are free
function Control.hand(what)
	if owner.arms then
		stowed = what or nil
		return
	end
	stowed = nil
	task.spawn(function()
		local tool, pack = what, player:FindFirstChild("Backpack")
		if type(what) == "string" then
			local c = player.Character
			tool = c and c:FindFirstChild(what) or pack and pack:WaitForChild(what, 1.5)
		end
		local _, hum = body()
		if not hum or hum.Health <= 0 then
			return
		elseif owner.arms then -- somebody was quicker
			stowed = stowed or tool or nil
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
function Token:free(opts)
	if not self.alive then
		return
	end
	opts = opts or {}
	if owner.arms == self and opts.tool ~= nil then
		stowed = opts.tool or nil
	end
	local cam, empty = owner.camera == self, owner.arms == self and self.kept and opts.tool == false
	drop(self)
	settle()
	if empty then -- the tool he was allowed to keep goes, too
		Control.hand(false)
	end
	if cam and not owner.camera then
		local now = workspace.CurrentCamera.CFrame
		home = { from = now, look = flatten(opts.look or now.LookVector), t = 0, T = opts.blend or 0 }
	end
end

function Control.take(who, things, opts)
	local rank = RANK[who]
	if not Control.may(who, things) then
		local stop = os.clock() + (opts and opts.wait or 0)
		repeat
			if os.clock() >= stop then
				return nil
			end
			task.wait()
		until Control.may(who, things)
	end
	local t = setmetatable({ who = who, things = things, alive = true, age = 0 }, Token)
	for k, v in pairs(opts or {}) do
		t[k] = v
	end
	t.longest = t.longest or LONGEST[who] or math.huge
	t.name = t.tag and who .. ":" .. t.tag or who
	for _, o in ipairs(table.clone(held)) do -- whoever is less important and has one of them: over, or he sleeps
		if not o.stay and not t.over then
			for _, thing in ipairs(o.things) do
				if table.find(things, thing) then
					drop(o, true)
					break
				end
			end
		end
	end
	if not Control.may(who, things) then -- one of the losers took something himself while he heard of it
		settle()
		return nil
	end
	local _, hum, c = body()
	local tool = table.find(things, "arms") and c and c:FindFirstChildOfClass("Tool")
	if tool and t.keep then
		t.kept = tool
	elseif tool then
		stowed = tool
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
	if tool and not t.keep and tool.Parent == c then
		hum:UnequipTools()
	end
	return t
end
function Control.reset() -- retry, restart, new character: everything is normal again, only an open menu stays
	stowed, home, lens, narrow, Control.pace, Control.slow = nil, nil, nil, 1, nil, 1
	turnYaw, turnPitch = 0, 0
	table.clear(leans)
	for _, t in ipairs(table.clone(held)) do
		if t.who ~= "menu" and t.alive then
			drop(t, true)
		end
	end
	settle()
end

-- ===== every frame: 199 before Roblox's camera, 201 the picture, 204 leans and lens =====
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
RunService:BindToRenderStep("ControlLean", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local camera = workspace.CurrentCamera
	local sum = Vector3.zero
	for _, turn in pairs(leans) do
		sum += turn
	end
	sum *= Control.shake
	if sum.Magnitude > 0.002 and not owner.camera and not home then
		leant = CFrame.Angles(math.rad(sum.X), math.rad(sum.Y), math.rad(sum.Z))
		camera.CFrame *= leant
	end
	local l = lens
	if l then
		l.t += frozen and 0 or dt
		local u = l.T > 0 and math.clamp(l.t / l.T, 0, 1) or 1
		l.now = l.from + (l.to - l.from) * u * u * (3 - 2 * u)
		narrow = math.tan(math.rad(l.now) / 2) / math.tan(math.rad(FOV) / 2)
		if not owner.camera then
			camera.FieldOfView = l.now
		end
		if u >= 1 and l.ends then
			lens, narrow = nil, 1
		end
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
		if t.cam and not t.sleeps then
			local ok, cf, fov = xpcall(t.cam, debug.traceback, dt)
			if ok then
				t.view, t.fov = cf or t.view, fov or FOV
			else -- his script broke: he hears of it and the player has his eyes back
				warn("Control: the camera of", t.name, "broke:", cf)
				if t.alive then
					if t.lost then
						task.spawn(t.lost)
					end
					t:free()
				end
				return
			end
		end
		if not t.alive then -- he gave it back in the middle of his own picture
			return
		end
		t.view = t.view or before
		camera.CFrame, camera.FieldOfView = t.view, t.fov or FOV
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
		local k = owner.look and 0 or Control.lookSpeed * Control.slow * narrow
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
	if #held == 0 then
		return
	end
	for _, t in ipairs(held) do
		t.age += t.sleeps and 0 or math.min(dt, 0.1) -- film and takedown count the same way: an hour in another app counts as nothing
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
