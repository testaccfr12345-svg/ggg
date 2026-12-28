-- THE HIT: the player's health (ServerScriptService.Vitals). Everything that hurts him comes through hurt(). In a mission he never dies for Roblox:
-- at 1 point he is "Down", so there is no respawn, no new character, nothing to load again.
--   hurt(player, amount, from, kind) -> hit him?      from = where it came from (nil = nowhere), kind = "bullet" "fist" "blade" "blast" "fall"
--   safe(player, why, on)      nothing can hurt him as long as one reason is on · heal(player) · hum(player)
--   body(character)            a new character: Roblox may never kill it (PlayerServer calls it)
--   Down signal: player, kind
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Vitals = {}
local hitRemote = RS:FindFirstChild("PlayerHit") or Instance.new("RemoteEvent")
hitRemote.Name, hitRemote.Parent = "PlayerHit", RS
local down = Instance.new("BindableEvent")
Vitals.Down = down.Event
local LEAST = 1

function Vitals.hum(plr)
	local c = plr and plr.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function fall(plr, hum, kind)
	hum.Health = LEAST
	if not plr:GetAttribute("Down") then
		plr:SetAttribute("Down", kind)
		down:Fire(plr, kind)
	end
end
function Vitals.hurt(plr, amount, from, kind)
	local hum = Vitals.hum(plr)
	if not hum or hum.Health <= 0 or plr:GetAttribute("Down") or plr:GetAttribute("Safe") or not (amount > 0) then
		return false
	end
	amount *= plr:GetAttribute("Takes") or 1 -- a takedown is running: others hit him less
	if not (amount > 0) then
		return false
	end
	if not workspace:GetAttribute("Mission") then -- test ground: the old way, he dies and comes back
		hum:TakeDamage(amount)
	elseif hum.Health - amount < LEAST then
		fall(plr, hum, kind or "bullet")
	else
		hum.Health -= amount
	end
	hitRemote:FireClient(plr, from, amount, kind) -- from = nil: from nowhere, he sees and feels it all the same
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
-- somebody took the health past hurt() (an old script, a kill brick, the engine): in a mission that is a fall like every other, never a new character
function Vitals.body(c)
	local hum = c:WaitForChild("Humanoid", 20)
	if not hum then
		return
	end
	hum.BreakJointsOnDeath, hum.RequiresNeck = false, false
	local function mode()
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, workspace:GetAttribute("Mission") == nil)
	end
	mode()
	local watch = workspace:GetAttributeChangedSignal("Mission"):Connect(mode)
	hum.HealthChanged:Connect(function(h)
		local plr = Players:GetPlayerFromCharacter(c)
		if h <= 0 and plr and workspace:GetAttribute("Mission") then
			fall(plr, hum, "hurt")
		end
	end)
	c.Destroying:Once(function()
		watch:Disconnect()
	end)
end
Players.PlayerRemoving:Connect(function(plr)
	shields[plr] = nil
end)

return Vitals
