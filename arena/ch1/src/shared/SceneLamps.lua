-- THE HIT: the lamps of a scene (ReplicatedStorage.SceneLamps, client): makes Light instances out of rows of numbers and moves them. Graphics alone writes their brightness, we give it the attribute B0.
-- Lamps.new() -> rig   rig:cut(rows) -> list of Light for Graphics.scene   rig:step(space, find)   rig:close()
-- a row = { name, kind = "point" | "spot", at, to, color = Color3, bright, range, angle, shadow = true, now = function(row copy, ...) } at and to = whatever find() turns into a Vector3 in the space
local Lamps = {}
Lamps.__index = Lamps

function Lamps.new()
	local host = Instance.new("Part")
	host.Name, host.Anchored, host.Transparency = "SceneLamps", true, 1
	host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = false, false, false, false
	host.Size, host.CFrame, host.Parent = Vector3.one, CFrame.new(), workspace
	return setmetatable({ host = host, made = {}, burning = {} }, Lamps)
end

function Lamps:cut(rows) -- the first ones with shadow get the shadows (LOW none, MEDIUM one, HIGH two)
	local list, lights = {}, {}
	for i, row in rows do
		local l = self.made[row]
		if not l then
			local at = Instance.new("Attachment")
			at.Name = row.name or "Lamp"
			at.Parent = self.host
			l = { at = at, light = Instance.new(row.kind == "spot" and "SpotLight" or "PointLight") }
			l.light.Enabled, l.light.Shadows = false, false
			l.light:SetAttribute("B0", 0)
			l.light.Parent = at
			self.made[row] = l
		end
		l.state, l.b = table.clone(row), nil -- every cut begins with the numbers of the row
		l.light.Color, l.light.Range = row.color or Color3.new(1, 1, 1), row.range or 16
		if row.kind == "spot" then
			l.light.Angle, l.light.Face = row.angle or 60, Enum.NormalId.Front
		end
		l.light:SetAttribute("Shadow", row.shadow and 1 or 0)
		list[i], lights[i] = l, l.light
	end
	self.burning = list
	return lights
end

local DOWN = Vector3.new(0, -400, 0)
function Lamps:step(space, find, ...)
	for _, l in self.burning do
		local s = l.state
		if s.now then
			s.now(s, ...)
		end
		local at = s.at and (find and find(s.at) or s.at) or DOWN
		if s.kind == "spot" and s.to then
			local to = find and find(s.to) or s.to
			local way = to - at
			if way.Magnitude > 0.01 then
				l.at.WorldCFrame = space * CFrame.lookAt(at, to, math.abs(way.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis)
			end
		else
			l.at.WorldPosition = space * at
		end
		local b = s.b or s.bright or 0
		if l.b ~= b then
			l.b = b
			l.light:SetAttribute("B0", b)
		end
	end
end

function Lamps:get(name) -- the state of a burning lamp by its name: write .b or .bright into it
	for _, l in self.burning do
		if l.state.name == name then
			return l.state
		end
	end
	return nil
end

function Lamps:close()
	table.clear(self.burning)
	table.clear(self.made)
	self.host:Destroy()
end
return Lamps
