-- THE HIT: grabbing a man from behind, server side (ServerScriptService). The client shows it, this script holds his brain, ends him or gives him back.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Hub = require(game:GetService("ServerScriptService"):WaitForChild("EnemyHub"))
local Rules = require(RS:WaitForChild("GameRules"))

local remote = RS:FindFirstChild("TakedownRemote") or Instance.new("RemoteEvent") -- (Takedown is the module)
remote.Name, remote.Parent = "TakedownRemote", RS

local REACH = 9 -- root to root. The button is there up to 4.5, the rest is the way of the message while both walk
local LONGEST = 8 -- then he is given back, whatever happened to the client
local SHORTEST = { choke = 1.4, knife = 0.4 } -- nobody is finished faster than this
local DAZED = 1.2
local LIMBS = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local HUNTS = { alert = true, warn = true, combat = true }
local SWITCH = { choke = "Choke", knife = "KnifeKill" } -- "off" in GameRules counts here too, not only for the button

pcall(function() -- the player may not bump into the man he holds. Never CanCollide = false on a living man: his Humanoid switches it on again
	PhysicsService:RegisterCollisionGroup("Held")
end)
pcall(function()
	PhysicsService:RegisterCollisionGroup("Players")
end)
PhysicsService:CollisionGroupSetCollidable("Held", "Players", false)

-- the row of tools shows only three on a phone, the rest hides in the bag. A knife that was put in last would never be found: it gets place three
local bag = game:GetService("StarterPack")
local blade = bag:FindFirstChild("Knife")
if blade then
	blade.RequiresHandle, blade.CanBeDropped = false, false -- it has no handle: Equipped would never fire
	local tools = bag:GetChildren()
	if table.find(tools, blade) > 3 then
		table.remove(tools, table.find(tools, blade))
		for i = 3, #tools do -- behind the knife
			tools[i].Parent = nil
			tools[i].Parent = bag
		end
	end
end

local holds = {} -- player -> { model, kind, at, groups }
local seen = setmetatable({}, { __mode = "k" }) -- model -> when he began to hunt
local function watch(m, s)
	if not HUNTS[s] then
		seen[m] = nil
	elseif not seen[m] then
		seen[m] = Hub.now()
	end
end
Hub.Alarm:Connect(watch)

local function good(v) -- a place that is a real place
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5
end
local function group(h, on)
	for _, n in ipairs(LIMBS) do
		local p = h.model:FindFirstChild(n)
		if p then
			if on then
				h.groups[n] = p.CollisionGroup
				p.CollisionGroup = "Held"
			else
				p.CollisionGroup = h.groups[n] or "Default"
			end
		end
	end
end
local function done(player) -- nobody in his arms any more
	local h = holds[player]
	holds[player] = nil
	player:SetAttribute("Takes", nil)
	return h
end
local function release(player, place)
	local h = done(player)
	if not h or not h.model.Parent then
		return
	end
	local m, root = h.model, h.model:FindFirstChild("HumanoidRootPart")
	if root and typeof(place) == "CFrame" and good(place.Position) and (place.Position - root.Position).Magnitude < 8 then
		local look = place.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.1 then
			root.CFrame = CFrame.lookAt(place.Position, place.Position + look)
		end
	end
	group(h, false)
	m:SetAttribute("Stun", Hub.now() + DAZED)
	Hub.hold(m, false)
end

local function may(player, m, kind)
	if holds[player] or type(kind) ~= "string" or not SWITCH[kind] or Rules[SWITCH[kind]] == "off" or typeof(m) ~= "Instance" or not m:IsA("Model") or m.Parent ~= workspace:FindFirstChild("Enemies") then
		return false
	end
	local c = player.Character
	local me, my = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	local root, hum = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
	if not (me and my and root and hum) or my.Health <= 0 or hum.Health <= 0 or m:GetAttribute("Dead") or m:GetAttribute("NoGrab") or Hub.held(m) then
		return false
	end
	local pack = player:FindFirstChild("Backpack")
	if kind == "knife" and not (c:FindFirstChild("Knife") or pack and pack:FindFirstChild("Knife")) then -- he has none
		return false
	end
	local way = me.Position - root.Position
	if not (way.Magnitude <= REACH) then
		return false
	end
	-- from behind. He may have begun to turn while the message was on its way, so only a man who really faces him and hunts him for a while is a no
	way *= Vector3.new(1, 0, 1)
	local facing = way.Magnitude > 0.1 and way.Unit:Dot(root.CFrame.LookVector) or -1
	return facing < 0.2 or Hub.now() - (seen[m] or Hub.now()) < 1.8
end

local calls = {} -- player -> { how many are left, when }: a phone sends about three a second, more than ten is no phone
local function tooMany(player)
	local b, now = calls[player] or { 20, 0 }, os.clock()
	calls[player] = b
	b[1], b[2] = math.min(20, b[1] + (now - b[2]) * 10) - 1, now
	if b[1] < 0 then
		b[1] = 0
	end
	return b[1] <= 0
end
remote.OnServerEvent:Connect(function(player, what, m, kind, place)
	if tooMany(player) then
		return
	end
	if what == "behind" then -- the button is there: he makes no sound for a moment
		player:SetAttribute("BehindAt", Hub.now())
	elseif what == "start" then
		if not may(player, m, kind) then
			remote:FireClient(player, "no", m)
			return
		end
		local h = { model = m, kind = kind, at = Hub.now(), groups = {} }
		if not Hub.hold(m, true) then
			remote:FireClient(player, "no", m)
			return
		end
		holds[player] = h
		m:SetAttribute("Duel", nil) -- out of a fist fight, too
		group(h, true)
		player:SetAttribute("Takes", kind == "knife" and 0 or 0.5)
		if kind == "knife" then
			task.delay(0.8, function()
				if holds[player] == h then
					player:SetAttribute("Takes", 0.5)
				end
			end)
		end
	elseif what == "end" then
		local h = holds[player]
		if not h or h.model ~= m or Hub.now() - h.at < SHORTEST[h.kind] then
			return
		end
		done(player)
		local root, hum = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChildOfClass("Humanoid")
		if not m.Parent or not root or not hum then
			return
		end
		m:SetAttribute("Lies", good(place) and (place - root.Position).Magnitude < 10 and place or root.Position - Vector3.new(0, 2, 0))
		m:SetAttribute("Killed", h.kind)
		hum.Health = 0
		task.delay(0.2, function() -- should the engine not say Died for an anchored man
			if m.Parent and not m:GetAttribute("Dead") then
				Hub.gone(m, h.kind)
			end
		end)
	elseif what == "free" then
		local h = holds[player]
		if h and h.model == m then
			release(player, kind)
		end
	end
end)

local acc = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	for player, h in pairs(holds) do
		if not h.model.Parent then
			done(player)
		elseif Hub.now() - h.at > LONGEST then
			local m = h.model
			release(player)
			remote:FireClient(player, "no", m)
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	release(player)
	calls[player] = nil
end)
