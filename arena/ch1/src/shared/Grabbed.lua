-- THE HIT: who draws the body of a man right now (ReplicatedStorage.Grabbed, only on the client). Exactly one at a time.
-- nil = his normal script (StreetAnim, SoldierAnim). "duel" fist fight, "takedown" choke or knife from behind, "fall" he dies, "keep" he lies there
local Grabbed = {}
local RANK = { duel = 1, takedown = 2, fall = 3, keep = 4 }
local has = {} -- not a weak table: Roblox may forget an Instance in there although it still stands in the world
local known = {}
local changed = Instance.new("BindableEvent")
Grabbed.changed = changed.Event -- model, who or nil, before, how, more

function Grabbed.who(model)
	return has[model]
end
function Grabbed.take(model, who) -- true = he is yours from this frame on. The one who had him asks who() every frame and stops
	local before = has[model]
	if before == who then
		return true
	elseif before and RANK[before] > RANK[who] then
		return false
	end
	has[model] = who
	if not known[model] then
		known[model] = true
		local gone
		local function forget() -- a new try, the end of the mission, or the server took him away: nobody keeps him in a list
			gone:Disconnect()
			has[model], known[model] = nil, nil
		end
		gone = model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(game) then
				forget()
			end
		end)
		model.Destroying:Once(forget)
	end
	changed:Fire(model, who, before)
	return true
end
-- how = nil: he lives, his normal script goes on from where the blocks are. "shot", "choke", "knife", "fists": he stays as he lies. more = { mild = true }: he breathes
function Grabbed.give(model, who, how, more)
	if has[model] ~= who then
		return false
	end
	has[model] = how and "keep" or nil
	changed:Fire(model, has[model], who, how, more)
	return true
end
return Grabbed
