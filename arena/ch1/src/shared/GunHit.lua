-- THE HIT: a bullet of the player reaches somebody (ReplicatedStorage.GunHit, only on the client).
-- Blood, how he takes it and whether he dies are shown in the same frame. The server counts afterwards with the same numbers (GunConfig)
-- GunHit.send(G, model, hum, hits, from, dir) · GunHit.fist(model, part, point, dir, power, kills) = a blow, the body only feels it (FistServer counts) · GunHit.alive(model)
-- Nothing happens to people with the attribute Spare (civilians, story people)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Guns = require(RS:WaitForChild("GunConfig"))
local Fx = require(RS:WaitForChild("GunFx"))
local remote = RS:WaitForChild("GunRemote")

local GunHit = {}
local felt = Instance.new("BindableEvent")
GunHit.Felt = felt.Event -- model, part name, point, direction of the bullet, push, dead now, lies there already
local left = setmetatable({}, { __mode = "k" }) -- health that stays when the server has counted the last bullets: { health, when }

-- a bullet that goes through an arm (he holds them in front of him) is not stopped by it: does it reach that block behind?
local function reaches(part, point, dir)
	if not part then
		return false
	end
	local p, d, half = part.CFrame:PointToObjectSpace(point), part.CFrame:VectorToObjectSpace(dir), part.Size / 2
	if part.Name == "Head" then
		half = Vector3.new(0.6, 0.6, 0.6) -- the block is wider than the head you see
	end
	local near, far = 0, 3.5
	for _, axis in ipairs({ "X", "Y", "Z" }) do
		if math.abs(d[axis]) < 1e-4 then
			if math.abs(p[axis]) > half[axis] then
				return false
			end
		else
			local a, b = (-half[axis] - p[axis]) / d[axis], (half[axis] - p[axis]) / d[axis]
			near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
		end
	end
	return near <= far
end
-- G = the gun, hits = everything of ONE shot that hit this model (a shotgun sends up to 8), from = the eye, dir = where it was aimed
function GunHit.send(G, model, hum, hits, from, dir)
	local me = Players.LocalPlayer.Character
	local root, body = me and me:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("HumanoidRootPart")
	if not root or not body or model:GetAttribute("Spare") == true then
		return
	end
	local lies = model:GetAttribute("Dead") == true or hum.Health <= 0 or (left[model] ~= nil and left[model][1] <= 0)
	local dist = (body.Position - root.Position).Magnitude
	local zones, damage, best = {}, 0, nil
	for i, hit in ipairs(hits) do
		local zone = type(hit) == "table" and hit.Zone or Guns.zone(hit.Instance.Name) -- a RaycastResult has no Zone and says so with an error
		if zone == "Limb" and not lies and not (G.Blade and (hit.Instance.Name:find("Arm") or hit.Instance.Name:find("Leg"))) then -- a blade stops at the arm
			zone = reaches(model:FindFirstChild("Head"), hit.Position, dir) and "Head" or reaches(model:FindFirstChild("Torso"), hit.Position, dir) and "Torso" or zone
		end
		zones[zone] = (zones[zone] or 0) + 1
		damage += Guns.damage(G, zone, dist)
		if not best or zone == "Head" then
			best = hit
		end
		if G.Blade then
			Fx.nick(hit, dir)
		elseif i <= 4 then
			Fx.blood(hit, dir, lies, i > 1)
		end
	end
	local push = (G.Push or 1) * (G.Pellets and #hits / G.Pellets or 1)
	if lies then
		felt:Fire(model, best.Instance.Name, best.Position, dir, push, false, true)
		return
	end
	local now = os.clock()
	local last = left[model]
	local health = last and now - last[2] < 0.4 and math.min(last[1], hum.Health) or hum.Health
	health -= damage
	left[model] = { health, now }
	remote:FireServer("hit", model, zones, from, G.Name)
	felt:Fire(model, best.Instance.Name, best.Position, dir, push, health <= 0, false)
end
function GunHit.fist(model, part, point, dir, power, kills)
	felt:Fire(model, part, point, dir, power, kills == true, false)
end
function GunHit.alive(model) -- the server did not agree: he lives
	left[model] = nil
end

return GunHit
