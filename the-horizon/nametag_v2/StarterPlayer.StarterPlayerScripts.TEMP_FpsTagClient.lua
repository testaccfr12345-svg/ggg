-- TEMP_FpsTagClient (LocalScript, StarterPlayerScripts) - 2026-12-06, TEMPORARY: counts this screen's real frames each
-- second and reports them (TEMP_FpsTagServer shows them above your head). Remove with TEMP_FpsTagServer.
local RunService = game:GetService("RunService")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("TEMP_FpsReport")

local frames, since = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - since >= 1 then
		remote:FireServer(frames / (now - since))
		frames, since = 0, now
	end
end)
