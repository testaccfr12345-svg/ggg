-- THE HIT: where the thing of a fallen man lies (ReplicatedStorage.Loot). Asked by his side only.
--   Loot.spot(who, thing) -> CFrame | nil      thing = a name out of data.loot, or "pistol" "rifle" "keys" "phone"
--   Loot.covered(at, room) -> bool · Loot.free(from, away, box) -> Vector3 | nil      never under, in or behind a body
--   Loot.list() -> { [id] = entry }            data.loot of the part that runs
-- In the data: loot = { keys = { who = "TITO", thing = "Keys", verb = "TAKE", label = "KEYS", away = 2, at = { x, y, z }, box = { x0, x1, z0, z1 }, when = "keysLie", gone = "keys" } }
--   id = the use it gives (use:keys). thing = model in RS.Things. at = its fixed place: no body in the world (he went on from a save), or no free ground beside him
--   when = flag that has to be set first (nil = as soon as he is down) · gone = flag that ends it (nil = the flag with its own name) · goal = number of the objective: while that one is on, the pointer goes to it · box = it never lies outside of it
local RS = game:GetService("ReplicatedStorage")
local Places = require(RS:WaitForChild("Places"))
local Loot = {}
local WAY = { pistol = 1.5, rifle = 1.5, keys = 2, phone = 2 } -- studs from him

local over = OverlapParams.new()
over.FilterType = Enum.RaycastFilterType.Include
over.RespectCanCollide = true
local down = RaycastParams.new()
down.FilterType = Enum.RaycastFilterType.Include
down.RespectCanCollide = true

function Loot.list()
	return Places.data().loot or {}
end
local function floor(at) -- the ground under a place, nil = there is none near
	local r = workspace:Raycast(at + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), down)
	return r and r.Position
end
local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
function Loot.covered(at, room) -- does a body lie on it, or so near that one can not see it (user, 2026-12-30: "it can get lost")
	room = room or 0.8
	for _, box in { "Enemies", "Crowd" } do
		local f = workspace:FindFirstChild(box)
		for _, m in f and f:GetChildren() or {} do
			local torso = m:FindFirstChild("Torso")
			if torso and (torso.Position - at).Magnitude < 8 then
				for _, n in LIMBS do
					local p = m:FindFirstChild(n)
					if p then
						local q, h = p.CFrame:PointToObjectSpace(at + Vector3.new(0, 0.3, 0)), p.Size / 2
						local near = p.CFrame * Vector3.new(math.clamp(q.X, -h.X, h.X), math.clamp(q.Y, -h.Y, h.Y), math.clamp(q.Z, -h.Z, h.Z))
						local d = near - at
						if math.abs(d.Y) < 3 and (d * Vector3.new(1, 0, 1)).Magnitude < room then
							return true
						end
					end
				end
			end
		end
	end
	return false
end
-- free ground near a body: first on the side where he stands, so nothing of the man lies before it
function Loot.free(start, away, b)
	local map = Places.map()
	if not map then
		return nil
	end
	over.FilterDescendantsInstances, down.FilterDescendantsInstances = { map }, { map }
	local flat = Vector3.new(1, 0, 1)
	local to = (workspace.CurrentCamera.CFrame.Position - start) * flat
	to = to.Magnitude > 0.5 and to.Unit or -Vector3.zAxis
	for _, more in { 0, 0.8, 1.6, 2.6, 3.8 } do
		for i = 0, 11 do
			local way = CFrame.Angles(0, math.rad(30 * math.ceil(i / 2) * (i % 2 == 0 and 1 or -1)), 0) * to
			local at = floor(start + way * (away + more))
			if at and math.abs(at.Y - start.Y) < 4 and (not b or at.X > b[1] and at.X < b[2] and at.Z > b[3] and at.Z < b[4])
				and not Loot.covered(at)
				and #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 0.5, 0)), Vector3.new(0.9, 0.7, 0.9), over) == 0
				and not workspace:Raycast(start + Vector3.new(0, 1.5, 0), at - start, down) then -- not through a wall
				return at, to
			end
		end
	end
	return nil
end
function Loot.spot(who, thing)
	local e = Loot.list()[thing] or {}
	local fixed = e.at and CFrame.new(e.at[1], e.at[2], e.at[3]) or nil
	local m = Places.man(who or e.who)
	local root = m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) -- the body one sees, it may have fallen away from its root
	if not root or not Places.map() then
		return fixed
	end
	local at, to = Loot.free(root.Position, math.abs(e.away or WAY[thing] or 1.5), e.box)
	if at then
		return CFrame.lookAt(at + Vector3.new(0, 0.05, 0), at + Vector3.new(0, 0.05, 0) + to)
	end
	return fixed or CFrame.new(root.Position)
end
return Loot
