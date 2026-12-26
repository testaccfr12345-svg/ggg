-- BoatSounds (StarterPlayerScripts, LocalScript) - the big sail raft's sounds on this screen (2026-12-06, user: "now for
-- the big boat" / "u make the sounds urself ... make sure theres no stuff like the background and echo"): water lapping
-- at the logs while it sits still, water rushing past under way (the two fade over with its speed), the odd sail flap
-- while the sail hangs slack (read off the sail bones BoatClient moves), and a creak from the tiller when the helm is put
-- over. All kept low (the user found the paddle raft's sounds too loud at first). Only rafts with a Tiller (the big one).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local IDS = {
	still = 128819765290361, -- (water lapping the logs, 10 s loop)
	sail = 120918142315384, -- (water rushing past under way, 10 s loop)
	flap = 83402802310511, -- (the sail flapping, 1.85 s)
	creak = 117690953136449, -- (the tiller creaking, 1.4 s)
}
local VOL = { still = 0.1, sail = 0.22, flap = 0.2, creak = 0.25 }
local RANGE = 160 -- (studs from the camera: past this its sounds stop)
local FULL_SPEED = 30 -- (studs/s: the rushing water is at its fullest from here)

local boats = {}

local function make(name, parent, looped, minD, maxD)
	local s = Instance.new("Sound")
	s.Name = "Boat_" .. name
	s.SoundId = "rbxassetid://" .. IDS[name]
	s.Looped = looped
	s.Volume = looped and 0 or VOL[name]
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = minD
	s.RollOffMaxDistance = maxD
	s.Parent = parent
	return s
end

local function setup(model, root)
	local att = Instance.new("Attachment")
	att.Name = "BoatWaterSounds"
	att.Position = Vector3.new(0, 0, 6) -- (toward the bow, about the water line)
	att.Parent = root
	local st = { att = att, root = root, vStill = 0, vSail = 0, creakAt = 0 }
	st.still = make("still", att, true, 10, 120)
	st.sail = make("sail", att, true, 12, 140)
	st.nextFlap = os.clock() + 2 + math.random() * 4
	st.creakSteer = tonumber(model:GetAttribute("BoatSteer")) or 0
	return st
end

local function drop(st)
	st.att:Destroy()
	for _, s in { st.flap, st.creak } do
		s:Destroy()
	end
end

local function playOnce(s, vol)
	s.PlaybackSpeed = 0.94 + math.random() * 0.12
	s.Volume = vol
	s.TimePosition = 0
	s:Play()
end

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local now = os.clock()
	for model, st in pairs(boats) do
		if not model.Parent or not st.root.Parent or not CollectionService:HasTag(model, "Raft") then
			drop(st)
			boats[model] = nil
		end
	end
	for _, model in ipairs(CollectionService:GetTagged("Raft")) do
		local root = model:FindFirstChild("RootPart")
		local tiller = model:FindFirstChild("Tiller")
		if not (root and tiller) then
			continue -- (the big sail raft only)
		end
		local st = boats[model]
		if not cam or (cam.CFrame.Position - root.Position).Magnitude > RANGE then
			if st then
				drop(st)
				boats[model] = nil
			end
			continue
		end
		if not st then
			st = setup(model, root)
			boats[model] = st
		end
		-- the water: lapping while it sits still, fading over into the rush past the bow as it gathers way; none on land
		local afloat = model:GetAttribute("Afloat") ~= false
		local speed = math.abs(tonumber(model:GetAttribute("BoatSpeed")) or 0)
		local way = math.clamp(speed / FULL_SPEED, 0, 1)
		local k = math.min(1, dt * 2)
		st.vStill += ((afloat and VOL.still * (1 - way * 0.8) or 0) - st.vStill) * k
		st.vSail += ((afloat and VOL.sail * math.sqrt(way) or 0) - st.vSail) * k
		st.still.Volume = st.vStill
		st.sail.Volume = st.vSail
		st.sail.PlaybackSpeed = 0.92 + 0.14 * way
		for _, s in { st.still, st.sail } do
			if not s.Playing then
				s.TimePosition = math.random() * 9
				s.Playing = true
			end
		end
		-- the sail: a flap now and then while it hangs slack. BoatClient pushes the sail's centre bone out ~1.5 x how full
		-- it is (full = sailing / wind from astern; slack = side wind, just a light flutter) - so a short push = slack
		local sail = model:FindFirstChild("Sail")
		local bones = root:FindFirstChild("root")
		local bone = bones and bones:FindFirstChild("sail center")
		if sail and bone and bone:IsA("Bone") then
			if not (st.flap and st.flap.Parent == sail) then
				if st.flap then
					st.flap:Destroy()
				end
				st.flap = make("flap", sail, false, 10, 100)
			end
			local slack = math.clamp((0.9 - bone.Transform.Position.Magnitude) / 0.6, 0, 1)
			st.slack = (st.slack or slack) + (slack - (st.slack or slack)) * k
			if now >= st.nextFlap then
				if st.slack > 0.35 then
					playOnce(st.flap, VOL.flap * (0.6 + 0.4 * st.slack))
					st.nextFlap = now + 3 + math.random() * 5
				else
					st.nextFlap = now + 0.5
				end
			end
		end
		-- the tiller: a creak when the helm is put well over, at most one every 6 s (user: "the steering noise dont make it
		-- happen too often" - was every 0.35 swing, 1.1 s apart)
		if not (st.creak and st.creak.Parent == tiller) then
			if st.creak then
				st.creak:Destroy()
			end
			st.creak = make("creak", tiller, false, 8, 90)
		end
		local steer = tonumber(model:GetAttribute("BoatSteer")) or 0
		if math.abs(steer - st.creakSteer) >= 0.6 then
			if now - st.creakAt >= 6 then
				playOnce(st.creak, VOL.creak)
				st.creakAt = now
			end
			st.creakSteer = steer
		end
	end
end)
