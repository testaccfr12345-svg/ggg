-- shutter.lua: play.py runs this on the client when only a few pictures are taken. Drawing the world costs most of the time, so it is only drawn around those moments:
-- in all other frames the camera stands far above the map while the engine draws, and is back before any script of the game looks at it. SHOTS, LEAD, START come from play.py
local RunService = game:GetService("RunService")
local t0, cam, real = os.clock(), nil, nil
local function wanted(t)
	for _, s in SHOTS do
		if t >= s - LEAD and t <= s + 0.12 then
			return true
		end
	end
	return false
end
RunService.PreRender:Connect(function()
	local c = workspace.CurrentCamera
	if c and not real and not wanted(os.clock() - t0 + START) then
		cam, real = c, c.CFrame
		c.CFrame = real + Vector3.new(0, 1e5, 0)
	end
end)
RunService.PreAnimation:Connect(function()
	if real then
		cam.CFrame = real
		real = nil
	end
end)
