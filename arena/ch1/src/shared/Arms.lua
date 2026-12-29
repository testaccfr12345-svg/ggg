-- THE HIT: the one pair of bare arms you see (ReplicatedStorage.Arms, only on the client). Fists, knife, choke, phone, hand jobs and the film show their hands through it.
-- Two blocks of the old Roblox arm, exactly as they always were. A third one for the moves from behind (a second piece of my own arm).
--   Arms.pose(who, right, left, o)   every frame at 203, see below. Only the owner of the arms (Control) is drawn
--   Arms.block(hand, back, scale, roll) -> CFrame of the block between two points
--   Arms.rest = { R = { hand, back, roll }, L = ... }   where the normal hands are now (eye space). Whoever draws them (fists, knife) writes it every frame, also while somebody else has the arms
--   Arms.ready 0..1, Arms.near 0.45..1   the takedown writes them, whoever draws the normal hands obeys: ready = somebody can be grabbed, the hands come up a little (by a spring, 2.4 Hz);
--                                        near = I stand right behind his back: the hands are drawn so much smaller and nearer to the eye, on the screen it is the same, but they are not inside of him
local RunService = game:GetService("RunService")
local Control = require(script.Parent:WaitForChild("Control"))

local Arms = {}
Arms.SIZE = Vector3.new(0.348, 2.157, 0.361)
Arms.SKIN = Color3.fromRGB(234, 184, 146)
local HALF = Arms.SIZE.Y / 2

local folder = Instance.new("Folder")
folder.Name = "AKM_Fists"
local function block(name)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material = name, Arms.SIZE, Arms.SKIN, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local m = Instance.new("SpecialMesh")
	m.MeshType, m.MeshId = Enum.MeshType.FileMesh, "rbxasset://fonts/leftarm.mesh"
	m.Parent = p
	return { part = p, mesh = m, shade = 1 }
end
local R, L, X = block("AKM_RightArm"), block("AKM_LeftArm"), block("AKM_ExtraArm")

-- where the hands are when nothing happens: end of the hand, back end (seen from the eye, scale 1), and how far the block is rolled (degrees).
-- Whoever draws the normal hands writes it every frame, so every move from somebody else starts and ends exactly there
local function rest(hand, dir, roll)
	return { hand, hand + dir.Unit * Arms.SIZE.Y, roll }
end
Arms.ready, Arms.near = 0, 1
Arms.rest = {
	R = rest(Vector3.new(0.6, -0.62, -1.5), Vector3.new(0.42, -0.95, 1.15), -18),
	L = rest(Vector3.new(-0.56, -0.56, -1.62), Vector3.new(-0.45, -0.95, 1.1), 18),
}
-- the block from the end of the hand to the back end. Both points AS THE EYE SEES THEM (then eye * block): its roll comes from the x axis. With points of the world the arms spun around themselves
-- like the blades of a helicopter as soon as he turned (owner, 29 Dec 2026). Points of the world: Arms.world
function Arms.block(hand, back, scale, roll)
	local dir = back - hand
	dir = dir.Magnitude > 0.01 and dir.Unit or -Vector3.yAxis
	local right = Vector3.xAxis - dir * dir.X
	right = right.Magnitude > 0.05 and right.Unit or Vector3.zAxis
	return CFrame.fromMatrix(hand + dir * HALF * (scale or 1), right, dir) * CFrame.Angles(0, math.rad(roll or 0), 0)
end

function Arms.world(eye, hand, back, scale, roll)
	return eye * Arms.block(eye:PointToObjectSpace(hand), eye:PointToObjectSpace(back), scale, roll)
end

local NONE = {}
local age = 9 -- frames since somebody showed his arms
local function put(b, cf, thick, long, shade)
	if not cf then
		b.part.Parent = nil
		return
	end
	b.part.CFrame = cf
	if b.shade ~= shade then
		b.shade = shade
		b.part.Color = Arms.SKIN:Lerp(Color3.new(), 1 - shade)
	end
	b.mesh.Scale = Vector3.new(Arms.SIZE.X * thick, (long or Arms.SIZE.Y * thick) / 2, Arms.SIZE.Z * thick) -- the mesh is two studs long at 1
	if b.part.Parent ~= folder then
		b.part.Parent = folder
	end
end
-- every frame at 203. who = "play" (fists, knife), "pickup", "read", "takedown" or "scene": only the one who owns the arms is drawn, nobody else gets an error.
-- right, left = middle of the block in the world, -Y is the hand. o.scale = number or { R =, L = }, o.extra = a third block, o.extraLength in studs, o.extraScale,
-- o.shade = 1 as always, down to 0.6 darker (big arms right under a lamp look like foam)
function Arms.pose(who, right, left, o)
	if Control.owner("arms") ~= who then
		return false
	end
	o = o or NONE
	local s = o.scale or 1
	local r, l = type(s) == "table" and (s.R or 1) or s, type(s) == "table" and (s.L or 1) or s
	local shade = o.shade or 1
	put(R, right, r, nil, shade)
	put(L, left, l, nil, shade)
	put(X, o.extra, o.extraScale or r, o.extraLength, shade)
	age = 0
	local camera = workspace.CurrentCamera
	if folder.Parent ~= camera then
		folder.Parent = camera
	end
	return true
end
RunService:BindToRenderStep("ArmsGone", Enum.RenderPriority.Camera.Value + 7, function() -- nobody shows them any more: they leave the picture
	age += 1
	if age > 2 and folder.Parent then
		folder.Parent = nil
	end
end)
return Arms
