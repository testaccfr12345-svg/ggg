function K.note(text)
	S.noteId = (S.noteId or 0) + 1
	local id = S.noteId
	local label, stroke = UI.note, UI.noteStroke
	local base = UDim2.new(0.5, 0, 0, 8)
	local time = TweenInfo.new(0.4, QUINT, Enum.EasingDirection.Out)
	label.Text = text
	label.TextTransparency = 1
	stroke.Transparency = 1
	K.slide(label, base, -28, 0, 0.4, QUINT)
	TweenService:Create(label, time, { TextTransparency = 0 }):Play()
	TweenService:Create(stroke, time, { Transparency = 0.7 }):Play()
	task.delay(2.4, function()
		if S.noteId == id then
			local out = TweenInfo.new(0.2, QUAD, Enum.EasingDirection.In)
			K.slide(label, base, 0, -14, 0.2, QUAD)
			TweenService:Create(label, out, { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, out, { Transparency = 1 }):Play()
		end
	end)
end

function K.sheet(w, h, title)
	local card = K.new("Frame", { Name = "Popup", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0, BorderSizePixel = 0, Visible = false }, UI.overStage)
	K.corner(card, 14)
	K.text(card, 34, title, 24, 18, w - 48, { Name = "Title", Cut = true })
	local function close()
		if S.cover ~= card then
			return
		end
		S.cover = nil
		K.tween(UI.over, { BackgroundTransparency = 1 }, 0.14)
		K.fade(card, false, 0.12, function()
			card:Destroy()
			if not S.cover then
				UI.over.Visible = false
			end
		end)
	end
	S.closeCover = close
	S.cover = card
	return card, close, function()
		UI.over.Visible = true
		K.tween(UI.over, { BackgroundTransparency = 0.3 }, 0.18)
		K.slide(card, UDim2.fromScale(0.5, 0.5), -20, 0, 0.32, QUINT)
		K.fade(card, true, 0.32, nil, QUINT)
	end
end

function K.hold(b, fn)
	local fill = K.new("Frame", { Name = "HoldFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Red, BorderSizePixel = 0, ZIndex = 0 }, b)
	K.corner(fill, 12)
	local grad = K.new("UIGradient", { Offset = Vector2.new(-0.501, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }) }, fill)
	local id, done = 0, false
	local running
	local function go(x, info)
		if running then
			running:Cancel()
		end
		running = TweenService:Create(grad, info, { Offset = Vector2.new(x, 0) })
		running:Play()
	end
	local function mine(input)
		return input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1
	end
	b.InputBegan:Connect(function(input)
		if done or not mine(input) then
			return
		end
		id += 1
		local now = id
		local left = (0.499 - grad.Offset.X) * CONFIG.HoldTime
		go(0.499, TweenInfo.new(left, Enum.EasingStyle.Linear))
		task.delay(left, function()
			if id == now and not done then
				done = true
				fn()
			end
		end)
	end)
	b.InputEnded:Connect(function(input)
		if mine(input) and not done then
			id += 1
			go(-0.501, TweenInfo.new(0.2, QUAD, Enum.EasingDirection.Out))
		end
	end)
end

function K.ask(o)
	if S.cover then
		return
	end
	local card, close, open = K.sheet(500, 262, o.title)
	local thumb = K.frame(card, 24, 78, 80, 80, 0.75, CONFIG.Black, 12)
	if o.head then
		K.corner(K.head(thumb, o.head, 80, 0, 0), 12)
	else
		K.icon(thumb, o.icon, 46, 40, 40)
	end
	K.text(card, 27, o.name, 122, 81, 354, { Cut = true })
	K.text(card, 21, o.text, 122, 118, 354, { T = 0.4, Cut = true })
	local function yes()
		close()
		o.fn()
	end
	K.corner12(K.button(card, 24, 180, 220, 58, "Cancel", { px = 27 }, close))
	local b = K.button(card, 256, 180, 220, 58, o.yes, { px = 27, yellow = not o.hold }, not o.hold and yes or nil)
	K.corner12(b)
	if o.hold then
		b.BackgroundColor3 = CONFIG.Red
		b.BackgroundTransparency = 0.76
		K.hold(b, yes)
	end
	open()
end

function K.corner12(b)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 12)
end

function K.announceLook(parent, y, w)
	local tw = K.width("Announcement", 19)
	local gold = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 150)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 226, 150)), ColorSequenceKeypoint.new(0.8, CONFIG.Accent), ColorSequenceKeypoint.new(1, CONFIG.Accent) })
	K.icon(parent, "megaphone", 21, w / 2 - tw / 2 - 4, y + 14, 0, CONFIG.Accent)
	local head = K.text(parent, 19, "Announcement", w / 2 - tw / 2 + 16, y, tw + 10, { TextColor3 = CONFIG.White })
	K.new("UIGradient", { Rotation = 90, Color = gold }, head)
	return K.text(parent, 26, "", 24, y + 30, w - 48, { H = 80, TextColor3 = CONFIG.White, TextWrapped = true, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Top })
end

function K.message(o)
	if S.cover then
		return
	end
	local card, close, open = K.sheet(660, 420, o.title)
	K.text(card, 22, o.who, 24, 64, 480, { T = 0.4, Cut = true })
	local count = K.text(card, 22, "0 / 80", 516, 64, 120, { TextXAlignment = RIGHT, T = 0.4 })
	local box = K.frame(card, 24, 102, 612, 64, 0.6, CONFIG.Black, 12)
	local input = K.input(box, 27, { PlaceholderText = "Write your message", Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	local view = K.frame(card, 24, 178, 612, 146, 0.7, CONFIG.Black, 12)
	local words = K.announceLook(view, 14, 612)
	words.Name = "Preview"
	local send
	local function paint()
		local empty = not string.find(input.Text, "%S")
		count.Text = #input.Text .. " / 80"
		words.Text = empty and "This is how they see it" or input.Text
		words.TextTransparency = empty and 0.55 or 0
		if send then
			K.tween(send, { BackgroundTransparency = empty and 0.6 or 0 })
		end
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		if #input.Text > 80 then
			input.Text = string.sub(input.Text, 1, 80)
			return
		end
		K.settle(card)
		paint()
	end)
	input.Focused:Connect(function()
		if touch then
			K.tween(card, { Position = UDim2.new(0.5, 0, 0.5, 224 - S.half) }, 0.25)
		end
	end)
	input.FocusLost:Connect(function()
		K.tween(card, { Position = UDim2.fromScale(0.5, 0.5) }, 0.25)
	end)
	K.corner12(K.button(card, 24, 338, 300, 58, "Cancel", { px = 27 }, close))
	send = K.button(card, 336, 338, 300, 58, o.yes, { yellow = true, px = 27 }, function()
		local text = string.gsub(string.gsub(input.Text, "^%s+", ""), "%s+$", "")
		if text == "" then
			return
		end
		close()
		o.fn(text)
	end)
	K.corner12(send)
	send.BackgroundTransparency = 0.6
	paint()
	open()
end

function K.choose(card, title, fn)
	local o = K.new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 25, 23), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 10, Visible = false }, card)
	K.corner(o, 10)
	S.chooser = o
	local function close()
		S.chooser = nil
		K.fade(o, false, 0.1, function()
			o:Destroy()
		end)
	end
	S.closeChooser = close
	K.button(o, 12, 12, 56, 52, "", { icon = "chevron-left" }, close)
	K.text(o, 25, title, 80, 20, W.Card - 90)
	local list = K.list(o, 12, 74, W.Card - 24, card.Size.Y.Offset - 86, 60)
	local people = K.players()
	for i, p in ipairs(people) do
		local b = K.press(list.sc, 0, (i - 1) * 68, W.Card - 24, 62, 0.945, function()
			fn(p)
			close()
		end)
		K.corner(K.head(b, p.id, 42, 12, 10), "round")
		K.text(b, 24, p.me and "You" or p.name, 66, 0, W.Card - 100, { H = 62, Cut = true })
		list.add(b, (i - 1) * 68, 62)
	end
	list.finish(#people * 68 - 6)
	K.enter(o)
end

function K.state(id)
	S.playerState[id] = S.playerState[id] or { speed = 2, size = 3 }
	return S.playerState[id]
end

function P.Players()
	local f = K.pageFrame("Players")
	local E = { f = f }
	UI.players = E
	E.list = K.list(f, W.X, W.Top, 262, W.H)
	local cw = W.Width - 276
	local all = K.card(f, W.X + 276, W.Top, cw, W.H)
	all.Name = "Everyone"
	all.Visible = false
	K.text(all, 28, "Everyone", 20, 7, 270)
	E.count = K.text(all, 21, "", 20, 40, 270, { T = 0.45 })
	for i, m in ipairs({
		{ "users-round", "Bring everyone", "They all come to you", function()
			K.fire("BringAll")
			K.note("Everyone is with you")
		end },
		{ "heal", "Heal all", "Everyone gets full health", function()
			K.fire("HealAll")
			K.note("Everyone is healed")
		end },
		{ "megaphone", "Big message", "Shows on everyone's screen", function()
			K.message({ title = "Big message", who = "Everyone in this server sees it", yes = "Send", fn = function(text)
				K.fire("BigMessage", text)
				K.show(false)
				K.preview(text)
			end })
		end },
	}) do
		local b = K.press(all, 16, 82 + (i - 1) * 98, cw - 32, 88, 0.945, m[4])
		b.Name = m[2]
		K.icon(b, m[1], 36, 46, 44, 0.1)
		K.text(b, 27, m[2], 88, 9, cw - 140)
		K.text(b, 22, m[3], 88, 46, cw - 140, { T = 0.45 })
	end
	local c = K.card(f, W.X + 276, W.Top, cw, W.H)
	E.head = K.head(c, player.UserId, 52, 16, 13)
	K.corner(E.head, "round")
	E.name = K.text(c, 28, "", 80, 7, 270, { Cut = true })
	E.user = K.text(c, 21, "", 80, 40, 270, { T = 0.45, Cut = true })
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
			S.from = 5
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
		{ "heal", "Heal", one("Heal", "%s is healed") },
		{ "paw-print", "Make animal", function()
			local id = S.who
			K.goto(3, function()
				S.from = 5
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
		K.text(b, 24, a[2], 52, 0, bw - 54, { H = 62 })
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
		all.Visible = p.id == "all"
		c.Visible = p.id ~= "all"
		if p.id == "all" then
			return
		end
		E.head.Image = K.face(p.id)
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
		table.insert(people, 1, { id = "all", name = "Everyone", user = "everyone", count = #people })
		local first, picked
		for i, p in ipairs(people) do
			local b
			b = K.press(E.list.sc, 0, (i - 1) * 76, 262, 68, 0.945, function()
				if S.who ~= p.id then
					E.choose(p, b)
				end
			end)
			b.Name = p.user
			if p.count then
				K.icon(b, "users-round", 32, 35, 34, 0.1)
			else
				K.corner(K.head(b, p.id, 46, 12, 11), "round")
			end
			local tag = p.me and "You" or p.count and tostring(p.count)
			K.text(b, 25, p.name, 70, 0, tag and 132 or 182, { H = 68, Cut = true })
			if tag then
				K.text(b, 21, tag, 198, 0, 50, { H = 68, TextXAlignment = RIGHT, T = 0.45 })
			end
			E.list.add(b, (i - 1) * 76, 68)
			if i == math.min(3, #people) then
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
	local c = K.card(f, W.X + 588, W.Top, W.Card, W.H)
	E.head = K.head(c, player.UserId, 46, 16, 14)
	K.corner(E.head, "round")
	E.title = K.text(c, 26, "", 74, 18, W.Card - 90, { Cut = true })
	K.trash(c, 382, function()
		local p = K.playerById(S.who)
		if p then
			K.ask({ title = "Clear inventory", head = p.id, name = p.me and "You" or p.name, text = "All items and armor are gone for good.", yes = "Hold to clear", hold = true, fn = function()
				local inv = K.inventory(p.id)
				inv.armor, inv.bag, inv.bar = {}, {}, {}
				K.fire("ClearInventory", p.id)
				K.note("Inventory cleared")
				E.fill()
			end })
		end
	end)
	local function label(text, x, y)
		K.text(f, 22, text, x, y, 200, { T = 0.4 })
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
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(W.Card, 84) }, c)
	E.name = K.text(c, 27, "", 10, 156, W.Card - 20, { TextXAlignment = MID, Cut = true })
	E.amount = K.text(c, 22, "", 10, 190, W.Card - 20, { TextXAlignment = MID, T = 0.45 })
	local function remove(event, note)
		return function()
			local p = K.playerById(S.who)
			local entry = p and E.area and K.inventory(p.id)[E.area][E.index]
			if not entry then
				return
			end
			K.inventory(p.id)[E.area][E.index] = nil
			K.fire(event, p.id, E.area, E.index, entry[1], entry[2])
			K.note(string.format(note, Q.item(entry[1]).name))
			E.fill()
		end
	end
	E.take = K.button(c, 16, 232, W.Card - 32, 58, "Take it", { icon = "hand" }, remove("TakeItem", "You took %s"))
	E.delete = K.button(c, 16, 300, W.Card - 32, 58, "Delete it", { icon = "x" }, remove("DeleteItem", "%s deleted"))
	K.button(c, 86, 382, W.Card - 102, 60, "Put item in", { yellow = true, px = 27 }, function()
		local id = S.who
		K.goto(2, function()
			S.from = 7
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
		local it = entry and Q.item(entry[1])
		E.take.Visible = it ~= nil
		E.delete.Visible = it ~= nil
		E.name.Text = it and it.name or "Pick an item"
		E.amount.Text = it and (area == "armor" and "Wearing it" or "Amount " .. entry[2]) or ""
		if it then
			K.itemPicture(E.picture, it, 82, W.Card / 2, 42)
		end
	end
	function E.fill()
		local p = K.playerById(S.who)
		if not p then
			K.goto(5)
			return
		end
		S.building = true
		E.head.Image = K.face(p.id)
		E.title.Text = p.me and "You" or p.name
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
			local it = entry and Q.item(entry[1])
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
			inv.armor = { { "son", 1 } }
			inv.bag = { { "son", 64 }, { "son", 12 } }
			inv.bar = { { "son", 5 } }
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
	K.search(f, 18, W.Top, 326, "Player, world or code", function(t)
		S.search[3] = t
		E.fill()
	end)
	E.count = K.text(f, 23, "", 358, 95, 190, { RichText = true })
	K.button(f, 554, W.Top, 64, 54, "", { icon = "refresh-cw" }, function()
		K.fire("GetServers")
	end)
	E.list = K.list(f, 18, W.Row, 600, W.Low)
	E.none = K.text(f, 24, "Nothing found", 18, 310, 600, { TextXAlignment = MID, T = 0.5, Visible = false })
	local cw = 430
	local c = K.card(f, 632, W.Top, cw, W.H)
	E.name = K.text(c, 28, "", 20, 9, cw - 40, { Cut = true })
	E.info = K.text(c, 22, "", 20, 43, cw - 40, { T = 0.45 })
	K.frame(c, 20, 80, cw - 40, 1, 0.88, CONFIG.Text, 0)
	E.people = K.list(c, 0, 87, cw, 178, 50)
	E.hint = K.new("Frame", { Name = "Hint", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 338), Size = UDim2.fromOffset(cw, 32) }, c)
	local hw = K.width("Nobody can see you there", 22)
	K.icon(E.hint, "ghost", 25, cw / 2 - hw / 2 - 6, 16, 0.25)
	K.text(E.hint, 22, "Nobody can see you there", cw / 2 - hw / 2 + 16, 1, hw + 10, { T = 0.25 })
	local function join(hidden)
		return function()
			local s = E.pick
			if not s then
				return
			end
			K.ask({ title = hidden and "Join hidden" or "Join server", head = s.players[1] and s.players[1].id, icon = "server", name = s.name, text = hidden and "Nobody there can see you." or "Everyone there can see you.", yes = "Join", fn = function()
				K.fire("JoinServer", s.id, hidden)
				K.note("Joining " .. s.name .. "...")
			end })
		end
	end
	local half = (cw - 42) / 2
	K.button(c, 16, 274, half, 58, "Message", { icon = "megaphone", px = 24 }, function()
		local s = E.pick
		K.message({ title = "Message", who = "Everyone in " .. s.name .. " sees it", yes = "Send", fn = function(text)
			K.fire("ServerMessage", s.id, text)
			K.note("Sent to " .. s.name)
		end })
	end)
	K.button(c, 26 + half, 274, half, 58, "Heal all", { icon = "heal", px = 24 }, function()
		K.fire("ServerHeal", E.pick.id)
		K.note("Everyone there is healed")
	end)
	K.button(c, 16, 376, 144, 66, "Join normal", { px = 23 }, join(false))
	E.go = K.button(c, 170, 376, cw - 186, 66, "Join hidden", { yellow = true, px = 29 }, join(true))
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
			K.text(r, 25, p.name, 58, 0, cw - 180, { H = 50, Cut = true })
			if p.owner then
				K.text(r, 21, "Owner", cw - 140, 0, 100, { H = 50, TextXAlignment = RIGHT, T = 0.45 })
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
				b = K.press(E.list.sc, 0, n * 86, 600, 78, 0.945, function()
					if E.pick ~= s then
						E.choose(s, b)
					end
				end)
				b.Name = "Server" .. s.id
				K.text(b, 26, s.name, 18, 5, 350, { Cut = true })
				K.text(b, 22, s.mode .. "  ·  " .. s.time, 18, 39, 350, { T = 0.45 })
				local shown = math.min(4, #s.players)
				for i = 1, shown do
					local h = K.head(b, s.players[i].id, 40, 446 - (shown - i) * 27, 19)
					h.ZIndex = 1 + i
					K.corner(h, "round")
				end
				K.text(b, 25, #s.players .. " / " .. s.max, 484, 0, 100, { H = 78, TextXAlignment = RIGHT, T = #s.players >= s.max and 0.5 or 0 })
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

Q.Tabs = { { "user", "Me" }, { "backpack", "Items" }, { "paw-print", "Animals" }, { "cloud-sun", "World" }, { "users", "Players" } }
Q.Order = { "Me", "Items", "Animals", "World", "Players", "Servers", "Inventory" }
S.servers = {}
S.pages = {}

function K.set1(o, goal)
	if not S.opening then
		K.tween(o, goal)
		return
	end
	for prop, v in pairs(goal) do
		o[prop] = v
	end
end

function K.section(n)
	if S.section == n then
		return
	end
	S.section = n
	K.set1(UI.pill, { Position = UDim2.fromOffset(4 + (n - 1) * 282, 4) })
	for i, m in ipairs(UI.mains) do
		local color = i == n and CONFIG.Dark or CONFIG.Text
		K.set1(m.icon, { ImageColor3 = color, ImageTransparency = i == n and 0 or 0.25 })
		K.set1(m.text, { TextColor3 = color, TextTransparency = i == n and 0 or 0.2 })
	end
	for i, side in ipairs({ UI.here, UI.away }) do
		K.settle(side)
		side.Visible = i == n
		if i == n and S.open and not S.opening then
			K.enter(side)
		end
	end
end

function K.back()
	if S.chooser then
		S.closeChooser()
	elseif S.page == 7 then
		K.goto(5)
	elseif S.from then
		K.goto(S.from)
	else
		K.show(false)
	end
end

function K.goto(i, before)
	S.loot = false
	S.animalFor = nil
	S.from = nil
	K.section(i == 6 and 2 or 1)
	if i ~= 6 then
		S.home = i == 7 and 5 or i
	end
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
	for j, t in ipairs(i == 6 and {} or UI.tabs) do
		local on = j == tab
		K.select(t.b, on, S.opening)
		K.set1(t.icon, { ImageTransparency = on and 0 or 0.3 })
		K.set1(t.text, { TextTransparency = on and 0 or 0.25 })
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
		K.enter(e.f)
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
		K.slide(UI.window, UDim2.fromScale(0.5, 0.5), -28, 0, 0.4, QUINT)
		K.fade(UI.window, true, 0.4)
	else
		if S.closeCover then
			S.closeCover()
		end
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
		K.slide(UI.window, UDim2.fromScale(0.5, 0.5), 0, -14, 0.16, QUAD)
		K.fade(UI.window, false, 0.16, function()
			UI.stage.Visible = false
			UI.dim.Visible = false
			UI.blur.Enabled = false
		end)
	end
	K.tween(UI.dim, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }, on and 0.18 or 0.14)
	K.tween(UI.blur, { Size = on and CONFIG.BlurSize or 0 }, on and 0.18 or 0.14)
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
	UI.over = K.new("TextButton", { Name = "Over", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Visible = false }, UI.gui)
	UI.overStage = K.new("Frame", { Name = "OverStage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1 }, UI.over)
	UI.overFit = K.new("UIScale", {}, UI.overStage)
	local top = K.new("Frame", { Name = "NoteStage", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1280, 60), BackgroundTransparency = 1, ZIndex = 9 }, UI.gui)
	UI.noteFit = K.new("UIScale", {}, top)
	UI.note = K.new("TextLabel", { Name = "Note", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(900, 46), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = 42, TextColor3 = CONFIG.White, TextTransparency = 1, Text = "" }, top)
	UI.noteStroke = K.new("UIStroke", { Color = CONFIG.Black, Thickness = 1, Transparency = 1 }, UI.note)
	local function fit()
		local v = UI.gui.AbsoluteSize
		if v.X > 1 then
			local top = math.max(GuiService.TopbarInset.Max.Y, 36) + 6
			local high = math.max(v.Y * (v.Y > 600 and 0.64 or 0.72), 320)
			high = math.min(high, v.Y - top - 26, v.X * 0.9 * W.Size.Y / W.Size.X)
			UI.fit.Scale = high / W.Size.Y * CONFIG.MenuScale
			UI.stage.Position = UDim2.new(0.5, 0, 0, math.max(v.Y / 2, top + high / 2))
			UI.overFit.Scale = UI.fit.Scale
			S.half = v.Y / 2 / UI.fit.Scale
			UI.noteFit.Scale = math.max(math.min(v.Y / 720, v.X / 1280), 0.2)
		end
	end
	UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
	UI.window = K.new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W.Size.X, W.Size.Y), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Active = true }, UI.stage)
	K.corner(UI.window, 14)
	local back = K.button(UI.window, 18, 16, 168, 54, "Back", { icon = "chevron-left", px = 27 }, K.back)
	back.Name = "Back"
	local bar = K.frame(UI.window, W.X, 16, W.Grid, 54, 0.6, CONFIG.Black)
	bar.Name = "Main"
	UI.pill = K.frame(bar, 4, 4, 282, 46, 0, CONFIG.Accent, 8)
	UI.mains = {}
	for i, m in ipairs({ { "map-pin", "This server" }, { "server", "Other servers" } }) do
		local b = K.press(bar, (i - 1) * 286, 0, 286, 54, 1, function()
			if S.section ~= i then
				K.goto(i == 2 and 6 or S.home or 1)
			end
		end)
		b.Name = m[2]
		local x = (286 - K.width(m[2], 26) - 38) / 2
		UI.mains[i] = { icon = K.icon(b, m[1], 27, x + 13, 27, 0), text = K.text(b, 26, m[2], x + 38, 0, 230, { H = 54 }) }
	end
	UI.here = K.new("Frame", { Name = "Here", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, UI.window)
	UI.away = K.new("Frame", { Name = "Away", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, UI.window)
	UI.tabs = {}
	for i, t in ipairs(Q.Tabs) do
		local b = K.press(UI.here, 18, W.Top + (i - 1) * 93.5, 168, 84, 0.945, function()
			if S.page ~= i or S.from then
				K.goto(i)
			end
		end)
		b.Name = "Tab" .. t[2]
		UI.tabs[i] = { b = b, icon = K.icon(b, t[1], 32, 36, 42, 0.3), text = K.text(b, 27, t[2], 66, 0, 100, { H = 84, T = 0.25 }) }
	end
	K.button(UI.here, W.X + 588, 16, W.Card, 54, "Reset all", { icon = "rotate-ccw", px = 25 }, function()
		K.ask({ title = "Reset all", icon = "rotate-ccw", name = "Turn everything off", text = "Your powers and everyone's go back to normal.", yes = "Reset", fn = K.resetAll })
	end)
	K.button(UI.away, W.X + 588, 16, W.Card, 54, "Message all servers", { icon = "megaphone", px = 25 }, function()
		K.message({ title = "Message all servers", who = "Every player in the game sees it", yes = "Send to all", fn = function(text)
			K.fire("AllServersMessage", text)
			K.show(false)
			K.preview(text)
		end })
	end)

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
		if input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1 then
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

function K.announcer()
	local gui = K.new("ScreenGui", { Name = "HorizonAnnouncement", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 58, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	local event = K.new("BindableEvent", { Name = "Announce" }, gui)
	local stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1 }, gui)
	local scale = K.new("UIScale", {}, stage)
	local holder = K.new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(612, 112), BackgroundTransparency = 1, Visible = false }, stage)
	local words = K.announceLook(holder, 0, 612)
	words.Name = "Words"
	for _, label in ipairs(holder:GetChildren()) do
		if label:IsA("TextLabel") then
			pcall(function()
				local shadow = K.new("UIShadow", { Color = CONFIG.Black, Transparency = 0.4 }, label)
				shadow.Mode = Enum.ApplyShadowMode.Text
				shadow.Offset = UDim2.fromOffset(0, 1)
				shadow.BlurRadius = UDim.new(0, 3)
			end)
		end
	end
	local function home()
		local v = gui.AbsoluteSize
		scale.Scale = math.max(math.min(v.X / 896, v.Y / 414), 0.2)
		return UDim2.new(0.5, 0, 0, math.max(GuiService.TopbarInset.Max.Y, 36) / scale.Scale + 14)
	end
	local queue, busy = {}, false
	local function run()
		if busy then
			return
		end
		busy = true
		while #queue > 0 do
			local text = table.remove(queue, 1)
			local base = home()
			words.Text = text
			K.slide(holder, base, -16, 0, 0.4, QUINT)
			K.fade(holder, true, 0.4, nil, QUINT)
			task.wait(math.max(5, #text * 0.05 + 2.5))
			K.slide(holder, base, 0, -8, 0.2, QUAD)
			K.fade(holder, false, 0.2)
			task.wait(0.4)
		end
		busy = false
	end
	event.Event:Connect(function(text)
		if type(text) == "string" and string.find(text, "%S") then
			table.insert(queue, text)
			task.spawn(run)
		end
	end)
	S.announce = event
end

function K.preview(text)
	task.delay(0.25, function()
		S.announce:Fire(text)
	end)
end

function K.testServers()
	local people = { { 261, "Shedletsky" }, { 3, "Jane Doe" }, { 2, "Nova" }, { 1, "Sam" }, { 156, "Milo" } }
	for i, m in ipairs({ { "Shedletsky's world", 8, "2h 14m" }, { "Iron Valley", 5, "48m" }, { "Milo's playground", 10, "5h 02m" }, { "Island 7", 3, "12m" }, { "Fish town", 4, "1h 30m" }, { "Base camp", 1, "3m" } }) do
		local s = { id = i, name = m[1], mode = i == 3 and "Creative" or "Survival", time = m[3], max = 10, code = "KB4" .. i, players = {} }
		for j = 1, m[2] do
			local p = people[(i + j - 2) % 5 + 1]
			s.players[j] = { id = p[1], name = j > 5 and p[2] .. " " .. j or p[2], owner = j == 1 }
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

K.announcer()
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
