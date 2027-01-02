local Debris = game:GetService("Debris")

local M = {}

M.IDS = {
	dig = { "rbxassetid://79215837439699", "rbxassetid://133278312875416" },
	plant = { "rbxassetid://118167342310432", "rbxassetid://105770627767581" },
	fert = { "rbxassetid://102562293690877", "rbxassetid://79774910480419" },
	land = { "rbxassetid://111529574331498", "rbxassetid://109833687106089" },
	bed = { "rbxassetid://111006082325487", "rbxassetid://102019161429763" },
	slot = { "rbxassetid://93843696169613", "rbxassetid://114343147068259" },
	growl = { "rbxassetid://71689804662448", "rbxassetid://90344798139162" },
	thirst = { "rbxassetid://131241169217769", "rbxassetid://99081064666405" },
	orca = { "rbxassetid://93884054844975", "rbxassetid://104983699693856" },
	faint = { "rbxassetid://94915842188113", "rbxassetid://138567703839539" },
	whoosh = { "rbxassetid://608600954" },
	pick = { "rbxassetid://74966137460940", "rbxassetid://137947404207191" },
	splash = { "rbxassetid://124473643016026" },
	swing = { "rbxassetid://6767836089", "rbxassetid://101128276867864" },
}

local rng = Random.new()

function M.play(where, ids, volume, speed, range)
	local holder
	if typeof(where) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = where
		holder.Parent = workspace.Terrain
	elseif typeof(where) == "Instance" and where.Parent then
		holder = where
	else
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = type(ids) == "table" and ids[rng:NextInteger(1, #ids)] or ids
	s.Volume = volume or 0.6
	s.PlaybackSpeed = (speed or 1) * rng:NextNumber(0.95, 1.05)
	s.RollOffMinDistance = 6
	s.RollOffMaxDistance = range or 50
	s.Parent = holder
	s:Play()
	Debris:AddItem(holder ~= where and holder or s, 4)
	return s
end

return M