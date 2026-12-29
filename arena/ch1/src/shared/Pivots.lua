-- THE HIT: every model stands on its own base point (ReplicatedStorage.Pivots). Real Roblox did not take the pivots out of our file, it took the middle of each model:
-- Marco's shop sank fifteen studs into the ground in the opening, and everything else that is put down with PivotTo was off by half its height (30 Dec 2026, his video of version 9).
-- tools/build.py writes the right place into the attribute Piv (tag Piv). Here it is set, once on each side, before anything else runs: build.py puts a require of this in front of every script.
local Tags = game:GetService("CollectionService")
local server = game:GetService("RunService"):IsServer()
local store = game:GetService("ReplicatedStorage")
local n = 0
local function right(m)
	local at = m:GetAttribute("Piv")
	if not at or m.PrimaryPart then
		return
	end
	local is = m.WorldPivot
	if (is.Position - at.Position).Magnitude > 0.002 or is.LookVector:Dot(at.LookVector) < 0.99999 or is.UpVector:Dot(at.UpVector) < 0.99999 then
		m.WorldPivot = at
		n += 1
	end
end
for _, m in Tags:GetTagged("Piv") do
	if server or not m:IsDescendantOf(workspace) then -- his side: only what lies in store, the world itself may have moved already
		right(m)
	end
end
if not server then -- on a slow line the store is not full yet when the first script runs
	Tags:GetInstanceAddedSignal("Piv"):Connect(function(m)
		if m:IsDescendantOf(store) then
			right(m)
		end
	end)
end
if n > 0 then
	print("Pivots: " .. n .. " put right")
end
return n
