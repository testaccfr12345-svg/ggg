-- ShieldRule (ModuleScript, ReplicatedStorage) - 2026-11-27: the shield's rule - one copy for the server (ShieldBlock)
-- and the clients (an animal whose own client acts on its hit - a camel's kick throws, a croc / seal / walrus shoves -
-- asks it first, and sends the server the way the attack came).
-- A shield takes an attack when: the character holds the shield (a tool with ViewModel "ShieldAnim1") raised
-- (ShieldServer: ShieldUp / ShieldUpAt) for RAISE s at least, isn't knocked down, and the attack comes from within
-- CONE_DEG of straight ahead.
local M = {}

local SHIELD_VM = "ShieldAnim1"
-- (the shield is up 0.3 s into its raise clip "intoblock" - measured; a little less for the lag)
M.RAISE = 0.25
-- (how far round from straight ahead an attack can come and still meet the shield)
M.CONE_DEG = 75
local CONE = math.cos(math.rad(M.CONE_DEG))

function M.isUp(character)
	if typeof(character) ~= "Instance" or character:GetAttribute("ShieldUp") ~= true then
		return false
	end
	local tool = character:FindFirstChildOfClass("Tool")
	if not tool or tool:GetAttribute("ViewModel") ~= SHIELD_VM then
		return false
	end
	local at = character:GetAttribute("ShieldUpAt")
	return typeof(at) == "number" and workspace:GetServerTimeNow() - at >= M.RAISE
end

-- would the shield take an attack coming this way (dir: from the attacker toward the character)?
function M.faces(character, dir)
	if typeof(dir) ~= "Vector3" or dir ~= dir or not M.isUp(character) then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or character:GetAttribute("Ragdolled") == true then
		return false
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if flat.Magnitude < 0.05 or look.Magnitude < 0.05 then
		return false
	end
	-- (the attacker is the other way from the push: it must be in front)
	return look.Unit:Dot(-flat.Unit) >= CONE
end

-- the same for an attacker at `from`: (taken by the shield?, the attack's way - to send with the report)
function M.check(character, from)
	local root = typeof(character) == "Instance" and character:FindFirstChild("HumanoidRootPart")
	if not root or typeof(from) ~= "Vector3" then
		return false, nil
	end
	local way = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
	if way.Magnitude < 0.05 then
		return false, nil
	end
	way = way.Unit
	return M.faces(character, way), way
end

return M