function K.note(text)
	S.noteId = (S.noteId or 0) + 1
	local id = S.noteId
	UI.note.Text = text
	K.tween(UI.note, { TextTransparency = 0 }, 0.15)
	task.delay(2, function()
		if S.noteId == id then
			K.tween(UI.note, { TextTransparency = 1 }, 0.25)
		end
	end)
end

function K.sheet(w, h)
	local cover = K.new("TextButton", { Name = "Cover", Text = "", AutoButtonColor = false, Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 10, 9), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 20, Visible = false }, UI.window)
	K.corner(cover, 14)
	local card = K.frame(cover, 0, 0, w, h, 0, Color3.fromRGB(24, 29, 27), 14)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Active = true
	local function close()
		if S.cover ~= cover then
			return
		end
		S.cover = nil
		K.fade(cover, false, 0.12, function()
			cover:Destroy()
		end)
	end
	S.closeCover = close
	S.cover = cover
	return card, close, function()
		K.fade(cover, true, 0.14)
	end
end

function K.ask(title, note, yes, fn)
	if S.cover then
		return
	end
	local card, close, open = K.sheet(540, 226)
	K.text(card, 34, title, 26, 20, 480)
	K.text(card, 24, note, 26, 74, 490, { TextTransparency = 0.35 })
	K.button(card, 24, 138, 240, 64, "Cancel", { px = 27 }, close)
	K.button(card, 276, 138, 240, 64, yes, { red = true, px = 29 }, function()
		close()
		fn()
	end)
	open()
end

function K.message()
	if S.cover then
		return
	end
	local card, close, open = K.sheet(680, 264)
	K.text(card, 34, "Big message", 26, 20, 400)
	local count = K.text(card, 21, "0 / 80", 534, 32, 120, { TextXAlignment = RIGHT, TextTransparency = 0.45 })
	local box = K.frame(card, 24, 84, 632, 72, 0.5, CONFIG.Black)
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	local input = K.new("TextBox", { Name = "Input", Text = "", PlaceholderText = "Shows on everyone's screen", ClearTextOnFocus = false, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(27 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, box)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		if #input.Text > 80 then
			input.Text = string.sub(input.Text, 1, 80)
			return
		end
		count.Text = #input.Text .. " / 80"
	end)
	input.Focused:Connect(function()
		if touch then
			K.tween(card, { Position = UDim2.fromScale(0.5, 0.24) }, 0.2)
		end
	end)
	input.FocusLost:Connect(function()
		K.tween(card, { Position = UDim2.fromScale(0.5, 0.5) }, 0.2)
	end)
	K.button(card, 24, 176, 240, 64, "Cancel", { px = 27 }, close)
	K.button(card, 276, 176, 380, 64, "Send to everyone", { yellow = true, px = 29 }, function()
		local t = string.gsub(string.gsub(input.Text, "^%s+", ""), "%s+$", "")
		if t == "" then
			return
		end
		close()
		K.fire("BigMessage", t)
		K.note("Message sent")
	end)
	open()
end

function K.choose(card, title, fn)
	local o = K.new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 25, 23), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 10, Visible = false }, card)
	K.corner(o, 10)
	S.chooser = o
	local function close()
		K.fade(o, false, 0.1, function()
			o:Destroy()
		end)
	end
	K.button(o, 12, 12, 56, 52, "", { icon = "chevron-left" }, close)
	K.text(o, 25, title, 80, 20, W.Card - 90)
	local list = K.list(o, 12, 74, W.Card - 24, 372, 60)
	local people = K.players()
	for i, p in ipairs(people) do
		local b = K.press(list.sc, 0, (i - 1) * 68, W.Card - 24, 62, 0.945, function()
			fn(p)
			close()
		end)
		K.corner(K.head(b, p.id, 42, 12, 10), "round")
		K.text(b, 24, p.me and "You" or p.name, 66, 0, W.Card - 100, { Size = UDim2.fromOffset(W.Card - 100, 62), TextTruncate = Enum.TextTruncate.AtEnd })
		list.add(b, (i - 1) * 68, 62)
	end
	list.finish(#people * 68 - 6)
	K.fade(o, true, 0.12)
end

function K.state(id)
	S.playerState[id] = S.playerState[id] or { speed = 2, size = 3 }
	return S.playerState[id]
end

function P.Players()
	local f = K.pageFrame("Players")
	local E = { f = f }
	UI.players = E
	E.count = K.text(f, 27, "", W.X, 22, 230, { TextTransparency = 0.25 })
	K.button(f, W.X + 230, 18, 208, 54, "Bring everyone", { icon = "users-round", px = 23, isz = 24 }, function()
		K.fire("BringAll")
		K.note("Everyone is with you")
	end)
	K.button(f, W.X + 446, 18, 138, 54, "Heal all", { icon = "heart", px = 23, isz = 23 }, function()
		K.fire("HealAll")
		K.note("Everyone is healed")
	end)
	K.button(f, W.X + 592, 18, 184, 54, "Big message", { icon = "megaphone", px = 23, isz = 24 }, K.message)
	E.list = K.list(f, W.X, W.Top, 262, W.H)
	local cw = W.Width - 276
	local c = K.card(f, W.X + 276, W.Top, cw, W.H)
	E.head = K.head(c, player.UserId, 52, 16, 13)
	K.corner(E.head, "round")
	E.name = K.text(c, 28, "", 80, 7, 270, { TextTruncate = Enum.TextTruncate.AtEnd })
	E.user = K.text(c, 21, "", 80, 40, 270, { TextTransparency = 0.45, TextTruncate = Enum.TextTruncate.AtEnd })
	local function one(name, note)
		return function()
			K.fire(name, S.who)
			if note then
				K.note(string.format(note, E.pick.name))
			end
		end
	end
	E.send = K.button(c, cw - 206, 12, 190, 54, "Send animal", { icon = "crosshair", px = 24, isz = 24 }, function()
		local id = S.who
		K.goto(3, function()
			S.animalFor = { id = id, kind = "send" }
		end)
	end)
	local bw = (cw - 52) / 3
	local marks = {}
	local function flip(key, event)
		return function()
			local st = K.state(S.who)
			st[key] = not st[key]
			K.fire(event, S.who, st[key])
			K.select(marks[key], st[key])
		end
	end
	local acts = {
		{ "map-pin", "Go to", function() K.fire("GoTo", S.who) K.show(false) end },
		{ "magnet", "Bring", one("Bring", "%s is with you") },
		{ "eye", "Watch", function() K.fire("Watch", S.who) K.show(false) end },
		{ "backpack", "Inventory", function() K.goto(7) end },
		{ "heart", "Heal", one("Heal", "%s is healed") },
		{ "paw-print", "Make animal", function()
			local id = S.who
			K.goto(3, function()
				S.animalFor = { id = id, kind = "be" }
			end)
		end },
		{ "snowflake", "Freeze", flip("freeze", "Freeze"), "freeze" },
		{ "cage", "Cage", flip("cage", "Cage"), "cage" },
		{ "rocket", "Launch", one("Launch", "%s is flying") },
	}
	for i, a in ipairs(acts) do
		local b = K.press(c, 16 + ((i - 1) % 3) * (bw + 10), 78 + math.floor((i - 1) / 3) * 70, bw, 62, 0.945, a[3])
		b.Name = a[2]
		K.icon(b, a[1], 28, 28, 31, 0.1)
		K.text(b, 24, a[2], 52, 0, bw - 54, { Size = UDim2.fromOffset(bw - 54, 62) })
		if a[4] then
			marks[a[4]] = b
		end
	end
	local paints = {}
	local hw = (cw - 42) / 2
	for i, m in ipairs({ { "bird", "Can fly", "fly" }, { "shield", "No damage", "nodamage" } }) do
		local _, paint = K.toggle(c, 16 + (i - 1) * (hw + 10), 288, hw, 62, m[1], m[2], m[3], function()
			return S.who ~= nil and K.state(S.who)[m[3]] == true
		end, function(v)
			K.state(S.who)[m[3]] = v
			K.fire("PlayerToggle", S.who, m[3], v)
		end)
		table.insert(paints, paint)
	end
	for i, m in ipairs({ { "footprints", "Speed", "speed", Q.Speeds }, { "maximize-2", "Size", "size", Q.Sizes } }) do
		local sw = (cw - 92) / 2
		table.insert(paints, K.slider(c, 26 + (i - 1) * (sw + 40), 372, sw, m[1], m[2], m[4], function()
			return S.who and K.state(S.who)[m[3]] or (m[3] == "speed" and 2 or 3)
		end, function(v)
			K.state(S.who)[m[3]] = v
			K.fire("PlayerSlider", S.who, m[3], m[4][v])
		end))
	end
	function E.choose(p, tile)
		S.who = p.id
		E.pick = p
		if E.tile and E.tile ~= tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		K.select(tile, true)
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
		E.name.Text = p.name
		E.user.Text = "@" .. p.user
		for key, b in pairs(marks) do
			K.select(b, K.state(p.id)[key] == true, true)
		end
		for _, paint in ipairs(paints) do
			paint(true)
		end
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local people = K.players()
		E.count.Text = #people .. " in this world"
		local first, picked
		for i, p in ipairs(people) do
			local b
			b = K.press(E.list.sc, 0, (i - 1) * 76, 262, 68, 0.945, function()
				if S.who ~= p.id then
					E.choose(p, b)
				end
			end)
			b.Name = p.user
			K.corner(K.head(b, p.id, 46, 12, 11), "round")
			K.text(b, 25, p.name, 70, 0, p.me and 132 or 182, { Size = UDim2.fromOffset(p.me and 132 or 182, 68), TextTruncate = Enum.TextTruncate.AtEnd })
			if p.me then
				K.text(b, 21, "You", 198, 0, 50, { Size = UDim2.fromOffset(50, 68), TextXAlignment = RIGHT, TextTransparency = 0.45 })
			end
			E.list.add(b, (i - 1) * 76, 68)
			if i == math.min(2, #people) then
				first = { p, b }
			end
			if p.id == S.who then
				picked = { p, b }
			end
		end
		E.list.finish(#people * 76 - 8, true)
		picked = picked or first
		if picked then
			E.choose(picked[1], picked[2])
		end
		S.building = was
	end
	E.show = E.fill
	return f, E
end

function P.Inventory()
	local f = K.pageFrame("Inventory")
	local E = { f = f, slots = {} }
	UI.inventory = E
	K.button(f, W.X, 18, 56, 54, "", { icon = "chevron-left" }, function()
		K.goto(5)
	end)
	E.head = K.head(f, player.UserId, 46, W.X + 68, 22)
	K.corner(E.head, "round")
	E.title = K.text(f, 29, "", W.X + 126, 24, 440, { TextTruncate = Enum.TextTruncate.AtEnd })
	K.button(f, W.X + 588, 18, 188, 54, "Clear all", { icon = "trash", px = 23, isz = 23 }, function()
		local p = K.playerById(S.who)
		if p then
			K.ask("Clear everything", p.name .. " loses all items and armor.", "Clear", function()
				local inv = K.inventory(p.id)
				inv.armor, inv.bag, inv.bar = {}, {}, {}
				K.fire("ClearInventory", p.id)
				E.fill()
			end)
		end
	end)
	local function label(text, x, y)
		K.text(f, 22, text, x, y, 200, { TextTransparency = 0.4 })
	end
	label("Armor", W.X, 80)
	label("Backpack", W.X + 100, 80)
	label("Hotbar", W.X + 100, 432)
	local function slot(area, i, x, y, s)
		local b
		b = K.press(f, x, y, s, s, 0.945, function()
			E.choose(area, i)
		end)
		b.Name = area .. i
		table.insert(E.slots, { b = b, area = area, i = i, s = s })
	end
	for i = 1, 5 do
		slot("armor", i, W.X, 114 + (i - 1) * 87.5, 78)
	end
	for i = 1, 24 do
		slot("bag", i, W.X + 100 + ((i - 1) % 6) * 79, 114 + math.floor((i - 1) / 6) * 79, 72)
	end
	for i = 1, 6 do
		slot("bar", i, W.X + 100 + (i - 1) * 79, 470, 72)
	end
	local c = K.card(f, W.X + 588, W.Top, W.Card, W.H)
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(W.Card, 100) }, c)
	E.name = K.text(c, 29, "", 10, 114, W.Card - 20, { TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	E.amount = K.text(c, 22, "", 10, 150, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.45 })
	local function remove(event, note)
		return function()
			local p = K.playerById(S.who)
			local entry = p and E.area and K.inventory(p.id)[E.area][E.index]
			if not entry then
				return
			end
			K.inventory(p.id)[E.area][E.index] = nil
			K.fire(event, p.id, E.area, E.index, entry[1], entry[2])
			K.note(string.format(note, Q.ItemById[entry[1]].name))
			E.fill()
		end
	end
	E.take = K.button(c, 16, 198, W.Card - 32, 60, "Take it", { icon = "hand" }, remove("TakeItem", "You took %s"))
	E.delete = K.button(c, 16, 268, W.Card - 32, 60, "Delete it", { icon = "trash" }, remove("DeleteItem", "%s deleted"))
	K.button(c, 16, 382, W.Card - 32, 60, "Put an item in", { yellow = true, px = 28 }, function()
		local id = S.who
		K.goto(2, function()
			S.target = id
		end)
	end)
	function E.choose(area, i)
		local entry = K.inventory(S.who)[area][i]
		if not entry then
			area, i = nil, nil
		end
		E.area, E.index = area, i
		for _, s in ipairs(E.slots) do
			K.select(s.b, s.area == area and s.i == i)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		local it = entry and Q.ItemById[entry[1]]
		E.take.Visible = it ~= nil
		E.delete.Visible = it ~= nil
		E.name.Text = it and it.name or "Pick an item"
		E.amount.Text = it and (area == "armor" and "Wearing it" or "Amount " .. entry[2]) or ""
		if it then
			K.itemPicture(E.picture, it, 98, W.Card / 2, 50, 24)
		end
	end
	function E.fill()
		local p = K.playerById(S.who)
		if not p then
			K.goto(5)
			return
		end
		S.building = true
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
		E.title.Text = p.me and "Your inventory" or p.name .. "'s inventory"
		local inv = K.inventory(p.id)
		local pictures = {}
		for _, s in ipairs(E.slots) do
			for _, n in ipairs({ "Picture", "Fallback", "Count" }) do
				local o = s.b:FindFirstChild(n)
				if o then
					o:Destroy()
				end
			end
			local entry = inv[s.area][s.i]
			local it = entry and Q.ItemById[entry[1]]
			if it then
				local img, name = K.itemPicture(s.b, it, 54, s.s / 2, s.s / 2, 16)
				table.insert(pictures, { img, name })
				if s.area ~= "armor" and entry[2] > 1 then
					K.text(s.b, 20, tostring(entry[2]), 0, s.s - 28, s.s - 7, { Name = "Count", TextXAlignment = RIGHT })
				end
			end
		end
		K.checkPictures(pictures)
		E.choose(E.area or "", E.index or 0)
		S.building = false
	end
	function E.show()
		E.area, E.index = nil, nil
		E.fill()
	end
	return f, E
end

function K.inventory(id)
	S.inventories = S.inventories or {}
	local inv = S.inventories[id]
	if not inv then
		inv = { armor = {}, bag = {}, bar = {} }
		if CONFIG.ShowTest then
			inv.armor = { [1] = { "hide_helmet", 1 }, [2] = { "hide_chest", 1 }, [5] = { "hide_boots", 1 } }
			inv.bag = { { "planks", 64 }, { "stone", 40 }, { "rope", 12 }, { "leaves", 99 }, { "nails", 30 }, [7] = { "hide", 7 }, [8] = { "fiber", 55 }, [9] = { "cup_clean", 2 }, [11] = { "stone_sword", 1 }, [14] = { "scrap", 18 }, [15] = { "map", 1 } }
			inv.bar = { { "stone_axe", 1 }, { "torch", 5 }, { "stone_spear", 1 }, { "wooden_shield", 1 } }
		end
		S.inventories[id] = inv
		K.fire("GetInventory", id)
	end
	inv.armor = inv.armor or {}
	inv.bag = inv.bag or {}
	inv.bar = inv.bar or {}
	setmetatable(inv, { __index = function() return {} end })
	return inv
end

function P.Servers()
	local f = K.pageFrame("Servers")
	local E = { f = f }
	UI.serversPage = E
	K.search(f, W.X, 18, 370, "Player, world or code", function(t)
		S.search[3] = t
		E.fill()
	end)
	E.count = K.text(f, 24, "", W.X + 388, 27, 320, { RichText = true })
	K.button(f, W.X + 712, 18, 64, 54, "", { icon = "refresh-cw" }, function()
		K.fire("GetServers")
	end)
	E.list = K.list(f, W.X, W.Top, 500, W.H)
	E.none = K.text(f, 24, "Nothing found", W.X, 300, 500, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	local cw = W.Width - 514
	local c = K.card(f, W.X + 514, W.Top, cw, W.H)
	E.name = K.text(c, 28, "", 20, 9, cw - 40, { TextTruncate = Enum.TextTruncate.AtEnd })
	E.info = K.text(c, 22, "", 20, 43, cw - 40, { TextTransparency = 0.45 })
	K.frame(c, 20, 80, cw - 40, 1, 0.88, CONFIG.Text, 0)
	E.people = K.list(c, 0, 89, cw, 230, 60)
	E.hint = K.new("Frame", { Name = "Hint", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 326), Size = UDim2.fromOffset(cw, 32) }, c)
	local hw = K.width("Nobody can see you there", 22)
	K.icon(E.hint, "ghost", 25, cw / 2 - hw / 2 - 6, 16, 0.25)
	K.text(E.hint, 22, "Nobody can see you there", cw / 2 - hw / 2 + 16, 1, hw + 10, { TextTransparency = 0.25 })
	local function join(hidden)
		return function()
			if E.pick then
				K.fire("JoinServer", E.pick.id, hidden)
				K.note(hidden and "Joining hidden..." or "Joining...")
			end
		end
	end
	local jb = K.button(c, 16, 368, 106, 74, "Join\nnormal", { px = 22 }, join(false))
	E.go = K.button(c, 132, 368, cw - 148, 74, "Join hidden", { yellow = true, px = 31 }, join(true))
	function E.choose(s, tile)
		E.pick = s
		if E.tile and E.tile ~= tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		K.select(tile, true)
		E.name.Text = s.name
		E.info.Text = s.mode .. "  ·  open " .. s.time
		E.people.clear()
		for i, p in ipairs(s.players) do
			local r = K.new("Frame", { Name = p.name, BackgroundTransparency = 1, Position = UDim2.fromOffset(20, (i - 1) * 54), Size = UDim2.fromOffset(cw - 40, 50) }, E.people.sc)
			K.corner(K.head(r, p.id, 42, 0, 4), "round")
			K.text(r, 25, p.name, 58, 0, cw - 180, { Size = UDim2.fromOffset(cw - 180, 50), TextTruncate = Enum.TextTruncate.AtEnd })
			if p.owner then
				K.text(r, 21, "Owner", cw - 140, 0, 100, { Size = UDim2.fromOffset(100, 50), TextXAlignment = RIGHT, TextTransparency = 0.45 })
			end
			E.people.add(r, (i - 1) * 54, 50)
		end
		E.people.finish(#s.players * 54 - 4)
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local total, n = 0, 0
		local first, picked
		for _, s in ipairs(S.servers) do
			total += #s.players
			local hit = S.search[3] == "" or string.find(string.lower(s.name .. " " .. (s.code or "")), S.search[3], 1, true)
			for _, p in ipairs(s.players) do
				hit = hit or string.find(string.lower(p.name), S.search[3], 1, true)
			end
			if hit then
				local b
				b = K.press(E.list.sc, 0, n * 86, 500, 78, 0.945, function()
					if E.pick ~= s then
						E.choose(s, b)
					end
				end)
				b.Name = "Server" .. s.id
				K.text(b, 26, s.name, 18, 5, 270, { TextTruncate = Enum.TextTruncate.AtEnd })
				K.text(b, 22, s.mode .. "  ·  " .. s.time, 18, 39, 270, { TextTransparency = 0.45 })
				local shown = math.min(4, #s.players)
				for i = 1, shown do
					local h = K.head(b, s.players[i].id, 40, 356 - (shown - i) * 27, 19)
					h.ZIndex = 1 + i
					K.corner(h, "round")
				end
				K.text(b, 25, #s.players .. " / " .. s.max, 384, 0, 100, { Size = UDim2.fromOffset(100, 78), TextXAlignment = RIGHT, TextTransparency = #s.players >= s.max and 0.5 or 0 })
				E.list.add(b, n * 86, 78)
				first = first or { s, b }
				if E.pick and E.pick.id == s.id then
					picked = { s, b }
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		c.Visible = n > 0
		E.list.finish(n * 86 - 8)
		E.count.Text = string.format('<font color="#E9B949">%d</font> servers   <font color="#E9B949">%d</font> players', #S.servers, total)
		picked = picked or first
		if picked then
			E.choose(picked[1], picked[2])
		end
		S.building = was
	end
	function E.show()
		K.fire("GetServers")
		E.fill()
	end
	return f, E
end

Q.Tabs = { { "user", "Me" }, { "backpack", "Items" }, { "paw-print", "Animals" }, { "cloud-sun", "World" }, { "users", "Players" }, { "server", "Servers" } }
Q.Order = { "Me", "Items", "Animals", "World", "Players", "Servers", "Inventory" }
S.servers = {}
S.recent = {}
S.pages = {}

function K.goto(i, before)
	S.loot = false
	S.animalFor = nil
	if i ~= 2 then
		S.target = nil
	end
	if before then
		before()
	end
	if S.chooser and S.chooser.Parent then
		S.chooser:Destroy()
	end
	S.chooser = nil
	local prev = S.page
	local tab = i == 7 and 5 or i
	for j, t in ipairs(UI.tabs) do
		local on = j == tab
		local color = on and CONFIG.Dark or CONFIG.Text
		for _, g in ipairs({ { t.b, { BackgroundColor3 = on and CONFIG.Accent or CONFIG.White, BackgroundTransparency = on and 0 or 0.96 } }, { t.icon, { ImageColor3 = color, ImageTransparency = on and 0 or 0.2 } }, { t.text, { TextColor3 = color } } }) do
			if S.opening then
				for prop, v in pairs(g[2]) do
					g[1][prop] = v
				end
			else
				K.tween(g[1], g[2])
			end
		end
	end
	local e = S.pages[i]
	if not e then
		S.building = true
		local f, api = P[Q.Order[i]]()
		S.building = false
		e = { f = f, api = api }
		S.pages[i] = e
	end
	if prev and prev ~= i then
		K.settle(S.pages[prev].f)
		S.pages[prev].f.Visible = false
	end
	S.page = i
	e.f.Visible = true
	if e.api and e.api.show then
		e.api.show()
	end
	task.defer(function()
		for _, l in ipairs(S.lists) do
			if S.page == i and l.sc:IsDescendantOf(e.f) then
				l.paint()
			end
		end
	end)
	if prev ~= i and S.open then
		K.fade(e.f, true, 0.12)
	end
end

function K.resetAll()
	for key in pairs(S.on) do
		S.on[key] = false
	end
	S.playerState = {}
	for _, paint in ipairs(S.paints) do
		paint(false)
	end
	for _, reset in ipairs(S.resets) do
		reset()
	end
	K.fire("ResetAll")
	if S.page == 5 then
		UI.players.fill()
	end
	K.note("Everything is back to normal")
end

function K.show(on)
	if S.open == on or os.clock() < (S.lock or 0) then
		return
	end
	S.open = on
	S.lock = os.clock() + 0.22
	if on then
		player:SetAttribute("OpenUI", "Admin")
		UI.stage.Visible = true
		UI.dim.Visible = true
		UI.blur.Enabled = true
		if S.touchBefore == nil then
			S.touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		end
		S.opening = true
		K.goto(S.page == 7 and 5 or S.page or 1)
		S.opening = false
		UI.pop.Scale = 0.985
		TweenService:Create(UI.pop, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		K.fade(UI.window, true, 0.2)
	else
		if S.closeCover then
			S.closeCover()
		end
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
		K.fade(UI.window, false, 0.15, function()
			UI.stage.Visible = false
			UI.dim.Visible = false
			UI.blur.Enabled = false
		end)
	end
	K.tween(UI.dim, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }, 0.16)
	K.tween(UI.blur, { Size = on and CONFIG.BlurSize or 0 }, 0.16)
end

function K.build()
	UI.gui = K.new("ScreenGui", { Name = "HorizonAdmin", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		UI.gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	UI.action = K.new("BindableEvent", { Name = "Action" }, UI.gui)
	UI.setServers = K.new("BindableEvent", { Name = "SetServers" }, UI.gui)
	UI.setInventory = K.new("BindableEvent", { Name = "SetInventory" }, UI.gui)
	UI.models = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalPreviews")
	UI.blur = K.new("BlurEffect", { Name = "HorizonAdminBlur", Size = 0, Enabled = false }, Lighting)
	UI.dim = K.new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, UI.gui)
	UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1, Visible = false }, UI.gui)
	UI.fit = K.new("UIScale", {}, UI.stage)
	local function fit()
		local v = UI.gui.AbsoluteSize
		if v.X > 1 then
			local top = math.max(GuiService.TopbarInset.Max.Y, 36)
			local share = v.Y > 600 and 0.64 or 0.72
			UI.fit.Scale = math.min(v.Y * share / W.Size.Y, (v.Y - top - 20) / W.Size.Y, v.X * 0.9 / W.Size.X) * CONFIG.MenuScale
			UI.stage.Position = UDim2.new(0.5, 0, 0, top + (v.Y - top) / 2 - 2)
		end
	end
	UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
	UI.window = K.new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W.Size.X, W.Size.Y), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Active = true }, UI.stage)
	K.corner(UI.window, 14)
	UI.pop = K.new("UIScale", {}, UI.window)
	UI.note = K.text(UI.stage, 26, "", 279, 38, 1000, { Name = "Note", TextXAlignment = MID, TextTransparency = 1 })
	K.text(UI.window, 40, "Admin", 24, 14, 160, { Name = "Title" })
	local x = K.press(UI.window, W.Size.X - 66, 20, 48, 48, 0.915, nil)
	x:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	K.icon(x, "x", 25, 24, 24)
	local hit = K.new("TextButton", { Name = "CloseHit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(W.Size.X - 90, 4), Size = UDim2.fromOffset(86, 80), ZIndex = 6 }, UI.window)
	K.tap(hit, function()
		K.show(false)
	end)
	UI.tabs = {}
	for i, t in ipairs(Q.Tabs) do
		local b = K.press(UI.window, 18, 84 + (i - 1) * 66, 168, 58, 0.96, function()
			if S.page ~= i or S.loot or S.animalFor then
				K.goto(i)
			end
		end)
		b.Name = "Tab" .. t[2]
		UI.tabs[i] = { b = b, icon = K.icon(b, t[1], 28, 31, 29, 0.2), text = K.text(b, 26, t[2], 57, 0, 110, { Size = UDim2.fromOffset(110, 58) }) }
	end
	K.button(UI.window, 18, 484, 168, 58, "Reset all", { icon = "rotate-ccw", px = 23, isz = 23 }, K.resetAll)

	UI.setServers.Event:Connect(function(list)
		if type(list) ~= "table" then
			return
		end
		S.servers = list
		if S.page == 6 and S.open then
			UI.serversPage.fill()
		end
	end)
	UI.setInventory.Event:Connect(function(id, inv)
		if type(inv) ~= "table" then
			return
		end
		S.inventories = S.inventories or {}
		S.inventories[id] = inv
		if S.page == 7 and S.who == id then
			UI.inventory.fill()
		end
	end)
	player:GetAttributeChangedSignal("OpenUI"):Connect(function()
		if S.open and player:GetAttribute("OpenUI") ~= "Admin" then
			S.lock = 0
			K.show(false)
		end
	end)
	local function peopleChanged()
		if S.open and S.page == 5 then
			UI.players.fill()
		elseif S.open and S.page == 7 then
			UI.inventory.fill()
		end
	end
	Players.PlayerAdded:Connect(peopleChanged)
	Players.PlayerRemoving:Connect(function()
		task.defer(peopleChanged)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == CONFIG.OpenKey and not UserInputService:GetFocusedTextBox() then
			K.show(not S.open)
		end
	end)
	K.openButton()
	if CONFIG.ShowTest then
		K.testServers()
	end
end

function K.openButton()
	local gui = K.new("ScreenGui", { Name = "HorizonAdminButton", ResetOnSpawn = false, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.ClipToDeviceSafeArea = false
	end)
	local b = K.new("TextButton", { Name = "Open", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(17, 18, 22), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, gui)
	K.corner(b, "round")
	local glow = K.frame(b, 4, 4, 36, 36, 1, CONFIG.White, "round")
	K.icon(b, "shield-user", 21, 22, 22, 0, CONFIG.White)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			K.tween(glow, { BackgroundTransparency = 0.93 }, 0.08)
		end
	end)
	b.InputEnded:Connect(function()
		K.tween(glow, { BackgroundTransparency = 1 }, 0.12)
	end)
	K.tap(b, function()
		K.show(not S.open)
	end)
	local function place()
		local list = playerGui:FindFirstChild("HorizonPlayerList")
		local pill = list and list:FindFirstChild("PlayersButton", true)
		if pill and pill.AbsoluteSize.X > 1 then
			local p = pill.AbsolutePosition - gui.AbsolutePosition
			b.Position = UDim2.fromOffset(p.X + pill.AbsoluteSize.X + 8, p.Y)
		else
			b.Position = UDim2.fromOffset(math.max(0, GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X) + 104, math.max(0, 70 - 58))
		end
	end
	task.spawn(function()
		while gui.Parent do
			place()
			task.wait(1)
		end
	end)
end

function K.testServers()
	local people = { { id = 261, name = "Shedletsky" }, { id = 3, name = "Jane Doe" }, { id = 2, name = "Nova" }, { id = 1, name = "Sam" }, { id = 156, name = "Milo" } }
	local names = { "Shedletsky's world", "Iron Valley", "Milo's playground", "Island 7", "Fish town", "Base camp", "Night camp", "Copper hill" }
	local sizes = { 8, 5, 10, 3, 4, 1, 6, 2 }
	local times = { "2h 14m", "48m", "5h 02m", "12m", "1h 30m", "3m", "36m", "22m" }
	for i, name in ipairs(names) do
		local s = { id = i, name = name, mode = (i == 3 or i == 6) and "Creative" or "Survival", time = times[i], max = 10, code = "KB4" .. i, players = {} }
		for j = 1, sizes[i] do
			local p = people[(i + j - 2) % #people + 1]
			s.players[j] = { id = p.id, name = j > #people and p.name .. " " .. j or p.name, owner = j == 1 }
		end
		S.servers[i] = s
	end
end

function K.isAdmin()
	if CONFIG.ShowTest or player:GetAttribute("Admin") == true then
		return true
	end
	for _, id in ipairs(CONFIG.Admins) do
		if id == player.UserId then
			return true
		end
	end
	return false
end

if K.isAdmin() then
	K.build()
else
	local wait
	wait = player:GetAttributeChangedSignal("Admin"):Connect(function()
		if K.isAdmin() then
			wait:Disconnect()
			K.build()
		end
	end)
end
