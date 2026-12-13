local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")

local H = require(ReplicatedStorage:WaitForChild("HumanData"))
local NB = #H.bones
local data
local rigs = {}

local function decode()
	local s = H.data
	local map = {}
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		map[string.byte(chars, i)] = i - 1
	end
	local n = #s
	local pad = (string.sub(s, -1) == "=" and 1 or 0) + (string.sub(s, -2, -2) == "=" and 1 or 0)
	local len = n // 4 * 3 - pad
	local out = buffer.create(len)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local v = map[a] * 262144 + map[b] * 4096 + (map[c] or 0) * 64 + (map[d] or 0)
		buffer.writeu8(out, o, v // 65536)
		if o + 1 < len then buffer.writeu8(out, o + 1, (v // 256) % 256) end
		if o + 2 < len then buffer.writeu8(out, o + 2, v % 256) end
		o += 3
	end
	return out
end

local function build(model)
	local hrp = model:WaitForChild("HumanoidRootPart", 10)
	local hum = model:WaitForChild("Humanoid", 10)
	if not hrp or not hum or rigs[model] then return end
	data = data or decode()
	local folder = Instance.new("Folder")
	folder.Name = "Visual"
	local groups = {}
	local off = 0
	for _, g in ipairs(H.groups) do
		local em = AssetService:CreateEditableMesh()
		local bids = {}
		for i = 1, NB do
			bids[i] = em:AddBone({ Name = H.bones[i], CFrame = CFrame.new(H.piv[i]), Virtual = false })
		end
		local vids, nids = table.create(g.nv), table.create(g.nv)
		local mn, mx = Vector3.one * 1e9, -Vector3.one * 1e9
		for i = 1, g.nv do
			local p = Vector3.new(buffer.readi16(data, off), buffer.readi16(data, off + 2), buffer.readi16(data, off + 4)) / 8000
			local nrm = Vector3.new(buffer.readi8(data, off + 6), buffer.readi8(data, off + 7), buffer.readi8(data, off + 8)) / 127
			local bs, ws = {}, {}
			for k = 0, 2 do
				local w = buffer.readu8(data, off + 12 + k)
				if w > 0 then
					table.insert(bs, bids[buffer.readu8(data, off + 9 + k) + 1])
					table.insert(ws, w / 255)
				end
			end
			off += 15
			local v = em:AddVertex(p)
			em:SetVertexBones(v, bs)
			em:SetVertexBoneWeights(v, ws)
			vids[i] = v
			nids[i] = em:AddNormal(nrm.Magnitude > 0 and nrm.Unit or Vector3.yAxis)
			mn, mx = mn:Min(p), mx:Max(p)
		end
		for _ = 1, g.nt do
			local a, b, c = buffer.readu16(data, off) + 1, buffer.readu16(data, off + 2) + 1, buffer.readu16(data, off + 4) + 1
			off += 6
			local f = em:AddTriangle(vids[a], vids[b], vids[c])
			em:SetFaceNormals(f, { nids[a], nids[b], nids[c] })
		end
		local center = (mn + mx) / 2
		local mp = AssetService:CreateMeshPartAsync(Content.fromObject(em))
		mp.Name = g.name
		mp.Color = g.color
		mp.Material = g.material
		mp.CanCollide = false
		mp.CanQuery = false
		mp.CanTouch = false
		mp.Massless = true
		mp.Anchored = false
		mp.CFrame = hrp.CFrame * CFrame.new(center)
		local bones = {}
		for i = 1, NB do
			local bo = Instance.new("Bone")
			bo.Name = H.bones[i]
			local p = H.par[i]
			if p == 0 then
				bo.CFrame = CFrame.new(H.piv[i] - center)
				bo.Parent = mp
			else
				bo.CFrame = CFrame.new(H.piv[i] - H.piv[p])
				bo.Parent = bones[p]
			end
			bones[i] = bo
		end
		local wc = Instance.new("WeldConstraint")
		wc.Part0, wc.Part1 = hrp, mp
		wc.Parent = mp
		mp.Parent = folder
		table.insert(groups, bones)
	end
	folder.Parent = model
	rigs[model] = { hrp = hrp, hum = hum, groups = groups, ph = 0, spd = 0, fl = 0, fy = 0, dead = 0, hp = hum.Health, t = math.random() * 10 }
	hum.HealthChanged:Connect(function(hp)
		local r = rigs[model]
		if r and hp < r.hp then
			r.fl = 1
			r.fy = (math.random() - 0.5) * 0.6
		end
		if r then r.hp = hp end
	end)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local T = table.create(NB)
local A = CFrame.Angles

local function pose(r, dt)
	r.t += dt
	local v = r.hrp.AssemblyLinearVelocity
	local sp = Vector3.new(v.X, 0, v.Z).Magnitude
	r.spd += (sp - r.spd) * math.min(1, dt * 6)
	local run = math.clamp((r.spd - 6) / 7, 0, 1)
	local mv = math.clamp(r.spd / 2.5, 0, 1)
	r.ph = (r.ph + dt * r.spd / lerp(4.6, 8.5, run) * math.pi * 2) % (math.pi * 2)
	r.fl = math.max(0, r.fl - dt * 3.2)
	local ph, t = r.ph, r.t
	local lean = -lerp(0.03, 0.24, run) * mv
	local bobA = lerp(0.05, 0.13, run) * mv
	local bob = bobA * (lerp(1, -1, run) * math.cos(2 * ph) - 1) / 2
	local fl = r.fl * r.fl
	T[1] = CFrame.new(0, bob, 0) * A(lean * 0.3, 0.1 * math.sin(ph) * mv * (1 - run * 0.5), 0.045 * math.sin(ph) * mv + 0.02 * math.sin(t * 0.45) * (1 - mv))
	T[2] = A(lean * 0.7 + 0.022 * math.sin(t * 1.7) + fl * 0.32, -0.17 * math.sin(ph) * mv + fl * r.fy, 0)
	T[3] = A(-lean * 0.45 - fl * 0.15, 0, 0)
	T[4] = A(-lean * 0.35 - fl * 0.2, -fl * r.fy * 0.8, 0)
	local hipA, kSw, kSt = lerp(0.4, 0.85, run) * mv, lerp(1.05, 2.0, run) * mv, lerp(0.12, 0.35, run) * mv
	for s = 0, 1 do
		local p = ph + s * math.pi
		local c = math.cos(p)
		local hip = hipA * math.sin(p) + 0.12 * run * mv
		local knee = -(kSw * math.max(0, c) ^ 1.5 + kSt * math.max(0, -c) * 0.6 + 0.06)
		local ank = -(hip + knee) * 0.35 - 0.45 * mv * math.max(0, -math.sin(p)) * math.max(0, c) * (1 + run)
		local base = s == 0 and 11 or 14
		T[base] = A(hip, 0, 0)
		T[base + 1] = A(knee, 0, 0)
		T[base + 2] = A(ank, 0, 0)
		local ap = p + math.pi
		local arm = lerp(0.2, 0.85, run) * mv * math.sin(ap)
		local inward = s == 0 and 1 or -1
		local abase = s == 0 and 5 or 8
		T[abase] = A(arm - fl * 0.25, 0, inward * (0.07 + 0.04 * run + fl * 0.15))
		T[abase + 1] = A(lerp(0.12, 1.5, run * mv) + 0.18 * mv * math.max(0, math.sin(ap)) * (0.5 + run) + fl * 0.3, 0, 0)
		T[abase + 2] = A(0.1, 0, 0)
	end
	if r.hum.Health <= 0 then
		r.dead = math.min(1, r.dead + dt / 0.6)
		local d = r.dead * r.dead
		local bounce = r.dead >= 1 and 0 or 0
		T[1] = CFrame.new(0, -2.6 * d + bounce, 0.25 * d) * A(1.5 * d, 0.15 * d, 0.12 * d)
		T[2] = A(0.1 * d, 0, 0)
		T[3] = A(0.2 * d, 0, 0)
		T[4] = A(0.3 * d, 0.6 * d, 0)
		T[5] = A(-0.4 * d, 0, 0.7 * d)
		T[8] = A(-0.6 * d, 0, -0.9 * d)
		T[6], T[9] = A(0.4 * d, 0, 0), A(0.2 * d, 0, 0)
		T[11], T[14] = A(0.15 * d, 0, -0.1 * d), A(0.35 * d, 0, 0.12 * d)
		T[12], T[15] = A(-0.3 * d, 0, 0), A(-0.6 * d, 0, 0)
		T[13], T[16] = A(-0.5 * d, 0, 0), A(-0.4 * d, 0, 0)
	end
	for _, bones in ipairs(r.groups) do
		for i = 1, NB do
			bones[i].Transform = T[i] or CFrame.identity
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	for model, r in pairs(rigs) do
		if not model.Parent then
			rigs[model] = nil
		else
			pose(r, dt)
		end
	end
end)

local function watch(c)
	if c.Name == "Dummy" and c:IsA("Model") then task.spawn(build, c) end
end
workspace.ChildAdded:Connect(watch)
for _, c in ipairs(workspace:GetChildren()) do watch(c) end
