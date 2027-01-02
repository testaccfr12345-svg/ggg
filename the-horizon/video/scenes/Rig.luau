local A, R = CFrame.Angles, math.rad
local ID = CFrame.new()
local M = {}
M.J = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local function key(d, i)
	local a = i * 7
	return CFrame.new(d[a + 1], d[a + 2], d[a + 3], d[a + 4], d[a + 5], d[a + 6], d[a + 7])
end
function M.sample(d, loop, t)
	local n = #d / 7
	local f = t * 30
	if loop then f = f % (n - 1) else f = math.max(0, math.min(n - 1, f)) end
	local i = math.floor(f)
	local k = f - i
	local x = key(d, i)
	if k < 0.001 or i + 1 >= n then return x end
	return x:Lerp(key(d, i + 1), k)
end
local function stand(j, t)
	local b = math.sin(t * 2.2)
	if j == "Right Arm" then return A(R(-5 - b), 0, R(3 * b)) end
	if j == "Left Arm" then return A(R(-5 - b), 0, R(3 * b)) end
	if j == "Right Leg" or j == "Left Leg" then return A(R(-4), 0, 0) end
	if j == "Head" then return A(R(1.5 * b), 0, 0) end
	return ID
end
function M.solve(o, clips, hrp, layers, adj)
	local T = {}
	for _, j in ipairs(M.J) do
		local x = ID
		for _, l in ipairs(layers) do
			local w = l[3] or 1
			local s
			if l[1] == "Stand" then
				s = stand(j, l[2])
			else
				local c = clips[l[1]]
				if c.j[j] then s = M.sample(c.j[j], c.loop, l[2]) end
			end
			if s then x = w >= 0.999 and s or x:Lerp(s, w) end
		end
		if adj and adj[j] then x = x * adj[j] end
		T[j] = x
	end
	local P = {}
	P.HumanoidRootPart = hrp
	P.Torso = hrp * o.c0.Torso * T.Torso * o.c1.Torso
	for _, j in ipairs(M.J) do
		if j ~= "Torso" then P[j] = P.Torso * o.c0[j] * T[j] * o.c1[j] end
	end
	return P
end
return M
