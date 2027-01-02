-- HeadLook (LocalScript, StarterPlayer.StarterPlayerScripts) - 2026-12-06
-- The head looks where the camera looks (first and third person), on top of whatever animation plays: only the neck's
-- C0 is turned, about the neck, in the torso's own axes - the animations (Motor6D.Transform) are left alone. Your own
-- head follows your camera at once; everyone else's follows what their screen sends (HeadLookServer -> attributes).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("HeadLook")

local MAX_YAW = math.rad(70)
local BACK_YAW = math.rad(115)
local MAX_UP = math.rad(60)
local MAX_DOWN = math.rad(55)
local SPEED = 12
local SEND_EVERY = 0.1
local OTHERS_RANGE = 200

local looks = setmetatable({}, { __mode = "k" })
local necks = setmetatable({}, { __mode = "k" })

local function neckOf(character)
	local n = necks[character]
	if n and n.Parent and n.Part0 and n.Part1 then
		return n
	end
	n = nil
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == "Neck" then
			n = d
			break
		end
	end
	necks[character] = n
	return n
end

local function targetFor(torso, look)
	local d = torso.CFrame:VectorToObjectSpace(look)
	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = math.asin(math.clamp(d.Y, -1, 1))
	if math.abs(yaw) > BACK_YAW then
		yaw = 0
	end
	return math.clamp(pitch, -MAX_DOWN, MAX_UP), math.clamp(yaw, -MAX_YAW, MAX_YAW)
end

local function apply(neck, pitch, yaw, dt)
	local s = looks[neck]
	if not s then
		s = { c0 = neck.C0, pitch = 0, yaw = 0 }
		looks[neck] = s
	end
	local k = math.min(1, dt * SPEED)
	s.pitch += (pitch - s.pitch) * k
	s.yaw += (yaw - s.yaw) * k
	local c0 = CFrame.new(s.c0.Position) * CFrame.Angles(0, s.yaw, 0) * CFrame.Angles(s.pitch, 0, 0) * s.c0.Rotation
	if neck.C0 ~= c0 then -- (2026-12-06 lag pass, same results: not written again when it's already there)
		neck.C0 = c0
	end
end

local function usable(character)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	local neck = neckOf(character)
	if not neck or not neck.Enabled then
		return nil
	end
	return neck
end

local sentAt, sentPitch, sentYaw = 0, 0, 0

RunService:BindToRenderStep("HeadLook", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()

	local mine = player.Character
	local neck = mine and usable(mine)
	if neck and camera then
		local pitch, yaw = targetFor(neck.Part0, camera.CFrame.LookVector)
		if mine:GetAttribute("Sleeping") then
			pitch, yaw = 0, 0
		end
		apply(neck, pitch, yaw, dt)
		if now - sentAt >= SEND_EVERY and (math.abs(pitch - sentPitch) > 0.02 or math.abs(yaw - sentYaw) > 0.02) then
			sentAt, sentPitch, sentYaw = now, pitch, yaw
			remote:FireServer(pitch, yaw)
		end
	end

	for _, other in Players:GetPlayers() do
		local character = other ~= player and other.Character
		local head = character and character:FindFirstChild("Head")
		if head and camera and (head.Position - camera.CFrame.Position).Magnitude < OTHERS_RANGE then
			local n = usable(character)
			if n then
				local pitch = character:GetAttribute("HeadPitch")
				local yaw = character:GetAttribute("HeadYaw")
				apply(n, type(pitch) == "number" and pitch or 0, type(yaw) == "number" and yaw or 0, dt)
			end
		end
	end
end)
