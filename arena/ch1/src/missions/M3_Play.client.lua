--@in StarterPlayer.StarterPlayerScripts
-- M3 HIS EYES: starts and ends the special plays of the mission (client). It sleeps in every other part. Which play is on follows from the beat and the flags, so after a fall it is always the right one.
--   three, caps: binoculars (M3_Glass) · bell: the strokes (M3_Bell) · seen: your picture (M3_Photo) · run: the strap (M3_Grip), and too far behind = black · hold: HOLD (M3_Grip) · book: the look down
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Missions = RS:WaitForChild("Missions")
if not Missions:FindFirstChild("M3") then
	return
end
local Control, Places = require(RS:WaitForChild("Control")), require(RS:WaitForChild("Places"))
local Kit, data = require(Missions:WaitForChild("M3_Kit")), require(Missions:WaitForChild("M3_Data"))
local function part(name)
	return require(Missions:WaitForChild(name))
end

local function chase() -- further behind him than data.lost.far for 6 s: he is gone (not counted while he hangs on the strap)
	local play = Kit.new()
	local far, left = data.lost.far, data.lost.seconds
	play:on(RunService.Heartbeat, function(dt)
		if Control.still() or Kit.flag("strap") then
			return
		end
		local man, root = Places.man("SPY"), Kit.root()
		local his = man and man:FindFirstChild("HumanoidRootPart")
		if his and root and (his.Position - root.Position).Magnitude > far then
			left -= math.min(dt, 0.2)
			if left <= 0 then
				left = data.lost.seconds
				Kit.event("lost") -- black, the mission starts again from the checkpoint
			end
		else
			left = data.lost.seconds
		end
	end)
	return play
end
local function yard() -- he looks down where the cap lay
	local play = Kit.new()
	local at, t, edge = Kit.at("CapFalls"), 0, Kit.at("Hold")
	local lead = 2.2
	play:step(function(dt)
		local eye = workspace.CurrentCamera.CFrame
		local root = Kit.root()
		lead -= dt
		if at and edge and root and lead > 0 and (root.Position - edge).Magnitude < 9 then -- his look is led there, softly
			local y0, p0 = Kit.angles(eye.LookVector)
			local y1, p1 = Kit.angles(at - eye.Position)
			local k = math.min(1, dt * 2.4)
			Control.turn(Kit.off(y0, y1) * k, (p1 - p0) * k)
		end
		local d = at and at - eye.Position
		t = d and d.Magnitude < 60 and d.Unit:Dot(eye.LookVector) > 0.94 and t + dt or 0
		if t > 0.35 then
			play:stop()
			Kit.event("looked")
		end
	end)
	return play
end
local function wanted() -- name of the play, how it starts
	local beat = workspace:GetAttribute("Beat")
	if workspace:GetAttribute("Mission") ~= "M3" or workspace:GetAttribute("Phase") ~= "play" or Control.owner("camera") == "down" then -- after a fall it is black for two seconds, then everything is given back at once: only then
		return nil
	elseif beat == "three" or beat == "caps" then
		return beat, function()
			return part("M3_Glass").start(beat)
		end
	elseif beat == "bell" and Kit.flag("rifle") then
		return "bell", part("M3_Bell").start
	elseif beat == "seen" then
		return Kit.flag("photo") and "photo" or nil, part("M3_Photo").start
	elseif beat == "run" then
		if Kit.flag("strap") then
			return "strap", part("M3_Grip").strap
		end
		return "chase", chase
	elseif beat == "hold" and Kit.flag("grab") and not Kit.flag("pulled") then
		return "hold", part("M3_Grip").man
	elseif beat == "book" and Kit.flag("sent") then
		return "yard", yard
	end
	return nil
end

local now, play, run = nil, nil, nil
local map, link = nil, nil
local function look()
	local name, start = wanted()
	local try = workspace:GetAttribute("Run")
	if name == now and try == run then
		return
	end
	if now == "hold" and Kit.flag("pulled") then -- he sits, the red cap lies at his feet: the first look goes down to him, not into the sky
		task.delay(0.55, function()
			local man = require(game:GetService("ReplicatedStorage").Places).man("SPY")
			local at = man and (man:FindFirstChild("Head") or man.PrimaryPart)
			local turn = at and Kit.turner(at.Position - workspace.CurrentCamera.CFrame.Position, 0.7)
			while turn and turn(task.wait()) do
			end
		end)
	end
	now, run = name, try
	if play then
		play:stop()
		play = nil
	end
	if name then
		task.spawn(function()
			local ok, made = xpcall(start, debug.traceback)
			if not ok then
				warn("M3_Play " .. name .. ": " .. tostring(made))
			elseif now ~= name or run ~= try then -- it began while the beat was already over
				made:stop()
			else
				play = made
			end
		end)
	end
end
local soon = false
local later
function later() -- beat, run and flags change together: look once when all of it is there
	if not soon then
		soon = true
		task.delay(0.05, function()
			soon = false
			local found = Places.map()
			if found ~= map then
				map = found
				if link then
					link:Disconnect()
				end
				link = map and map.AttributeChanged:Connect(function(name)
					if string.sub(name, 1, 2) == "F_" then
						if name == "F_letGo" and Kit.flag("letGo") then -- he puts the gun away
							Control.hand(false)
						end
						later()
					end
				end)
			end
			look()
		end)
	end
end
for _, name in ipairs({ "Mission", "Phase", "Beat", "Run", "MapReady" }) do
	workspace:GetAttributeChangedSignal(name):Connect(later)
end
workspace.ChildAdded:Connect(function(x) -- the words above may be here before the map itself
	if x.Name == workspace:GetAttribute("MapReady") then
		later()
	end
end)
Control.onChange(function(thing)
	if thing == "camera" then
		later()
	end
end)
later()
