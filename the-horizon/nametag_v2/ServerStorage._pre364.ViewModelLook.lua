-- ViewModelLook (ModuleScript, ReplicatedStorage) - 2026-11-26
-- Shared by FistViewModelClient and ToolViewModelClient (the first-person arms):
--   dress(model, character, thickness) - the arms in the player's own skin colour and shirt, a little bigger
--   newMotion() / motion(state, dt, camera, character, damp) - smooth movement on top of the animations: the arms lag
--     a touch behind a turn of the view and catch up (sway), bob while walking / running (backing up and strafing too,
--     leaning that way), dip when landing, rise a little in a jump, and breathe when still. Everything is eased - no
--     snapping when you start, stop or change direction.
local M = {}

M.ARM = 0.7 -- studs: the arms' thickness (the rigs' arm meshes were 0.55)
-- (drawn small and close - 2026-11-26, user: the view models went into the ground / walls / bodies: everything VM_SCALE
-- x its size and VM_SCALE x as far from the camera looks exactly the same, but sits within ~2 studs of the eye)
M.VM_SCALE = 0.25

-- the arms: the rigs' arm meshes take no clothing (Roblox only draws a Shirt on plain block arms), so the meshes go and
-- the arm parts are blocks of the same length, `thickness` thick, coloured like the player's own arms; the player's
-- Shirt is copied in with a Humanoid (needed for clothing to show; it does nothing else here)
function M.dress(model, character, thickness)
	local colors = character and character:FindFirstChildOfClass("BodyColors")
	local function skin(side)
		if colors then
			return side == "Left" and colors.LeftArmColor3 or colors.RightArmColor3
		end
		local part = character and (character:FindFirstChild(side .. " Arm") or character:FindFirstChild(side .. "LowerArm")
			or character:FindFirstChild(side .. "Hand"))
		return part and part:IsA("BasePart") and part.Color or nil
	end
	local arms = {}
	-- (2026-12-06, user screenshot: "they are like blocky sharp square not like real roblox arms smooth") the rigs' own
	-- arm mesh - a block with its edges rounded off - is kept now, unless there's a Shirt to show (that needs the plain
	-- block); thickened with the part
	local shirtOn = character ~= nil and character:FindFirstChildOfClass("Shirt") ~= nil
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "Left Arm" or p.Name == "Right Arm") then
			local mesh = p:FindFirstChildWhichIsA("SpecialMesh")
			if mesh and shirtOn then
				mesh:Destroy()
				mesh = nil
			end
			if thickness then
				local was = p.Size.X
				p.Size = Vector3.new(thickness, p.Size.Y, thickness)
				if mesh and was > 0 then
					local k = thickness / was
					mesh.Scale = Vector3.new(mesh.Scale.X * k, mesh.Scale.Y, mesh.Scale.Z * k)
				end
			end
			local c = skin(p.Name == "Left Arm" and "Left" or "Right")
			if c then
				p.Color = c
			end
			p.Material = Enum.Material.SmoothPlastic
			table.insert(arms, p)
		end
	end
	local old = model:FindFirstChild("VMShirt")
	if old then
		old:Destroy()
	end
	local shirt = character and character:FindFirstChildOfClass("Shirt")
	if shirt then
		local hum = model:FindFirstChild("VMHumanoid")
		if not hum then
			hum = Instance.new("Humanoid")
			hum.Name = "VMHumanoid"
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			hum.RigType = Enum.HumanoidRigType.R6
			hum.EvaluateStateMachine = false
			hum.RequiresNeck = false
			hum.BreakJointsOnDeath = false
			hum.Parent = model
		end
		local s = shirt:Clone()
		s.Name = "VMShirt"
		s.Parent = model
	end
	for _, old in ipairs(model:GetChildren()) do
		if old:GetAttribute("VMArmor") then
			old:Destroy()
		end
	end
	local worn = character and character:FindFirstChild("Armor")
	for _, src in ipairs(worn and worn:GetDescendants() or {}) do
		local limb = src:IsA("BasePart") and src:GetAttribute("Limb")
		local arm = (limb == "Left Arm" or limb == "Right Arm") and model:FindFirstChild(limb)
		local offset = src:GetAttribute("Offset")
		if arm and arm:IsA("BasePart") and typeof(offset) == "CFrame" then
			local s = arm.Size.X * (arm:FindFirstChildWhichIsA("SpecialMesh") and 1.12 or 1.02)
			local y = offset.Y < 0 and -arm.Size.Y / 2 + (offset.Y + 1) * s or arm.Size.Y / 2 + (offset.Y - 1) * s
			local piece = src:Clone()
			for _, c in ipairs(piece:GetChildren()) do
				if not c:IsA("SurfaceAppearance") then
					c:Destroy()
				end
			end
			piece.Size *= s
			if src:GetAttribute("FillArm") then
				local bottom = -arm.Size.Y / 2 + (offset.Y - src.Size.Y / 2 + 1) * s
				local top = arm.Size.Y / 2 + (offset.Y + src.Size.Y / 2 - 1) * s
				piece.Size = Vector3.new(piece.Size.X, top - bottom, piece.Size.Z)
				y = (top + bottom) / 2
			end
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.CastShadow = false
			piece.Massless = true
			piece.LocalTransparencyModifier = arm.LocalTransparencyModifier
			piece:SetAttribute("VMArmor", true)
			local weld = Instance.new("Weld")
			weld.Part0 = arm
			weld.Part1 = piece
			weld.C0 = offset.Rotation + Vector3.new(offset.X * s, y, offset.Z * s)
			weld.Parent = piece
			piece.CFrame = arm.CFrame * weld.C0
			piece.Parent = model
		end
	end
	return arms
end

function M.newMotion()
	return { swayX = 0, swayY = 0, bobT = 0, bobW = 0, leanX = 0, leanZ = 0, land = 0, landV = 0, air = 0, breath = 0,
		wasAir = false, fallV = 0 }
end

local function ease(v, target, rate, dt)
	return v + (target - v) * math.min(1, dt * rate)
end

local floorRay = RaycastParams.new()
floorRay.FilterType = Enum.RaycastFilterType.Exclude
local floorFor = nil -- (2026-12-06 lag pass, same results: whose character floorRay's filter holds - set again only when it changes)

-- the extra offset for the arms this frame (camera space; multiply it in right after camera.CFrame).
-- damp: 1 = full; smaller while aiming (the bow drawn) so the aim stays steady
function M.motion(st, dt, camera, character, damp)
	dt = math.clamp(dt, 1 / 240, 0.1)
	damp = damp or 1
	-- (sway: how fast the view turned this frame - the arms trail it a little, then catch up)
	local cf = camera.CFrame
	if st.lastCam then
		local d = st.lastCam:ToObjectSpace(cf)
		local rx, ry = d:ToEulerAnglesYXZ()
		st.swayX = ease(st.swayX, math.clamp(-rx / dt * 0.012, -0.07, 0.07), 12, dt)
		st.swayY = ease(st.swayY, math.clamp(-ry / dt * 0.014, -0.09, 0.09), 12, dt)
	end
	st.lastCam = cf
	-- (walking: speed and direction relative to where the body faces)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local speed, side, back, vy, grounded = 0, 0, 0, 0, true
	if root then
		local v = root.AssemblyLinearVelocity
		-- (2026-12-04, user: "my view model is moving ... as if im walking but i wasnt ... the boat is moving") the speed is
		-- measured against what is under the feet - a sailing raft carrying you isn't you walking
		if floorFor ~= character then
			floorFor = character
			floorRay.FilterDescendantsInstances = { character }
		end
		local under = workspace:Raycast(root.Position, Vector3.new(0, -5, 0), floorRay)
		if under and under.Instance:IsA("BasePart") and not under.Instance.Anchored then
			v -= under.Instance:GetVelocityAtPosition(root.Position)
		end
		local lv = root.CFrame:VectorToObjectSpace(v)
		speed = Vector3.new(lv.X, 0, lv.Z).Magnitude
		side = math.clamp(lv.X / 16, -1.2, 1.2)
		back = math.clamp(lv.Z / 16, -1.2, 1.2) -- (+ = backing up)
		vy = v.Y
		grounded = humanoid == nil or humanoid.FloorMaterial ~= Enum.Material.Air
	end
	local walk = grounded and math.clamp(speed / 16, 0, 1.5) or 0
	st.bobW = ease(st.bobW, walk, 6, dt)
	st.crouch = ease(st.crouch or 0, game:GetService("Players").LocalPlayer:GetAttribute("Crouching") == true and 1 or 0, 6, dt)
	st.bobT += dt * (2 + 6.5 * math.min(speed / 16, 1.6)) * (1 - 0.35 * st.crouch)
	-- (a lean into strafing, a little back while backing up, forward while running)
	st.leanX = ease(st.leanX, side, 5, dt)
	st.leanZ = ease(st.leanZ, back, 5, dt)
	-- (jumping / landing: up a touch in the air, a dip on landing that springs back)
	if not grounded then
		st.air = ease(st.air, 1, 6, dt)
		st.fallV = math.min(st.fallV, vy)
	else
		st.air = ease(st.air, 0, 10, dt)
	end
	if grounded and st.wasAir then
		st.landV -= math.clamp(-st.fallV / 50, 0.15, 1) * 1.6
		st.fallV = 0
	end
	st.wasAir = not grounded
	st.landV += (-st.land * 120 - st.landV * 14) * dt
	st.land += st.landV * dt
	st.breath += dt
	local w = st.bobW
	local t = st.bobT
	local bx = math.sin(t) * 0.045 * w
	local by = -math.abs(math.cos(t)) * 0.05 * w + math.sin(st.breath * 1.6) * 0.008 * (1 - math.min(w, 1))
	local pos = Vector3.new(bx - st.swayY * 0.6 - st.leanX * 0.03, by + st.swayX * 0.5 - st.air * 0.06 + st.land * 0.12 - st.crouch * 0.04, st.leanZ * 0.06) * damp
	local rot = CFrame.Angles((st.swayX + math.sin(t * 2) * 0.012 * w + st.leanZ * 0.04 - st.land * 0.25) * damp,
		(st.swayY + math.sin(t) * 0.01 * w) * damp,
		(st.swayY * 0.8 - st.leanX * 0.08 + math.sin(t) * 0.012 * w) * damp)
	return CFrame.new(pos) * rot
end

-- ---- drawn small and close (tool view models, posed by script: clips / the bow's solver set the Motor6D Transforms)
-- shrink(model, root, scale): every part `scale` x its size (meshes, attachments, ropes with it), all anchored - present()
-- places them each frame. Joints keep their full-size C0 / C1: all the posing maths stays in full-size studs.
function M.shrink(model, root, scale)
	local rig = { scale = scale, root = root, joints = {} }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.Size *= scale
		elseif d:IsA("SpecialMesh") then
			d.Scale *= scale
			d.Offset *= scale
		elseif d:IsA("Attachment") then
			d.Position *= scale
		elseif d:IsA("RopeConstraint") then
			d.Thickness *= scale
			d.Length *= scale
		elseif d:IsA("Beam") then
			d.Width0 *= scale
			d.Width1 *= scale
		elseif (d:IsA("Motor6D") or d:IsA("Weld")) and d.Part0 and d.Part1 then
			table.insert(rig.joints, d)
		end
	end
	return rig
end
-- (up against a wall: drawn VM_SCALE small and close, the far end of a bow / spear still reached 1-1.7 studs from the
-- eye and went through a wall the eye was 0.5 from - user 2026-11-30: the view model is pulled back toward the eye and
-- dipped, just enough, smoothly; back out once clear)
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.IgnoreWater = true
-- (2026-12-06 lag pass, same results: the filter set again only when the camera / character changed or a body was added)
local wallSet = { cam = nil, char = nil, added = true }
-- st: a table kept per view model; far: its farthest point (camera space, full size); nearZ: how far in front of the
-- eye its nearest part (the hands) is (full size) - pulled back no further than that, so the hands stay on screen, and
-- any more it needs it's tipped down (pulled straight back, a spear's hands went behind the eye, 2026-11-30); returns
-- the camera-space shift
-- bodyOf(part): the animal (an SKM_ model, its collider too) or person / zombie (a model with a Humanoid) it's part of
function M.bodyOf(part)
	local m = part and part.Parent
	while m and m ~= workspace do
		if m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid")) then
			return m
		end
		m = m.Parent
	end
	return nil
end
function M.treeOf(part)
	local m = part and part.Parent
	if m and m:IsA("Model") and m:GetAttribute("Wood") ~= nil then
		return m
	end
	return nil
end
function M.wallPull(st, camCF, far, S, nearZ, nearP)
	local now = os.clock()
	local dt = math.min(0.1, now - (st.pullAt or now))
	st.pullAt = now
	local need = 0
	local lp = game:GetService("Players").LocalPlayer
	local wallCam, wallChar = workspace.CurrentCamera, lp and lp.Character
	if wallSet.added or wallSet.cam ~= wallCam or wallSet.char ~= wallChar then
		wallSet.cam, wallSet.char, wallSet.added = wallCam, wallChar, false
		wallParams.FilterDescendantsInstances = { wallCam, wallChar }
	end
	local reach = far.Magnitude * S + 0.12
	for _, dir in ipairs({ camCF.LookVector, camCF:VectorToWorldSpace(far.Unit) }) do
		local hit = workspace:Raycast(camCF.Position, dir * reach, wallParams)
		-- (an animal / a person / a zombie up against you is no wall: the arms aren't pulled / tipped for a body - 2026-12-03,
		-- user: a lion on the shield tipped the arms straight up and dropped the shield)
		for _ = 1, 4 do
			local body = hit and (M.bodyOf(hit.Instance) or M.treeOf(hit.Instance))
			if not body then
				break
			end
			wallParams:AddToFilter(body)
			wallSet.added = true
			hit = workspace:Raycast(camCF.Position, dir * reach, wallParams)
		end
		if hit then
			need = math.max(need, (reach - hit.Distance) / S)
		end
	end
	-- (in fast - nothing shows through; out slowly)
	st.pull = (st.pull or 0) + (need - (st.pull or 0)) * math.min(1, dt * (need > (st.pull or 0) and 30 or 6))
	if st.pull < 0.002 then
		return CFrame.identity
	end
	local pull = nearZ and math.min(st.pull, math.max(0, nearZ - 0.7)) or st.pull
	local rest = st.pull - pull
	local shift = CFrame.new(0, -pull * 0.35, pull)
	if rest > 0.002 and nearZ then
		-- (tipped down about the hands themselves - about a point on the eye line it swung them in, behind the near clip -
		-- until its far end has come in by the whole pull: found in 5-degree steps, eased between the last two)
		local pivot = nearP or Vector3.new(0, 0, -nearZ)
		local want = far.Z + st.pull
		local base = shift
		local prevZ, prevDeg = (base * far).Z, 0
		for deg = 5, 85, 5 do
			local cf = base * CFrame.new(pivot) * CFrame.Angles(-math.rad(deg), 0, 0) * CFrame.new(-pivot)
			local z = (cf * far).Z
			if z >= want then
				local k = z ~= prevZ and math.clamp((want - prevZ) / (z - prevZ), 0, 1) or 1
				local d = prevDeg + (deg - prevDeg) * k
				cf = base * CFrame.new(pivot) * CFrame.Angles(-math.rad(d), 0, 0) * CFrame.new(-pivot)
			end
			shift = cf
			if z >= want then
				break
			end
			prevZ, prevDeg = z, deg
		end
	end
	return shift
end
-- present(rig, cameraCFrame, rootInCamera): each part where its joints put it (full size, camera space), then drawn
-- `scale` x as far from the camera
function M.present(rig, camCF, rootCam)
	local S = rig.scale
	local cf = { [rig.root] = rootCam }
	for _ = 1, 10 do
		local more = false
		for _, j in ipairs(rig.joints) do
			local p0, p1 = j.Part0, j.Part1
			if p0 and p1 then
				local a, b = cf[p0], cf[p1]
				if a and not b then
					cf[p1] = a * j.C0 * (j:IsA("Motor6D") and j.Transform or CFrame.identity) * j.C1:Inverse()
					more = true
				elseif b and not a then
					cf[p0] = b * j.C1 * (j:IsA("Motor6D") and j.Transform or CFrame.identity):Inverse() * j.C0:Inverse()
					more = true
				end
			end
		end
		if not more then
			break
		end
	end
	-- (its farthest point - kept off a wall in front: wallPull)
	-- (and its nearest - the hands; parts hidden on this screen - LocalTransparencyModifier: a thrown spear, the hook
	-- out - don't count)
	local far, farD, nearZ, nearP = nil, 0, math.huge, nil
	for p, c in pairs(cf) do
		if p.Transparency < 1 and p.LocalTransparencyModifier < 1 and c.Position.Z < 0 then
			local half = p.Size.Magnitude / S * 0.5
			local d = c.Position.Magnitude + half
			if d > farD then
				farD, far = d, c.Position.Unit * d
			end
			local z = math.max(0, -c.Position.Z - half)
			if z < nearZ then
				nearZ, nearP = z, c.Position
			end
		end
	end
	local shift = far and M.wallPull(rig, camCF, far, S, nearZ < math.huge and nearZ or nil, nearP) or CFrame.identity
	local parts, cfs = {}, {}
	for p, c in pairs(cf) do
		c = shift * c
		table.insert(parts, p)
		table.insert(cfs, camCF * (c.Rotation + c.Position * S))
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return M
