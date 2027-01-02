-- RaftRiderClient (StarterPlayerScripts, LocalScript) - players standing on a sailing raft, drawn ON it on every screen
-- (2026-12-06, user video 16_15_00: "make the boats all share one boat ... when the player got laggy and switched apps
-- (he's on phone) ... you can see how he's going back and forth").
-- Each screen has the raft where its own physics (or the one running it) puts it - but another player standing on it
-- came in as where they stood in the WORLD a lag ago: with the raft sailing on under them they slid back and forth over
-- the deck, the more the laggier they were. So:
--   * your own player, standing on a raft under way ("Raft" tag - or on something built on it): where you stand on it
--     (in its RootPart's space) goes to the server 10 times a second (ReplicatedStorage.RaftRider), which passes it on
--   * everyone else standing on one: drawn just before each frame at that spot on the raft as THIS screen has it
--     (eased, so their walking stays smooth) - for a frozen screen (phone app in the background) their last spot, still
--     on the raft, till they're back
-- Seated players (the helm) ride with the raft already; a moored raft is anchored - the same on every screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local remote = ReplicatedStorage:WaitForChild("RaftRider")
local player = Players.LocalPlayer

local SEND_EVERY = 0.1
local DOWN = 12 -- (studs it looks under your feet for the deck - jumping on it still counts)

-- the raft a part belongs to: the raft itself, or a build on it (OnRaft = its RaftId)
local function raftOf(inst)
	local a = inst
	while a and a ~= workspace do
		if CollectionService:HasTag(a, "Raft") or CollectionService:HasTag(a, "PaddleRaft") then
			return a -- (the big raft, or the small log raft - 2026-12-06)
		end
		local id = a:GetAttribute("OnRaft") or a:GetAttribute("Raft")
		if id ~= nil then
			for _, r in ipairs(CollectionService:GetTagged("Raft")) do
				if r:GetAttribute("RaftId") == id then
					return r
				end
			end
			return nil
		end
		a = a.Parent
	end
	return nil
end
local function sailing(model)
	return model and model.Parent and model:GetAttribute("Moored") ~= true
		and (model:FindFirstChild("RootPart") or model:FindFirstChild("RaftRoot"))
end

-- ---- yours: where you stand on it, to the others
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
local sendT, wasOn = 0, 0
RunService.Heartbeat:Connect(function(dt)
	sendT -= dt
	if sendT > 0 then
		return
	end
	sendT = SEND_EVERY
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local on, root
	if hrp and hum and hum.Health > 0 and not hum.SeatPart then
		params.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -DOWN, 0), params)
		on = hit and raftOf(hit.Instance)
		root = sailing(on)
	end
	if root then
		remote:FireServer(on, root.CFrame:ToObjectSpace(hrp.CFrame))
		wasOn = 3
	elseif wasOn > 0 then
		-- (off it: told a few times - these messages may be dropped)
		wasOn -= 1
		remote:FireServer(nil)
	end
end)

-- ---- theirs: drawn on the raft as this screen has it
local riders = {} -- [player] = { model, rel, shown, t }
remote.OnClientEvent:Connect(function(pl, model, rel)
	if typeof(pl) ~= "Instance" or pl == player then
		return
	end
	if typeof(model) == "Instance" and typeof(rel) == "CFrame" then
		local r = riders[pl]
		if not r or r.model ~= model then
			r = { model = model }
			riders[pl] = r
		end
		r.rel, r.t = rel, os.clock()
	else
		riders[pl] = nil
	end
end)
Players.PlayerRemoving:Connect(function(pl)
	riders[pl] = nil
end)
RunService.PreRender:Connect(function(dt)
	for pl, r in pairs(riders) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = sailing(r.model)
		if not (hrp and hum and hum.Health > 0 and root) or hum.SeatPart then
			riders[pl] = nil
			continue
		end
		-- (not heard from for a while and their character far from it here: they've gone - jumped off, respawned)
		if os.clock() - r.t > 3 and (hrp.Position - root.Position).Magnitude > 80 then
			riders[pl] = nil
			continue
		end
		r.shown = r.shown and r.shown:Lerp(r.rel, 1 - math.exp(-14 * dt)) or r.rel
		hrp.CFrame = root.CFrame * r.shown -- (the whole character with it - only here, only for drawing)
	end
end)
