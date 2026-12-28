-- THE HIT: what burns, smokes and falls in the film LIGHT (ReplicatedStorage.FilmFx, client), made with the tools of Flames and Shine. The fire is only light, smoke and sparks behind a half shut door, seen from the street: nobody is near it.
-- FilmFx.new(shop, room) -> fx   shop, room = CFrame of the two sets
-- fx:place(name, set)    the effects of this place begin, those of the one before are gone in the same picture. set = the Model of the set that stands there (window of the room)
-- fx:frame(T, seen)      every picture: the fire breathes, streaks on the road follow the car (seen.car, seen.carLit)
-- fx:close()             everything gone
local here = script.Parent
local Flames = require(here:WaitForChild("Flames"))
local Shine = require(here:WaitForChild("Shine"))
local Look = require(here:WaitForChild("FilmLook"))
local X = Flames.fx
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB

local FilmFx = {}
FilmFx.__index = FilmFx

function FilmFx.new(shop, room)
	return setmetatable({ shop = shop, room = room, live = {}, bands = {} }, FilmFx)
end

local function keep(self, handle)
	table.insert(self.live, handle)
	return handle
end
local function cloud(self, picture, home, set) -- one emitter of our own that lives as long as the place
	local e = X.emitter(home, picture, set)
	e.Enabled = true
	return keep(self, X.live({ things = { e, home }, last = 0, emitter = e }))
end
local function band(self, id, f) -- the long shine of a lamp on the wet road
	Shine.add(id, f)
	self.bands[id] = true
end

local BEGIN = {}
function BEGIN.day(self) -- dust in the light of the big door
	keep(self, Flames.motes(self.shop * CF(-0.5, 4, -4.6), { box = V(12, 7, 7), color = rgb(255, 232, 196), much = 0.45 })):dim(0.45)
end
function BEGIN.fire(self)
	local function at(x, y, z)
		return (self.shop * CF(x, y, z)).Position
	end
	self.fires = { keep(self, Flames.fire(at(-4.2, 0, -7.5), 6.5, 7)), keep(self, Flames.fire(at(1.4, 0, -13), 10, 9, { heat = 1.15 })), keep(self, Flames.fire(at(6.6, 0, -8), 5.5, 6)) }
	-- what comes out under the edge of the roll door, climbs along it and rolls out from under the awning
	cloud(self, "FxSmoke", X.ghost("FilmSmoke", V(11.5, 0.3, 0.4), self.shop * CF(0, 4.75, -0.1)), {
		Size = X.spread(0.25, 0, 1.5, 0.35, 3.6, 1, 6.2), Lifetime = NumberRange.new(2.6, 3.9), Speed = NumberRange.new(2.6, 4.4), SpreadAngle = Vector2.new(9, 14), Drag = 0.25, Acceleration = V(-0.7, 0.9, 1.3),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true, Rotation = NumberRange.new(-40, 40), RotSpeed = NumberRange.new(-9, 9),
		Color = X.tint(0, rgb(120, 66, 34), 0.18, rgb(62, 48, 42), 0.6, rgb(38, 38, 42), 1, rgb(34, 36, 42)), LightInfluence = 0, Transparency = X.seq(0, 1, 0.12, 0.35, 0.5, 0.55, 1, 1), Rate = 11 * X.share(),
	})
	cloud(self, "FxSpark", X.ghost("FilmSparks", V(11, 2.4, 0.6), self.shop * CF(0, 2.6, -0.6)), {
		Size = X.spread(0.4, 0, 0.09, 0.7, 0.06, 1, 0), Lifetime = NumberRange.new(1.3, 2.8), Speed = NumberRange.new(3, 7.5), SpreadAngle = Vector2.new(34, 34), Drag = 0.5, Acceleration = V(-1.6, 3.4, 2.4),
		Color = X.tint(0, rgb(255, 214, 140), 0.5, rgb(255, 132, 48), 1, rgb(190, 50, 20)), LightInfluence = 0, LightEmission = 1, Transparency = X.seq(0, 0, 0.7, 0.2, 1, 1), Rate = 26 * X.share(),
	})
	-- the glow between the slats of the roll door
	self.slits = {}
	for i = 0, 8 do
		local p = X.ghost("FilmSlit", V(12.9, 0.035, 0.03), self.shop * CF(0, 4.5 + i * 0.43, -0.655))
		p.Material, p.Transparency = Enum.Material.Neon, 0
		self.slits[i + 1] = p
	end
	keep(self, X.live({ things = table.clone(self.slits), last = 0 }))
	band(self, "filmDoor", { pos = at(0, 2.3, 0.3), top = 4.5, low = 0.2, width = 13.1, strength = 0.55, colour = rgb(255, 122, 44) })
end
function BEGIN.ashes(self) -- what his steps stir up
	keep(self, Flames.motes(self.shop * CF(-1, 2.2, -6.6), { box = V(6, 4, 6), color = rgb(206, 212, 224), much = 1.4 }))
end
function BEGIN.room(self, set) -- rain: on the glass, and falling in the yard behind it
	local window = set and set:FindFirstChild("Window")
	for _, name in { "GlassA", "GlassB", "GlassC" } do
		local g = window and window:FindFirstChild(name)
		if g then
			keep(self, Flames.drops(g, { kind = "rain", out = Vector3.zAxis * -1 }))
		end
	end
	for i, z in { -9, -13.5 } do
		local a, b = X.at((self.room * CF(-0.4 + i, 13, z)).Position), X.at((self.room * CF(-1.4 + i, -3, z)).Position)
		local sheet = X.beam("RainSheet", {
			Attachment0 = a, Attachment1 = b, Width0 = 15, Width1 = 15, TextureMode = Enum.TextureMode.Wrap, TextureLength = 18, TextureSpeed = 3.4 - 0.7 * i, LightEmission = 0.4,
			Color = ColorSequence.new(rgb(150, 165, 190)), Transparency = X.seq(0, 1, 0.15, 0.84, 0.85, 0.84, 1, 1),
		})
		keep(self, X.live({ things = { sheet, a, b }, last = 0 }))
	end
end

local function clear(self)
	for _, o in self.live do
		o:kill()
	end
	for id in self.bands do
		Shine.remove(id)
	end
	table.clear(self.live)
	table.clear(self.bands)
	self.fires, self.slits = nil, nil
end
function FilmFx:place(name, set)
	if self.now == name then
		return
	end
	self.now = name
	clear(self)
	if BEGIN[name] then
		BEGIN[name](self, set)
	end
end

local DIM, HOT = rgb(120, 40, 12), rgb(255, 172, 74)
function FilmFx:frame(T, seen)
	if self.now ~= "fire" then
		return
	end
	local f = Look.fire(T)
	for i, h in self.fires do
		h:dim(0.86 + 0.5 * (Look.fire(T + i * 0.37) - 1))
	end
	for i, p in self.slits do -- every slit flickers a little on its own, the upper ones are weaker
		p.Color = DIM:Lerp(HOT, math.clamp(0.62 * Look.fire(T * 1.1 + i * 0.21) - 0.045 * i, 0, 1))
	end
	Shine.set("filmDoor", { power = f })
	if seen.car and seen.carLit then -- two red lamps go away over the wet road
		local p = self.shop * (seen.car * V(0, 2.1, 8.4))
		if not self.bands.filmTail then
			band(self, "filmTail", { pos = p, top = 2.3 - 0.6, low = 1.9 - 0.6, width = 5, strength = 0.8, colour = rgb(255, 40, 26) })
		end
		Shine.set("filmTail", { pos = p })
	elseif self.bands.filmTail then
		Shine.remove("filmTail")
		self.bands.filmTail = nil
	end
end

function FilmFx:close()
	clear(self)
	self.now = nil
end

return FilmFx
