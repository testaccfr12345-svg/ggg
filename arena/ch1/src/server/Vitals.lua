-- THE HIT: the player's health (ServerScriptService.Vitals). Everything that hurts him comes through hurt(). In a mission he never dies for Roblox:
-- at 1 point he is "Down", so there is no respawn, no new character, nothing to load again.
local RS = game:GetService("ReplicatedStorage")
local Vitals = {}
local hitRemote = RS:FindFirstChild("PlayerHit") or Instance.new("RemoteEvent")
hitRemote.Name, hitRemote.Parent = "PlayerHit", RS
local down = Instance.new("BindableEvent")
Vitals.Down = down.Event -- player, kind
local LEAST = 1

function Vitals.hum(plr)
	local c = plr.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
-- from = where it came from (nil = nowhere, a fall), kind = "bullet", "fist", "blade", "fall"
function Vitals.hurt(plr, amount, from, kind)
	local hum = Vitals.hum(plr)
	if not hum or hum.Health <= 0 or plr:GetAttribute("Down") or plr:GetAttribute("Safe") or not (amount > 0) then
		return false
	end
	amount *= plr:GetAttribute("Takes") or 1 -- a takedown is running: others hit him less
	if not (amount > 0) then
		return false
	end
	if not workspace:GetAttribute("Mission") then -- test yard: the old way, he dies and comes back
		hum:TakeDamage(amount)
	elseif hum.Health - amount < LEAST then
		hum.Health = LEAST
		plr:SetAttribute("Down", kind or "bullet")
		down:Fire(plr, kind or "bullet")
	else
		hum.Health -= amount
	end
	if from then
		hitRemote:FireClient(plr, from, amount, kind)
	end
	return true
end
local shields = {} -- player -> reasons why nothing can hurt him now
-- why = "still" (pause, app away), "scene", "mission", "duel" ...: everybody uses his own word, so nobody takes away the shield of somebody else
function Vitals.safe(plr, why, on)
	shields[plr] = shields[plr] or {}
	shields[plr][why] = on or nil
	plr:SetAttribute("Safe", next(shields[plr]) ~= nil or nil)
end
function Vitals.heal(plr) -- a new start
	shields[plr] = nil
	plr:SetAttribute("Safe", nil)
	local hum = Vitals.hum(plr)
	if hum then
		hum.Health = hum.MaxHealth
	end
	plr:SetAttribute("Down", nil)
end

return Vitals
