-- THE HIT: the long sound files lie in pieces of at most a minute on Roblox (ReplicatedStorage.Cuts). Made by audio/tools/cut.py, do not type in here.
-- Cuts.find(file, second) -> name of the piece, where it begins in the old file. A file that is not cut comes back as it is, 0
local Cuts = {}
Cuts.list = { -- old file -> { piece, second in the old file where it begins }
	HitAir = { { "HitAir_01", 0.000000 }, { "HitAir_02", 51.468750 }, { "HitAir_03", 93.093750 }, { "HitAir_04", 144.718750 }, { "HitAir_05", 198.343750 }, { "HitAir_06", 245.968750 }, { "HitAir_07", 297.593750 }, { "HitAir_08", 352.031250 } },
	HitFar = { { "HitFar_01", 0.000000 }, { "HitFar_02", 54.500000 }, { "HitFar_03", 104.550000 }, { "HitFar_04", 156.225000 }, { "HitFar_05", 210.686500 }, { "HitFar_06", 266.775000 }, { "HitFar_07", 325.280000 } },
	HitHands = { { "HitHands_01", 0.000000 }, { "HitHands_02", 58.849500 }, { "HitHands_03", 118.589000 }, { "HitHands_04", 171.546875 } },
	HitPlaces = { { "HitPlaces_01", 0.000000 }, { "HitPlaces_02", 59.343750 }, { "HitPlaces_03", 116.843750 }, { "HitPlaces_04", 170.687500 }, { "HitPlaces_05", 227.296875 }, { "HitPlaces_06", 282.875000 }, { "HitPlaces_07", 336.453125 }, { "HitPlaces_08", 390.062500 } },
	V_ELENA = { { "V_ELENA_01", 0.000000 }, { "V_ELENA_02", 59.799000 }, { "V_ELENA_03", 114.448000 }, { "V_ELENA_04", 173.825000 } },
	V_GUARDS = { { "V_GUARDS_01", 0.000000 }, { "V_GUARDS_02", 59.088000 }, { "V_GUARDS_03", 119.011000 }, { "V_GUARDS_04", 177.836000 }, { "V_GUARDS_05", 237.483000 }, { "V_GUARDS_06", 296.112000 } },
	V_PEOPLE = { { "V_PEOPLE_01", 0.000000 }, { "V_PEOPLE_02", 59.258000 }, { "V_PEOPLE_03", 118.466000 }, { "V_PEOPLE_04", 177.996000 }, { "V_PEOPLE_05", 236.359000 }, { "V_PEOPLE_06", 295.670000 }, { "V_PEOPLE_07", 353.807000 } },
	V_YOU = { { "V_YOU_01", 0.000000 }, { "V_YOU_02", 59.550000 }, { "V_YOU_03", 118.869000 }, { "V_YOU_04", 178.034500 }, { "V_YOU_05", 237.372000 }, { "V_YOU_06", 295.819000 } },
	V_NEW = { { "V_NEW_01", 0.000000 }, { "V_NEW_02", 58.656000 } },
	HitSteps = { { "HitSteps_01", 0.000000 }, { "HitSteps_02", 57.575000 } },
}
function Cuts.find(file, at)
	local pieces = Cuts.list[file]
	if not pieces then
		return file, 0
	end
	local best = pieces[1]
	for _, p in ipairs(pieces) do
		if p[2] <= at + 1e-4 then
			best = p
		end
	end
	return best[1], best[2]
end
return Cuts
