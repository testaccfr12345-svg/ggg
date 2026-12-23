function K.pageFrame(name)
	return K.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.window)
end

function K.card(parent, x, y, w, h)
	return K.frame(parent, x, y, w, h, 0.78, CONFIG.Black)
end

function K.get(key)
	return function()
		return S.on[key] == true
	end
end

function K.set(key)
	return function(v)
		S.on[key] = v
		K.fire("Toggle", key, v)
	end
end

function K.addToggle(page, ...)
	local a = { ... }
	local key = a[7]
	local _, paint = K.toggle(page, a[1], a[2], a[3], a[4], a[5], a[6], key, K.get(key), K.set(key))
	table.insert(S.paints, paint)
end

function K.addSlider(parent, x, y, w, icon, name, key, stops, base)
	S.sliders[key] = S.sliders[key] or base
	local paint = K.slider(parent, x, y, w, icon, name, stops, function()
		return S.sliders[key]
	end, function(i)
		S.sliders[key] = i
		K.fire("Slider", key, stops[i])
	end)
	table.insert(S.resets, function()
		S.sliders[key] = base
		paint(false)
	end)
end

S.paints = {}
S.resets = {}

Q.Speeds = { "0.5x", "1x", "1.5x", "2x", "3x", "4x", "5x", "7x", "10x" }
Q.Sizes = { "Tiny", "Small", "Normal", "Big", "Giant" }
Q.World = { "Stopped", "0.25x", "0.5x", "1x", "2x", "3x", "5x", "10x" }
Q.Weather = { { "sun", "Clear" }, { "cloud-rain", "Rain" }, { "cloud-rain-wind", "Heavy rain" }, { "cloud-lightning", "Storm" } }
Q.Powers = {
	{ "bird", "Fly", "fly" }, { "ghost", "Ghost", "ghost" }, { "brick-wall", "Noclip", "noclip" },
	{ "shield", "No damage", "nodamage" }, { "drumstick", "No hunger", "nohunger" }, { "swords", "One hit kill", "onehit" },
	{ "waves", "Walk on water", "waterwalk" }, { "scan-eye", "See through walls", "xray" }, { "dna", "All genetics", "genetics" },
	{ "hammer", "Free building", "freebuild" }, { "infinity", "Nothing runs out", "infinite" }, { "eye-off", "Hide UI", "hideui" },
}
Q.ItemChips = { "All", "Recent", "Tools", "Armor", "Food", "Parts", "Build" }
Q.AnimalChips = { "All", "Land", "Sea", "Birds", "Zombies" }
Q.Items = {}
for row in string.gmatch("@ITEMS@", "[^;]+") do
	local id, name, image, kind = string.match(row, "^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
	table.insert(Q.Items, { id = id, name = name, image = image ~= "" and "rbxassetid://" .. image or "", kind = kind })
end
Q.Animals = {}
for kind, names in string.gmatch("@ANIMALS@", "(%a+):([^;]+);") do
	for name in string.gmatch(names, "[^,]+") do
		table.insert(Q.Animals, { name = name, kind = kind })
	end
end
table.sort(Q.Animals, function(a, b)
	if (a.kind == "Zombies") ~= (b.kind == "Zombies") then
		return b.kind == "Zombies"
	end
	return a.name < b.name
end)
Q.ItemById = {}
for _, it in ipairs(Q.Items) do
	Q.ItemById[it.id] = it
end

function K.itemPicture(parent, item, size, x, y, px)
	local img = K.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = item.image, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
	local name = K.text(parent, px or 17, item.name, x - size / 2 - 10, y - size / 2, size + 20, { Name = "Fallback", Size = UDim2.fromOffset(size + 20, size), TextXAlignment = MID, TextWrapped = true, Visible = item.image == "" })
	return img, name
end

function K.checkPictures(list)
	S.pictureJob = (S.pictureJob or 0) + 1
	local job = S.pictureJob
	task.delay(1.5, function()
		if S.pictureJob ~= job then
			return
		end
		for _, e in ipairs(list) do
			if e[1].Parent then
				e[2].Visible = not e[1].IsLoaded
			end
		end
	end)
end

function K.modelPicture(parent, name, size, x, y)
	local source = UI.models and UI.models:FindFirstChild(name)
	if not source then
		return K.icon(parent, name == "Zombie" and "skull" or "paw-print", size * 0.62, x, y, 0.35)
	end
	local view = K.new("ViewportFrame", { Name = "Model", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Ambient = Color3.fromRGB(170, 170, 170), LightColor = CONFIG.White, LightDirection = Vector3.new(-1, -1, -0.6) }, parent)
	local copy = source:Clone()
	copy.Parent = view
	local cf, box = copy:GetBoundingBox()
	local cam = K.new("Camera", { FieldOfView = 30 }, view)
	local far = box.Magnitude / 2 / math.tan(math.rad(15)) * 1.05
	cam.CFrame = CFrame.lookAt(cf.Position + (cf.LookVector * 0.8 + cf.RightVector * 0.6 + Vector3.new(0, 0.3, 0)).Unit * far, cf.Position)
	view.CurrentCamera = cam
	return view
end

function P.Me()
	local f = K.pageFrame("Me")
	K.text(f, 27, "Your powers", W.X, 26, 400, { TextTransparency = 0.25 })
	local w = (W.Width - 24) / 3
	for i, m in ipairs(Q.Powers) do
		K.addToggle(f, W.X + ((i - 1) % 3) * (w + 12), W.Top + math.floor((i - 1) / 3) * 92, w, 80, m[1], m[2], m[3])
	end
	local c = K.card(f, W.X, 464, W.Width, 136)
	K.addSlider(c, 26, 38, 262, "footprints", "Walk speed", "walk", Q.Speeds, 2)
	K.addSlider(c, 341, 38, 262, "chevrons-up", "Jump height", "jump", Q.Speeds, 2)
	K.addSlider(c, 656, 38, 262, "maximize-2", "Your size", "size", Q.Sizes, 3)
	return f
end

function K.players()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		table.insert(list, { id = p.UserId, name = p.DisplayName, user = p.Name, me = p == player })
	end
	if CONFIG.ShowTest then
		for _, q in ipairs({ { 261, "Shedletsky", "Shedletsky" }, { 2, "Nova", "novaaa22" }, { 156, "Milo", "milo_builds" }, { 3, "Jane Doe", "Jane_Doe" }, { 1, "Sam", "sam_b" } }) do
			table.insert(list, { id = q[1], name = q[2], user = q[3] })
		end
	end
	table.sort(list, function(a, b)
		if a.me ~= b.me then
			return a.me == true
		end
		return string.lower(a.name) < string.lower(b.name)
	end)
	return list
end

function K.playerById(id)
	for _, p in ipairs(K.players()) do
		if p.id == id then
			return p
		end
	end
end

function K.look()
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1000, params)
	return hit and hit.Position or cam.CFrame.Position + cam.CFrame.LookVector * 60
end

function P.Items()
	local f = K.pageFrame("Items")
	local E = { f = f }
	UI.items = E
	K.search(f, W.X, 20, 392, "Search items", function(t)
		S.search[1] = t
		E.fill()
	end)
	K.button(f, W.X + 404, 20, 232, 56, "Clear inventory", { icon = "trash", px = 23, isz = 23 }, function()
		K.ask("Clear inventory", "Everything you carry is gone for good.", "Clear", function()
			K.fire("ClearInventory", player.UserId)
		end)
	end)
	S.chip.items = 1
	K.chips(f, W.X, W.Top, Q.ItemChips, function()
		return S.chip.items
	end, function(i)
		S.chip.items = i
		E.fill()
	end)
	E.list = K.list(f, W.X, 150, W.Grid, 450)
	E.none = K.text(f, 24, "Nothing found", W.X, 330, W.Grid, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	local c = K.card(f, W.X + 650, W.Top, W.Card, 512)
	E.card = c
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(W.Card, 120) }, c)
	E.name = K.text(c, 31, "", 10, 139, W.Card - 20, { TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	E.kind = K.text(c, 21, "", 10, 179, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.45 })
	local quick = {}
	local function paintQuick()
		for v, b in pairs(quick) do
			K.select(b, v == S.amount)
		end
	end
	local put = K.stepper(c, 16, 222, W.Card - 32, function()
		return S.amount
	end, function(v)
		S.amount = v
		paintQuick()
	end, 1, CONFIG.MaxItem)
	local qw = (W.Card - 32 - 24) / 4
	for i, v in ipairs({ 1, 100, 999, 9999 }) do
		local b = K.button(c, 16 + (i - 1) * (qw + 8), 294, qw, 52, tostring(v), { px = 22 }, function()
			put(v)
		end)
		quick[v] = b
	end
	paintQuick()
	local who = K.press(c, 16, 362, W.Card - 32, 60, 0.945, function()
		E.openWho()
	end)
	E.head = K.head(who, player.UserId, 40, 12, 10)
	K.corner(E.head, "round")
	E.who = K.text(who, 24, "To you", 64, 0, W.Card - 140, { Size = UDim2.fromOffset(W.Card - 140, 60), TextTruncate = Enum.TextTruncate.AtEnd })
	K.icon(who, "chevron-right", 24, W.Card - 58, 30, 0.4)
	E.give, E.giveText = K.button(c, 16, 436, W.Card - 32, 62, "Take", { yellow = true, px = 30 }, function()
		local it = E.pick
		if not it then
			return
		end
		if S.loot then
			K.fire("LootDrop", it.id, S.amount, K.look())
			K.note("Loot is falling")
			return
		end
		K.fire("GiveItem", S.target or player.UserId, it.id, S.amount)
		for i, id in ipairs(S.recent) do
			if id == it.id then
				table.remove(S.recent, i)
				break
			end
		end
		table.insert(S.recent, 1, it.id)
		S.recent[29] = nil
		local p = S.target and K.playerById(S.target)
		K.note(p and not p.me and "Gave " .. S.amount .. " " .. it.name .. " to " .. p.name or "You got " .. S.amount .. " " .. it.name)
	end)
	function E.paintWho()
		local p = S.target and K.playerById(S.target)
		if p and p.me then
			p = nil
		end
		if not p then
			S.target = nil
		end
		who.Visible = not S.loot
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. (p and p.id or player.UserId) .. "&w=150&h=150"
		E.who.Text = p and "To " .. p.name or "To you"
		E.giveText(S.loot and "Drop it" or p and "Give" or "Take")
	end
	function E.openWho()
		K.choose(c, "Who gets it?", function(p)
			S.target = p.id
			E.paintWho()
		end)
	end
	function E.choose(it, tile)
		E.pick = it
		if E.tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		if tile then
			K.select(tile, true)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		local img, name = K.itemPicture(E.picture, it, 118, W.Card / 2, 60, 24)
		name.Visible = false
		if it.image == "" then
			name.Visible = true
		end
		E.name.Text = it.name
		E.kind.Text = it.kind
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local source = Q.Items
		if S.chip.items == 2 then
			source = {}
			for _, id in ipairs(S.recent) do
				table.insert(source, Q.ItemById[id])
			end
		end
		local kind = Q.ItemChips[S.chip.items]
		local n = 0
		local pictures = {}
		for _, it in ipairs(source) do
			if (S.chip.items <= 2 or it.kind == kind) and (S.search[1] == "" or string.find(string.lower(it.name), S.search[1], 1, true)) then
				local x, y = (n % 7) * 91, math.floor(n / 7) * 91
				local b
				b = K.press(E.list.sc, x, y, 83, 83, 0.945, function()
					E.choose(it, b)
				end)
				b.Name = it.id
				local img, name = K.itemPicture(b, it, 62, 41.5, 41.5, 16)
				table.insert(pictures, { img, name })
				E.list.add(b, y, 83)
				if E.pick == it then
					E.tile = b
					K.select(b, true, true)
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		E.none.Text = S.chip.items == 2 and #S.recent == 0 and "Items you take show up here" or "Nothing found"
		E.list.finish(math.ceil(n / 7) * 91 - 8)
		K.checkPictures(pictures)
		S.building = was
	end
	E.fill()
	E.choose(Q.Items[1], E.list.rows[1].f)
	function E.show()
		E.paintWho()
		if S.chip.items == 2 then
			E.fill()
		end
	end
	return f, E
end

function P.Animals()
	local f = K.pageFrame("Animals")
	local E = { f = f }
	UI.animals = E
	K.search(f, W.X, 20, 392, "Search animals", function(t)
		S.search[2] = t
		E.fill()
	end)
	K.button(f, W.X + 404, 20, 232, 56, "Remove all", { icon = "trash", px = 23, isz = 23 }, function()
		K.ask("Remove all animals", "Every animal and zombie in this world goes away.", "Remove", function()
			K.fire("RemoveAnimals")
		end)
	end)
	S.chip.animals = 1
	K.chips(f, W.X, W.Top, Q.AnimalChips, function()
		return S.chip.animals
	end, function(i)
		S.chip.animals = i
		E.fill()
	end)
	E.list = K.list(f, W.X, 150, W.Grid, 352)
	E.none = K.text(f, 24, "Nothing found", W.X, 290, W.Grid, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	for i, m in ipairs({ { "heart", "Friendly", "friendly" }, { "paw-print", "Army", "army" }, { "cloud-rain", "Raining", "raining" }, { "skull", "Zombie waves", "waves" } }) do
		K.squareToggle(f, W.X + (i - 1) * 161, 512, 153, 88, m[1], m[2], m[3])
	end
	local c = K.card(f, W.X + 650, W.Top, W.Card, 512)
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(W.Card, 126) }, c)
	E.name = K.text(c, 31, "", 10, 137, W.Card - 20, { TextXAlignment = MID })
	local seg = K.frame(c, 16, 192, W.Card - 32, 60, 0.55, CONFIG.Black)
	local pill = K.frame(seg, 3, 3, (W.Card - 38) / 3, 54, 0.8, CONFIG.Text, 8)
	local texts = {}
	for i, name in ipairs({ "Tiny", "Normal", "Giant" }) do
		local w = (W.Card - 38) / 3
		local b = K.press(seg, 3 + (i - 1) * w, 3, w, 54, 1, function()
			if S.size == i then
				return
			end
			S.size = i
			E.paintSize(false)
		end)
		texts[i] = K.text(b, 23, name, 0, 0, w, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	end
	function E.paintSize(instant)
		local goal = { Position = UDim2.fromOffset(3 + (S.size - 1) * (W.Card - 38) / 3, 3) }
		if instant then
			pill.Position = goal.Position
		else
			K.tween(pill, goal, 0.18)
		end
		for i, t in ipairs(texts) do
			t.TextTransparency = i == S.size and 0 or 0.4
		end
	end
	E.paintSize(true)
	E.normal = K.new("Frame", { Name = "Normal", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, c)
	K.stepper(E.normal, 16, 266, W.Card - 32, function()
		return S.spawn
	end, function(v)
		S.spawn = v
		E.paint()
	end, 1, CONFIG.MaxAnimals)
	local hw = (W.Card - 42) / 2
	E.be = K.button(E.normal, 16, 344, hw, 66, "Be it", { icon = "user" }, function()
		K.fire("BeAnimal", player.UserId, E.pick.name, S.size)
		K.note("You are now a " .. string.lower(E.pick.name))
	end)
	E.ride = K.button(E.normal, 26 + hw, 344, hw, 66, "Ride it", { icon = "arrow-up" }, function()
		K.fire("RideAnimal", E.pick.name, S.size)
		K.show(false)
	end)
	E.who = K.new("Frame", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, c)
	E.whoHead = K.head(E.who, player.UserId, 72, W.Card / 2 - 36, 276)
	K.corner(E.whoHead, "round")
	E.whoText = K.text(E.who, 24, "", 10, 358, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.2 })
	local _, setGo = K.button(c, 16, 436, W.Card - 32, 62, "Spawn", { yellow = true, px = 29 }, function()
		local a = E.pick
		local m = S.animalFor
		if m then
			local p = K.playerById(m.id)
			if p then
				K.fire(m.kind == "send" and "SendAnimal" or "BeAnimal", p.id, a.name, S.size)
				K.note(m.kind == "send" and "The " .. string.lower(a.name) .. " hunts " .. p.name or p.name .. " is now a " .. string.lower(a.name))
			end
			K.goto(5)
			return
		end
		K.fire("SpawnAnimal", a.name, S.spawn, S.size, K.look())
		K.note("Spawned " .. S.spawn .. " " .. a.name)
	end)
	function E.paint()
		local m = S.animalFor
		local p = m and K.playerById(m.id)
		E.normal.Visible = m == nil
		E.who.Visible = m ~= nil
		if m and p then
			E.whoHead.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
			E.whoText.Text = m.kind == "send" and "It hunts " .. p.name or p.name .. " turns into it"
		end
		setGo(m and (m.kind == "send" and "Send it" or "Turn into it") or "Spawn " .. S.spawn)
	end
	function E.choose(a, tile)
		E.pick = a
		if E.tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		if tile then
			K.select(tile, true)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		K.modelPicture(E.picture, a.name, 122, W.Card / 2, 63)
		E.name.Text = a.name
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local kind = Q.AnimalChips[S.chip.animals]
		local n = 0
		for _, a in ipairs(Q.Animals) do
			if (S.chip.animals == 1 or a.kind == kind) and (S.search[2] == "" or string.find(string.lower(a.name), S.search[2], 1, true)) then
				local x, y = (n % 5) * 129, math.floor(n / 5) * 122
				local b
				b = K.press(E.list.sc, x, y, 120, 114, 0.945, function()
					E.choose(a, b)
				end)
				b.Name = a.name
				K.modelPicture(b, a.name, 70, 60, 46)
				K.text(b, 20, a.name, 2, 82, 116, { TextXAlignment = MID, TextTransparency = 0.15 })
				E.list.add(b, y, 114)
				if E.pick == a then
					E.tile = b
					K.select(b, true, true)
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		E.list.finish(math.ceil(n / 5) * 122 - 8)
		S.building = was
	end
	E.fill()
	E.choose(Q.Animals[1], E.list.rows[1].f)
	E.show = E.paint
	return f, E
end

function K.squareToggle(f, x, y, w, h, icon, name, key)
	local paint
	local b = K.square(f, x, y, w, h, icon, name, function()
		K.set(key)(not S.on[key])
		paint(false)
	end)
	function paint(instant)
		K.select(b, S.on[key] == true, instant)
	end
	paint(true)
	table.insert(S.paints, paint)
end

function K.clock(h)
	local m = math.floor(h * 60 + 0.5) % 1440
	local hh = math.floor(m / 60)
	return string.format("%d:%02d %s", (hh + 11) % 12 + 1, m % 60, hh < 12 and "AM" or "PM")
end

function P.World()
	local f = K.pageFrame("World")
	local E = { f = f }
	K.text(f, 27, "Time and weather", W.X, 26, 400, { TextTransparency = 0.25 })
	local c = K.card(f, W.X, W.Top, W.Width, 132)
	local label = K.text(c, 50, "", 26, 8, 210)
	local part = K.text(c, 22, "", 28, 74, 180, { TextTransparency = 0.4 })
	local tw = W.Width - 262
	for _, m in ipairs({ { "sunrise", 1 / 24 }, { "sun", 7 / 24 }, { "moon", 19 / 24 } }) do
		K.icon(c, m[1], 26, 236 + tw * m[2], 36, 0.35)
	end
	local track = K.frame(c, 236, 84, tw, 10, 0, CONFIG.White, 5)
	local night, dawn, day = Color3.fromRGB(58, 70, 104), Color3.fromRGB(217, 154, 99), Color3.fromRGB(169, 203, 216)
	K.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, night), ColorSequenceKeypoint.new(0.045, dawn), ColorSequenceKeypoint.new(0.13, day), ColorSequenceKeypoint.new(0.46, day), ColorSequenceKeypoint.new(0.56, dawn), ColorSequenceKeypoint.new(0.64, night), ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 46, 74)) }) }, track)
	local dot = K.frame(track, 0, 0, 30, 30, 0, CONFIG.Text, "round")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local function paint(h)
		dot.Position = UDim2.fromScale(((h - 5) % 24) / 24, 0.5)
		label.Text = K.clock(h)
		part.Text = h >= 5 and h < 11 and "Morning" or h >= 11 and h < 17 and "Day" or h >= 17 and h < 21 and "Evening" or "Night"
	end
	K.drag(c, 220, 56, tw + 32, 68, function(px, done)
		local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 0.9999)
		S.hour = (5 + math.floor(p * 288 + 0.5) / 12) % 24
		paint(S.hour)
		if done then
			K.fire("Time", S.hour)
		end
	end)
	local w4 = (W.Width - 36) / 4
	local tiles = {}
	for i, m in ipairs(Q.Weather) do
		tiles[i] = K.square(f, W.X + (i - 1) * (w4 + 12), 232, w4, 96, m[1], m[2], function()
			S.weather = m[2]
			K.fire("Weather", m[2])
			E.paint()
		end)
	end
	function E.paint()
		for i, m in ipairs(Q.Weather) do
			K.select(tiles[i], S.weather == m[2])
		end
	end
	local s = K.card(f, W.X, 340, W.Width, 98)
	K.addSlider(s, 26, 20, W.Width / 2 - 60, "gauge", "World speed", "world", Q.World, 4)
	K.text(s, 22, "Slows down or speeds up\neverything except you", W.Width / 2 + 20, 18, 400, { Size = UDim2.fromOffset(400, 60), TextTransparency = 0.4 })
	K.text(f, 25, "Chaos", W.X, 456, 300, { TextTransparency = 0.4 })
	K.square(f, W.X, 504, w4, 96, "zap", "Lightning", function()
		K.fire("Lightning", K.look())
		K.show(false)
	end)
	K.square(f, W.X + w4 + 12, 504, w4, 96, "activity", "Earthquake", function()
		K.fire("Earthquake")
		K.show(false)
	end)
	K.square(f, W.X + 2 * (w4 + 12), 504, w4, 96, "package", "Loot drop", function()
		K.goto(2, function()
			S.loot = true
		end)
	end)
	K.squareToggle(f, W.X + 3 * (w4 + 12), 504, w4, 96, "feather", "Low gravity", "lowgravity")
	function E.show()
		if not S.drag then
			S.hour = Lighting.ClockTime
			paint(S.hour)
		end
		S.building = true
		E.paint()
		S.building = false
	end
	table.insert(S.resets, function()
		S.weather = "Clear"
		E.paint()
	end)
	return f, E
end
