-- bot.lua: stands in front of every test script play.py and studio.py run inside the game. T = little helpers, both sides
local Players, RS, RunService = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local T = { t0 = os.clock(), start = 0 } -- start = the second of Play this script began
function T.now() return T.start + os.clock() - T.t0 end -- seconds since Play began
function T.snap(name) print(string.format("SNAP %s %.3f", name, T.now())) end -- play.py saves the picture of this moment as name.png (needs --watch or --shots near it)
function T.log(...) print("[bot]", ...) end
function T.wait(s) return task.wait(s) end
function T.plr() return Players.LocalPlayer or Players:GetPlayers()[1] or Players.PlayerAdded:Wait() end
function T.char() local p = T.plr() return p.Character or p.CharacterAdded:Wait() end
function T.hum() return T.char():WaitForChild("Humanoid") end
function T.root() return T.char():WaitForChild("HumanoidRootPart") end
function T.untilTrue(fn, seconds, what) -- waits until fn() is true, an error when it never is
	local stop = os.clock() + (seconds or 10)
	while not fn() do
		if os.clock() > stop then error("[bot] waited in vain for " .. tostring(what or "it"), 2) end
		task.wait()
	end
end
function T.find(top, path) -- "MainMenu.Canvas.Play", or one name anywhere below
	local o = top
	for _, w in string.split(path, ".") do
		o = o:FindFirstChild(w) or o:FindFirstChild(w, true)
		if not o then return nil end
	end
	return o
end
-- client only
function T.gui(path) return T.find(T.plr():WaitForChild("PlayerGui"), path) end
function T.equip(name) -- a tool of the bag into the hand, nil = empty hands
	local h = T.hum()
	if not name then h:UnequipTools() return end
	local t = T.plr().Backpack:FindFirstChild(name) or T.char():FindFirstChild(name) or error("[bot] no tool " .. name, 2)
	h:EquipTool(t)
	return t
end
local function hud(event) T.plr().PlayerGui:WaitForChild("HitHUD"):WaitForChild(event):Fire() end
function T.fire(seconds) hud("FireDown") task.wait(seconds or 0.05) hud("FireUp") end
function T.reload() hud("ReloadPressed") end
function T.crouch(on) T.plr():SetAttribute("Crouch", on) end
function T.sprint(on) T.plr():SetAttribute("Sprint", on) end
function T.jump() T.hum().Jump = true end
function T.look(at, seconds) -- turns the view to a point (Vector3), at once or within some seconds
	local cam = workspace.CurrentCamera
	local from, t = cam.CFrame.LookVector, 0
	repeat
		local dt = if (seconds or 0) > 0 then RunService.RenderStepped:Wait() else 0
		t += dt
		local k = if (seconds or 0) > 0 then math.min(1, t / seconds) else 1
		local eye = cam.CFrame.Position
		cam.CFrame = CFrame.lookAt(eye, eye + from:Lerp((at - eye).Unit, k))
	until k >= 1
end
function T.go(to, seconds, near) -- walks straight to a point (y does not matter), looks where he goes. true = he got there
	local stop = os.clock() + (seconds or 20)
	while os.clock() < stop do
		local d = (to - T.root().Position) * Vector3.new(1, 0, 1)
		if d.Magnitude < (near or 1.5) then
			T.plr():Move(Vector3.zero)
			return true
		end
		T.plr():Move(d.Unit)
		RunService.RenderStepped:Wait()
	end
	T.plr():Move(Vector3.zero)
	return false
end
local camAt, camFov
function T.cam(from, to, fov) -- a free camera: from here, to there (the game goes on, the look of the map follows). T.cam() gives it back
	local cam = workspace.CurrentCamera
	if not from then
		camAt = nil
		RunService:UnbindFromRenderStep("BotCam1")
		RunService:UnbindFromRenderStep("BotCam2")
		return
	end
	local fresh = not camAt
	camAt, camFov = CFrame.lookAt(from, to), fov or 70
	if fresh then
		local function set() cam.CFrame, cam.FieldOfView, cam.Focus = camAt, camFov, camAt * CFrame.new(0, 0, -10) end
		RunService:BindToRenderStep("BotCam1", 204, set)
		RunService:BindToRenderStep("BotCam2", 3000, set)
	end
end
function T.clean(on) -- no buttons, no hands in the picture. T.clean(false) = back
	for _, g in T.plr().PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") then
			if on ~= false then
				g:SetAttribute("BotWas", g.Enabled)
				g.Enabled = false
			elseif g:GetAttribute("BotWas") ~= nil then
				g.Enabled = g:GetAttribute("BotWas")
			end
		end
	end
	for _, m in workspace.CurrentCamera:GetDescendants() do
		if m:IsA("BasePart") then m.LocalTransparencyModifier = if on ~= false then 1 else 0 end
	end
end
-- both sides
function T.men() local f = workspace:FindFirstChild("Enemies") return f and f:GetChildren() or {} end
-- server only
function T.put(at, look) -- the player to a place, feet on it
	local c = T.char()
	c:PivotTo(if look then CFrame.lookAt(at + Vector3.new(0, 3, 0), Vector3.new(look.X, at.Y + 3, look.Z)) else CFrame.new(at + Vector3.new(0, 3, 0)))
end
function T.soldier(at, look, extra) -- a soldier at a place (server), returns the part he comes out of
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CanCollide, p.CanQuery, p.Size = "BotSpawn", true, 1, false, false, Vector3.new(2, 1, 2)
	p.CFrame = CFrame.lookAt(at + Vector3.new(0, 0.5, 0), Vector3.new((look or at + Vector3.zAxis).X, at.Y + 0.5, (look or at + Vector3.zAxis).Z))
	p:SetAttribute("Enemy", "Soldier")
	for k, v in extra or {} do p:SetAttribute(k, v) end
	p.Parent = workspace
	return p
end
-- both sides
function T.script(source) -- runs Luau as a real script of the game. Only there require() gives the SAME modules the game uses (a require in a bot gives a second copy with its own values). Give answers back with shared.x = ...
	local client = RunService:IsClient()
	local s = Instance.new(if client then "LocalScript" else "Script")
	s.Name, s.Source = "BotScript", source
	s.Parent = if client then T.plr():WaitForChild("PlayerScripts") else game:GetService("ServerScriptService")
	return s
end
-- server only
function T.stop(value) game:GetService("StudioTestService"):EndTest(value or "done") end -- server: ends the whole run now
