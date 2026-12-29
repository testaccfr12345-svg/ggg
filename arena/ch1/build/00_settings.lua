-- the empty ground, the player, the light before a map comes.
-- Decided for the whole place: 1 player per server, everybody is R6, no streaming (maps are small, the scope looks far), light Realistic with ExtendLightRangeTo120, signals at once.
-- What a script can not write stands in base.rbxlx: MaxPlayers 1, GameSettingsAvatar R6, SignalBehavior Immediate, Technology Future, ExtendLightRangeTo120. (Published, Creator Hub decides about players and R6: set both there too.)
local L, SP, SSS, RS, SS = game:GetService("Lighting"), game:GetService("StarterPlayer"), game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")

K.fresh(workspace, "Part", "Baseplate", {
	Size = Vector3.new(512, 4, 512), Position = Vector3.new(0, -2, 0), Anchored = true,
	Material = Enum.Material.Concrete, Color = Color3.fromRGB(99, 95, 98),
	TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
})
K.fresh(workspace, "SpawnLocation", "SpawnLocation", {
	Size = Vector3.new(12, 1, 12), Position = Vector3.new(0, 0.5, 0), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, Duration = 0,
	TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
})

workspace.StreamingEnabled = false
SP.CameraMode = Enum.CameraMode.LockFirstPerson
SP.CameraMaxZoomDistance = 0.5
SP.CharacterWalkSpeed = 16
SP.CharacterUseJumpPower = false
SP.CharacterJumpHeight = 4.5
SP.EnableMouseLockOption = false
SP.AutoJumpEnabled = false
K.fresh(SP.StarterCharacterScripts, "Script", "Health", { Disabled = true }) -- an empty one: Roblox's own healing is off
game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

for _, c in L:GetChildren() do
	c:Destroy()
end
L.LightingStyle = Enum.LightingStyle.Realistic
L.PrioritizeLightingQuality = true
L.GlobalShadows = true
L.ClockTime, L.Brightness, L.ExposureCompensation = 14, 2, 0
L.Ambient, L.OutdoorAmbient = Color3.fromRGB(70, 70, 70), Color3.fromRGB(128, 128, 128)
L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.FogEnd = 1, 1, 100000

K.fresh(RS, "RemoteEvent", "GunRemote") -- the gun scripts wait for it
K.folder(SS, "Maps")
K.folder(SS, "Enemies")
K.folder(RS, "Things")
K.folder(RS, "Missions")

-- who bumps into whom (the same table as at the top of GunServer): Players · GunDebris shells · PlayerWall stops only the player · SeeThrough fences: stop men, not bullets and eyes · Sight only for rays · Held
local P = game:GetService("PhysicsService")
local GROUPS = { "Default", "Players", "GunDebris", "PlayerWall", "SeeThrough", "Sight", "Held" }
for i = 2, #GROUPS do
	pcall(function() P:RegisterCollisionGroup(GROUPS[i]) end)
end
for _, a in GROUPS do
	for _, b in GROUPS do
		P:CollisionGroupSetCollidable(a, b, true)
	end
end
for _, x in { { "Players", "GunDebris" }, { "GunDebris", "GunDebris" }, { "Held", "Players" }, { "PlayerWall", "Default" }, { "PlayerWall", "GunDebris" }, { "PlayerWall", "SeeThrough" }, { "PlayerWall", "Sight" }, { "PlayerWall", "Held" }, { "PlayerWall", "PlayerWall" },
	{ "Sight", "SeeThrough" }, { "Sight", "GunDebris" } } do
	P:CollisionGroupSetCollidable(x[1], x[2], false)
end
workspace:SetAttribute("AllOpen", _G.BUILD_FLAGS and _G.BUILD_FLAGS.opened or nil) -- build.py --open: a file for tests, every mission can be picked
workspace:SetAttribute("TestTools", _G.BUILD_FLAGS and _G.BUILD_FLAGS.tools or nil) -- build.py --tools: the BUG and REPORT buttons and the small line at the top. Off since 29 Dec 2026 (owner: "remove bug and report and that thing up there")
