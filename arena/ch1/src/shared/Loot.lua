-- THE HIT: where the thing of a fallen man lies (ReplicatedStorage.Loot). Both sides get the same answer, nobody sends it.
--   Loot.spot(who, thing) -> CFrame | nil      thing = a name out of data.loot, or "pistol" "rifle" (to his right) "keys" "phone" (to his left)
--   Loot.list() -> { [id] = entry }            data.loot of the part that runs
-- In the data: loot = { keys = { who = "TITO", thing = "Keys", verb = "TAKE", label = "KEYS", side = "left", away = 2, at = { x, y, z }, box = { x0, x1, z0, z1 }, when = "keysLie", gone = "keys" } }
--   id = the use it gives (use:keys). thing = model in RS.Things. at = its fixed place: no body in the world (he went on from a save), or no free ground beside him
--   when = flag that has to be set first (nil = as soon as he is down) · gone = flag that ends it (nil = the flag with its own name) · box = it never lies outside of it
local RS = game:GetService("ReplicatedStorage")
local Places = require(RS:WaitForChild("Places"))
local Loot = {}
local WAY = { pistol = 1.5, rifle = 1.5, keys = -2, phone = -2 } -- studs, + = to his right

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
function Loot.spot(who, thing)
	local e = Loot.list()[thing] or {}
	local fixed = e.at and CFrame.new(e.at[1], e.at[2], e.at[3]) or nil
	local m, map = Places.man(who or e.who), Places.map()
	local root = m and m:FindFirstChild("HumanoidRootPart")
	if not root or not map then
		return fixed
	end
	over.FilterDescendantsInstances, down.FilterDescendantsInstances = { map }, { map }
	local start = m:GetAttribute("Lies") or root.Position
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or -Vector3.zAxis
	local away = e.side and (e.side == "left" and -1 or 1) * (e.away or 1.5) or WAY[thing] or WAY[string.lower(e.thing or "")] or 1.5
	local side = look:Cross(Vector3.yAxis) * away
	for i = 0, 7 do -- not free: the same distance in another direction
		local at = floor(start + CFrame.Angles(0, math.rad(45 * i), 0) * side)
		local b = e.box
		if at and math.abs(at.Y - start.Y) < 4 and (not b or at.X > b[1] and at.X < b[2] and at.Z > b[3] and at.Z < b[4])
			and #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 0.45, 0)), Vector3.new(0.6, 0.6, 0.6), over) == 0 then
			return CFrame.lookAt(at + Vector3.new(0, 0.05, 0), at + Vector3.new(0, 0.05, 0) + look)
		end
	end
	return fixed or CFrame.new(floor(start) or start)
end
return Loot
