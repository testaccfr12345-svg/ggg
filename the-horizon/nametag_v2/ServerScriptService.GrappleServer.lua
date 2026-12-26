-- GrappleServer (Script, ServerScriptService) - 2026-11-29: the grappling hook's server side (GrappleClient does the
-- rest). The player who shoots moves themself (their character is theirs to move); this script only:
--   * checks each report (the Grappling Hook really in their hand, sane numbers, the hit within range of them, not
--     faster than a shot every 0.3 s),
--   * passes it on to everyone else, whose screens draw that player's hook and cable,
--   * shows / hides the hook and string on the crossbow in their hand for everyone (shot: the hook gone, the string
--     straight; loaded again: back).
-- ReplicatedStorage.GrappleEvent (RemoteEvent, made here if missing):
--   client -> server: ("fire", from, dir) ("attach", tip, dir, part?, offset?) ("release") ("loaded")
--   server -> others: (action, player, ...the same)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VM_NAME = "CrossbowGrappleAnim1"
local RANGE = 150 + 60 -- (the hook's range + slack: the player moves while it flies)
local FIRE_GAP = 0.3

local event = ReplicatedStorage:FindFirstChild("GrappleEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "GrappleEvent"
	event.Parent = ReplicatedStorage
end

local lastFire = {}

local function ok3(v)
	return typeof(v) == "Vector3" and v == v and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

-- their Grappling Hook: in the hand (held = true), or in the backpack
local function theirTool(player)
	local character = player.Character
	local t = character and character:FindFirstChildOfClass("Tool")
	if t and t:GetAttribute("ViewModel") == VM_NAME then
		return t, true
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, x in ipairs(backpack:GetChildren()) do
			if x:IsA("Tool") and x:GetAttribute("ViewModel") == VM_NAME then
				return x, false
			end
		end
	end
	return nil, false
end

-- the crossbow in the hand, loaded (the hook on the rail, the string cocked) or not
local function showLoaded(tool, loaded)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") then
			if p:GetAttribute("GrappleHookPart") or p:GetAttribute("GrappleCockedString") then
				p.Transparency = loaded and 0 or 1
			elseif p:GetAttribute("GrappleRestString") then
				p.Transparency = loaded and 1 or 0
			end
		end
	end
end

local function relay(sender, ...)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= sender then
			event:FireClient(p, ...)
		end
	end
end

-- (every message is passed on to every screen: at most 12 a second each - a flood of them made sounds pile up
-- everywhere, 2026-11-30)
local budget = {}
event.OnServerEvent:Connect(function(player, action, a, b, c, d)
	local now0 = os.clock()
	local bk = budget[player]
	if not bk or now0 - bk.t > 1 then
		bk = { t = now0, n = 0 }
		budget[player] = bk
	end
	bk.n += 1
	if bk.n > 12 then
		return
	end
	local tool, held = theirTool(player)
	if action == "release" then
		relay(player, "release", player)
		return
	elseif action == "loaded" then
		if tool then
			showLoaded(tool, true)
		end
		relay(player, "loaded", player)
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (tool and held and root) then
		return
	end
	if action == "fire" then
		local now = os.clock()
		if lastFire[player] and now - lastFire[player] < FIRE_GAP then
			return
		end
		if not (ok3(a) and ok3(b)) or not ((a - root.Position).Magnitude <= 15) or not (b.Magnitude > 0.5 and b.Magnitude < 1.5) then
			return
		end
		lastFire[player] = now
		showLoaded(tool, false)
		relay(player, "fire", player, a, b.Unit)
	elseif action == "attach" then
		if not ok3(a) or not ((a - root.Position).Magnitude <= RANGE) then
			return
		end
		local dir = ok3(b) and b.Magnitude > 0.01 and b.Unit or nil
		local part = typeof(c) == "Instance" and c:IsA("BasePart") and c or nil
		-- (a real offset on that part: a NaN / huge one broke the hook drawing on every other screen, 2026-11-30)
		local offset = part and typeof(d) == "CFrame" and ok3(d.Position) and d.Position.Magnitude <= part.Size.Magnitude + 2
			and math.abs(d.LookVector.Magnitude - 1) < 0.01 and math.abs(d.UpVector.Magnitude - 1) < 0.01 and d or nil
		relay(player, "attach", player, a, dir, part, offset)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastFire[player] = nil
	budget[player] = nil
	relay(player, "loaded", player)
end)
