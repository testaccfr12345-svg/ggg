-- THE HIT: the frame around every scene (ReplicatedStorage.SceneShell, client only, used by Stage and Film): who has the camera, film bars, black, eyelids, SKIP,
-- and ONE clean-up that always runs: at the end, after a skip, after an error, and when somebody throws the scene away in the middle.
-- Shell.open(o) -> shell, nil when somebody more important has the camera. o = { tag, cam = function(dt) -> CFrame, field of view, things = { what Control gives }, longest = seconds, skip = false }
-- SKIP: the first tap or key shows the word for 3 s (HudText.skip, top right), a second one on it (or any key) skips
-- shell:own(x)                    x goes at the end: Instance (Destroy), connection (Disconnect), thread (cancel) or function. The last one goes first
-- shell:frame(bar, black, lids)   bar = share of the screen of one film bar, black and lids 0 to 1. Only what changes is written
-- shell:close(how, free)          "end" | "skip" | "error" | "stop". free = what Control.free gets: { look = direction, blend = seconds, tool = name or false }
-- shell:wait() -> how             sleeps until it is closed
-- Shell.thumb(fn) -> connections  finger, mouse, stick: fn(Vector2 of degrees)   Shell.now() -> the open one   Shell.stop()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput = game:GetService("UserInputService")
local RS = script.Parent
local Control = require(RS:WaitForChild("Control"))
local HudText = require(RS:WaitForChild("HudText"))

local Shell = {}
Shell.__index = Shell
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local SHOWN = 3 -- seconds the word SKIP stays after the first touch
local now -- the one shell that is open

-- ===== the black pieces of the picture: made once, they stay for the whole game
local gui, pieces
local function plate(name, order)
	local f = Instance.new("Frame")
	f.Name, f.BorderSizePixel, f.BackgroundColor3, f.ZIndex = name, 0, Color3.new(), order
	f.Visible = false
	f.Parent = gui
	return f
end
local function makeGui()
	if gui and gui.Parent then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.DisplayOrder, gui.ResetOnSpawn, gui.Enabled = "SceneFrame", 2, false, false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pieces = { top = plate("Top", 3), low = plate("Low", 3), lidTop = plate("LidTop", 2), lidLow = plate("LidLow", 2), black = plate("Black", 4) }
	pieces.black.Size = UDim2.fromScale(1, 1)
	for _, name in { "low", "lidLow" } do
		pieces[name].AnchorPoint, pieces[name].Position = Vector2.new(0, 1), UDim2.fromScale(0, 1)
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end
local wrote = {}
local function high(name, share)
	if wrote[name] ~= share then
		wrote[name] = share
		pieces[name].Visible = share > 0.0005
		pieces[name].Size = UDim2.new(1, 0, share, share > 0 and 1 or 0)
	end
end
local function black(v)
	v = math.floor(v * 200 + 0.5) / 200
	if wrote.black ~= v then
		wrote.black = v
		pieces.black.Visible = v > 0
		pieces.black.BackgroundTransparency = 1 - v
	end
end

function Shell:frame(bar, dark, lids)
	if now ~= self then
		return
	end
	high("top", bar or 0)
	high("low", bar or 0)
	local lid = (lids or 0) * 0.5
	high("lidTop", lid)
	high("lidLow", lid)
	black(dark or 0)
end

-- ===== what has to go at the end
function Shell:own(x)
	if self.over then -- somebody asks too late: gone at once
		self.rest({ x })
	else
		table.insert(self.owned, x)
	end
	return x
end
local function rest(list)
	for i = #list, 1, -1 do
		local x = list[i]
		local ok, err = pcall(function()
			if typeof(x) == "Instance" then
				x:Destroy()
			elseif typeof(x) == "RBXScriptConnection" then
				x:Disconnect()
			elseif type(x) == "thread" then
				if coroutine.status(x) == "suspended" then
					task.cancel(x)
				end
			else
				x()
			end
		end)
		if not ok then
			warn("[Scene] clean-up: " .. tostring(err))
		end
	end
end
Shell.rest = rest

local function fadeAway(seconds) -- the black of a skip opens again by itself
	local t = 0
	local c
	c = RunService.RenderStepped:Connect(function(dt)
		t += math.min(dt, 0.1)
		if now or t >= seconds then
			c:Disconnect()
			if not now then
				black(0)
				gui.Enabled = false
			end
			return
		end
		black(1 - t / seconds)
	end)
end

function Shell:close(how, free)
	if self.over then
		return
	end
	self.over, self.how = true, how
	HudText.skip(false)
	for _, c in self.links do
		c:Disconnect()
	end
	local function clean()
		rest(self.owned)
		table.clear(self.owned)
		if self.token.alive then
			self.token:free(free or self.free or {})
		end
		if now == self then
			now = nil
			high("top", 0)
			high("low", 0)
			high("lidTop", 0)
			high("lidLow", 0)
			if how == "end" then
				black(0)
				gui.Enabled = false
			else
				fadeAway(0.35)
			end
		end
		if self.sleeper then
			local s = self.sleeper
			self.sleeper = nil
			task.spawn(s)
		end
	end
	if how == "skip" and self.token.alive then -- a quarter of a second to black, then everything changes behind it
		self.leaving = 0
		self.clean = clean
	else
		if how ~= "end" then
			black(1)
		end
		clean()
	end
end

function Shell:wait()
	if not self.over or self.leaving then
		self.sleeper = coroutine.running()
		coroutine.yield()
	end
	return self.how
end

-- ===== SKIP: the first touch (or key) shows the word, the second one on it skips
function Shell:offer()
	self.shownTill = os.clock() + SHOWN
	HudText.skip(true)
	local mine = self.shownTill
	task.delay(SHOWN + 0.02, function()
		if self.shownTill == mine and not self.over then
			self.shownTill = nil
			HudText.skip(false)
		end
	end)
end
local KEYS = { [Enum.KeyCode.Return] = true, [Enum.KeyCode.KeypadEnter] = true, [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonB] = true, [Enum.KeyCode.ButtonA] = true }
local function listen(self)
	local downAt = {}
	local function add(c)
		table.insert(self.links, c)
	end
	add(HudText.Skipped.Event:Connect(function()
		if self.shownTill then
			self:close("skip")
		end
	end))
	add(UserInput.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if KEYS[input.KeyCode] then
			if self.shownTill then
				self:close("skip")
			else
				self:offer()
			end
		elseif kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 then
			downAt[kind == Enum.UserInputType.Touch and input or 1] = input.Position
		end
	end))
	add(UserInput.InputEnded:Connect(function(input)
		local key = input.UserInputType == Enum.UserInputType.Touch and input or 1
		local from = downAt[key]
		downAt[key] = nil
		if not from or (input.Position - from).Magnitude >= 10 or self.over then -- a finger that drags looks around, it does not want to skip
			return
		end
		if not self.shownTill then
			self:offer()
		else -- the word stands at the top right: a thumb that lands beside it means it too
			local view = workspace.CurrentCamera.ViewportSize
			if input.Position.X > view.X * 0.72 and input.Position.Y < view.Y * 0.28 then
				self:close("skip")
			end
		end
	end))
end

-- ===== begin
function Shell.open(o)
	if now then -- never two at a time: the old one goes, cleanly
		now:close("stop")
	end
	makeGui()
	local self = setmetatable({ owned = {}, links = {}, over = false }, Shell)
	local cam = o.cam
	self.token = Control.take("scene", o.things or ALL, {
		tag = o.tag,
		noStick = true, -- the thumbstick of Roblox stays away from the picture
		longest = o.longest or 240,
		cam = cam and function(dt)
			if self.leaving then
				self.leaving += math.min(dt, 0.1)
				black(math.min(1, self.leaving / 0.25))
				if self.leaving >= 0.29 then
					self.leaving = nil
					self.clean()
				end
				return nil
			elseif self.over then
				return nil
			end
			local ok, cf, fov = xpcall(cam, debug.traceback, math.min(dt, 0.1)) -- the app was away: the scene stood still
			if not ok then
				warn("[Scene] " .. tostring(o.tag) .. " broke: " .. tostring(cf))
				self:close("error")
				return nil
			end
			return cf, fov
		end or nil,
		lost = function() -- the pause menu, a fall
			if self.leaving then
				self.leaving = nil
				self.clean()
			else
				self:close("stop")
			end
		end,
	})
	if not self.token then
		return nil
	end
	now = self
	gui.Enabled = true
	table.clear(wrote)
	self:frame(0, 0, 0)
	if o.skip ~= false then
		listen(self)
	end
	return self
end

-- finger, mouse or stick while somebody may look around in a scene: fn(Vector2 in degrees, left and up are plus). Gives the connections
function Shell.thumb(fn)
	local last = {}
	return {
		UserInput.InputChanged:Connect(function(input)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch then
				local p = Vector2.new(input.Position.X, input.Position.Y)
				if last[input] then
					fn((last[input] - p) * 0.12 * Control.lookSpeed)
				end
				last[input] = p
			elseif kind == Enum.UserInputType.MouseMovement then
				fn(Vector2.new(-input.Delta.X, -input.Delta.Y) * 0.06 * Control.lookSpeed)
			elseif input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude > 0.15 then
				fn(Vector2.new(-input.Position.X, input.Position.Y) * 1.4 * Control.lookSpeed)
			end
		end),
		UserInput.InputEnded:Connect(function(input)
			last[input] = nil
		end),
	}
end

function Shell.now()
	return now
end
function Shell.stop() -- whoever is on ends now
	if now then
		now:close("stop")
	end
end

return Shell
