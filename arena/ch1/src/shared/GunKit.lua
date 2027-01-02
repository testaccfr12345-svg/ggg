-- THE HIT: what every gun in my hand needs besides its own motion (ReplicatedStorage.GunKit, only on the client). The guns themselves: AKClient, UziClient, ShotgunClient,
-- PistolClient, DeagleClient, AWMClient, M4Client. The knife uses the trigger part.
-- TRIGGER  Kit.may() -> may he shoot and reload now: nobody has "act" in Control, no pause, the gun does not point at somebody with the attribute Spare
--          Kit.spare(reach) -> true while the gun points at a person who is not to be shot (civilians, story people). reach = studs, 30 when not given. Kit.onLock(fn): somebody took the trigger, let go of it
--          Kit.oneHand() -> nil · "bag" the left hand carries something (flag carry of the map), it only comes for the magazine · "busy" it can not come at all (attribute OneHand of the player,
--          somebody else draws it): the pistol stands in the right hand alone and is loaded below the picture
-- CLOCK    Kit.now() = os.clock() without the time in which the pause lay over the game, so a reload goes on where it stood
-- ROUNDS   Kit.carry(S, o): hooks all tools with a name in o.names, in the bag and in the hand, now and in every new life. Every single Tool has its own rounds.
--          The server says where to start (Tool attribute Load = Vector3(magazine, with him, new number), -1 = the gun's own) and adds found ones (More = Vector2(rounds, new number)),
--          the gun writes what is left (Left = Vector2(magazine, with him)). S.ammo, S.reserve = the rounds of the tool in the hand
--          o = { names, mag, reserve, up(tool), down(tool), gone() = a new life begins: away at once, stop() = other rounds came in: a reload that runs is over, show() }
--          Kit.show(S, name, mag): the numbers go to the screen and back to the Tool · Kit.fill(S, mag): a new magazine is in, nothing of the old one is lost, the round in the chamber stays
-- BUTTONS  Kit.buttons({ out() = this gun is in the hand, down(), up(), reload(), aim(on or nil) }): mouse buttons, R and L2 are read here, fingers and the rest of the pad come through the events
--          of HitHUD (FireDown FireUp ReloadPressed AimPressed). aim(nil) = the other way round (a tap)
-- BULLET   Kit.bend(eye CFrame) -> the same, turned a little by the help with aiming · Kit.cast(from, way) -> RaycastResult · Kit.man(part) -> model, humanoid or nil
--          Kit.shot(G, from, dir): one bullet, says it to GunHit or leaves its mark on the wall · Kit.mark(hit, small, dir): only the mark, sparks on a car
-- FRAME    Kit.step(name, fn): every frame at 203, after the eyes (201) and the legs (202), before the leans (204) and the smoke (205). Stands still in the pause
-- THINGS   Kit.loose() -> folder for things that lie around (magazines)
local Kit = {}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local UIS = game:GetService("UserInputService")
local Control = require(RS:WaitForChild("Control"))
local Settings = require(RS:WaitForChild("Settings"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Fx = require(RS:WaitForChild("GunFx"))
local GunHit = require(RS:WaitForChild("GunHit"))
local player = Players.LocalPlayer
local FRAME = Enum.RenderPriority.Camera.Value + 3

-- ===== clock =====
local lost, since = 0, nil -- seconds the pause took so far, when the one that runs began
local function still()
	local s = Control.still ~= nil and Control.still()
	if s and not since then
		since = os.clock()
	elseif not s and since then
		lost += os.clock() - since
		since = nil
	end
	return s
end
function Kit.now()
	still()
	return (since or os.clock()) - lost
end
local eye -- how the picture was when the last gun was put into it
function Kit.step(name, fn)
	RunService:BindToRenderStep(name, FRAME, function(dt)
		if not still() then
			fn(dt)
			eye = workspace.CurrentCamera.CFrame
		end
	end)
end
-- In the pause nobody moves a gun, but he may fall or ride on: then it stays where it was in the picture
local kept = {}
RunService:BindToRenderStep("GunPause", FRAME, function()
	if not still() then
		if next(kept) then
			table.clear(kept)
		end
		return
	end
	local camera = workspace.CurrentCamera
	if not next(kept) and eye then
		for _, m in ipairs(camera:GetChildren()) do
			for _, p in ipairs(m:IsA("Model") and m:GetDescendants() or {}) do
				if p:IsA("BasePart") and p.Anchored then
					kept[p] = eye:ToObjectSpace(p.CFrame)
				end
			end
		end
	end
	for p, at in pairs(kept) do
		p.CFrame = camera.CFrame * at
	end
end)

-- ===== the way of a bullet =====
local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local asked = 0
local function group() -- eyes and bullets look through fences and through walls that are only there for the player
	if asked < 30 then -- the group may come a moment after me
		local ok, there = pcall(PhysicsService.IsCollisionGroupRegistered, PhysicsService, "Sight")
		asked += 1
		if ok and there then
			asked, rays.CollisionGroup = 30, "Sight"
		end
	end
end
function Kit.loose()
	local f = workspace:FindFirstChild("Loose")
	if not f then
		f = Instance.new("Folder")
		f.Name, f.Parent = "Loose", workspace
	end
	return f
end
local function leaveOut(more)
	group()
	local camera = workspace.CurrentCamera
	rays.FilterDescendantsInstances = { camera, Kit.loose(), player.Character or camera, more }
end
function Kit.cast(from, way, more)
	leaveOut(more)
	return workspace:Raycast(from, way, rays)
end
function Kit.man(part) -- a hat, a bag or a gun can be a Model of its own: the first Model above it with a Humanoid counts
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			return m, hum
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end
local AimHelp
task.spawn(function()
	local m = RS:WaitForChild("AimHelp", 20)
	AimHelp = m and require(m)
end)
function Kit.bend(eye) -- once per shot, before the spread
	if AimHelp and AimHelp.bend then
		local dir = AimHelp.bend(eye.Position, eye.LookVector)
		if dir ~= eye.LookVector then
			return CFrame.lookAt(eye.Position, eye.Position + dir, eye.UpVector)
		end
	end
	return eye
end
local Flames
function Kit.mark(hit, small, dir) -- a bullet in something that is no man. The sheet metal of a car sprays sparks as well
	Fx.hit(hit, small, dir)
	local part = hit.Instance
	if small or hit.Material == Enum.Material.Glass or part:IsA("Terrain") or part.Name:sub(1, 5) == "Wheel" then
		return
	end
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChild("WheelFL") then
			local f = Flames == nil and RS:FindFirstChild("Flames")
			Flames = Flames or f and require(f) or nil
			if Flames then
				Flames.metal(hit, dir, { car = part.AssemblyLinearVelocity })
			end
			return
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
end
function Kit.shot(G, from, dir)
	local left, skip, at = G.Range, nil, from -- the server wants to know where the eye was, also for the second man
	for _ = 1, G.Pierce or 1 do
		local hit = Kit.cast(at, dir * left, skip)
		if not hit then
			return
		end
		local model, hum = Kit.man(hit.Instance)
		if not hum then
			Kit.mark(hit, false, dir)
			return
		end
		GunHit.send(G, model, hum, { hit }, from, dir)
		left -= hit.Distance
		at, skip = hit.Position, model
		if left <= 1 then
			return
		end
	end
end

-- ===== people nobody shoots at =====
local FAR = 30
local spareAt, spareNow = -1, false
function Kit.spare(reach)
	local now = os.clock()
	if now - spareAt < 0.07 then -- fourteen looks a second are enough
		return spareNow
	end
	spareAt, spareNow = now, false
	local eye = workspace.CurrentCamera.CFrame
	leaveOut()
	local hit = workspace:Spherecast(eye.Position, 0.55, eye.LookVector * (reach or FAR), rays)
	local m = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while m do
		if m:GetAttribute("Spare") == true then
			spareNow = true
			break
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return spareNow
end
function Kit.oneHand()
	if player:GetAttribute("OneHand") then
		return "busy"
	end
	local name = workspace:GetAttribute("MapReady")
	local map = name and workspace:FindFirstChild(name)
	return map and map:GetAttribute("F_carry") and "bag" or nil
end
function Kit.may()
	return Control.free("act") and not still() and not (spareNow and os.clock() - spareAt < 0.3)
end
function Kit.onLock(fn)
	Control.onChange(function(thing, who)
		if thing == "act" and who ~= "play" then
			fn()
		end
	end)
end

-- ===== buttons =====
function Kit.buttons(o)
	local function down()
		if o.out() and Kit.may() and not player:GetAttribute("NoFire") then -- a mission says: not at that
			o.down()
		end
	end
	local function up()
		if o.up then
			o.up()
		end
	end
	local function reload()
		if o.out() and Kit.may() then
			o.reload()
		end
	end
	local function aim(on)
		if o.aim and o.out() then
			o.aim(on)
		end
	end
	UIS.InputBegan:Connect(function(i, typed)
		if typed then
			return
		elseif i.UserInputType == Enum.UserInputType.MouseButton1 then
			down()
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.KeyCode == Enum.KeyCode.ButtonL2 then
			aim(true)
		elseif i.KeyCode == Enum.KeyCode.R then
			reload()
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			up()
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.KeyCode == Enum.KeyCode.ButtonL2 then
			aim(false)
		end
	end)
	task.spawn(function()
		local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
		if not hud then
			return
		end
		hud:WaitForChild("FireDown").Event:Connect(down)
		hud:WaitForChild("FireUp").Event:Connect(up)
		hud:WaitForChild("ReloadPressed").Event:Connect(reload)
		if o.aim then
			local a = hud:WaitForChild("AimPressed", 60)
			if a then
				a.Event:Connect(aim)
			end
		end
	end)
	Kit.onLock(up)
end

-- ===== rounds and tools =====
local boxes = setmetatable({}, { __mode = "k" }) -- Tool -> { ammo, reserve }
function Kit.show(S, name, mag)
	local box = S.item and boxes[S.item]
	if box then
		box.ammo, box.reserve = S.ammo, S.reserve
		S.item:SetAttribute("Left", Vector2.new(S.ammo, S.reserve))
	end
	if S.equipped then
		player:SetAttribute("GunName", name)
		player:SetAttribute("Ammo", S.ammo)
		player:SetAttribute("AmmoReserve", S.reserve)
		player:SetAttribute("AmmoMax", mag)
	elseif player:GetAttribute("GunName") == name then
		player:SetAttribute("GunName", nil)
	end
end
function Kit.fill(S, mag)
	local one = S.ammo > 0 and 1 or 0
	local all = S.ammo - one + S.reserve
	local new = math.min(mag, all)
	S.ammo, S.reserve = one + new, all - new
end
function Kit.carry(S, o)
	local function hook(tool)
		if not tool:IsA("Tool") or o.names[tool.Name] == nil or boxes[tool] then
			return
		end
		local box = { ammo = o.mag, reserve = o.reserve }
		boxes[tool] = box
		local function tell() -- the numbers of the box go to the gun in the hand, or only to the Tool in the bag
			if S.item == tool then
				S.ammo, S.reserve = box.ammo, box.reserve
				o.show()
			else
				tool:SetAttribute("Left", Vector2.new(box.ammo, box.reserve))
			end
		end
		local function load()
			local l = tool:GetAttribute("Load")
			box.ammo, box.reserve = l and l.X >= 0 and l.X or o.mag, l and l.Y >= 0 and l.Y or o.reserve
			if S.item == tool then
				o.stop()
			end
			tell()
		end
		local function up()
			if tool.Parent ~= player.Character then
				return
			end
			S.item = tool
			S.ammo, S.reserve = box.ammo, box.reserve
			o.up(tool)
		end
		load()
		tool:GetAttributeChangedSignal("Load"):Connect(load)
		tool:GetAttributeChangedSignal("More"):Connect(function()
			box.reserve += tool:GetAttribute("More").X
			tell()
		end)
		tool.Equipped:Connect(up)
		tool.Unequipped:Connect(function()
			o.down(tool)
		end)
		up() -- it was in the hand before anybody listened
	end
	local function watch(place) -- the bag or his body: what is in it and what comes
		place.ChildAdded:Connect(hook)
		for _, x in ipairs(place:GetChildren()) do
			hook(x)
		end
	end
	local function life(char)
		o.gone()
		watch(char)
	end
	player.CharacterAdded:Connect(life)
	player.ChildAdded:Connect(function(x) -- every life has a new bag
		if x:IsA("Backpack") then
			watch(x)
		end
	end)
	local bag = player:FindFirstChildOfClass("Backpack")
	if bag then
		watch(bag)
	end
	if player.Character then
		life(player.Character)
	end
end

local function shake(v) -- setting "camera shake": the kicks and knocks the head feels
	Motion.shake = math.clamp((tonumber(v) or 10) / 10, 0, 1)
end
shake(Settings.get("shake"))
Settings.changed("shake", shake)

return Kit
