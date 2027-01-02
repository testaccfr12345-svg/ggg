import sys,json,subprocess
sys.path[:0]=['/home/user/ggg/the-horizon/tools'];import rbxl_patch as P
subprocess.run([sys.executable,'-B','/home/user/roblox-test/pending/ex.py','new3.rbxl','l3.json'],check=True,stdout=subprocess.DEVNULL)
d=json.load(open('l3.json'));k=[k for k,x in d.items() if x[1]=='StarterPlayer/StarterPlayerScripts/HorizonNewUI'][0];s=d[k][2]
i=s.index('local function dailyPart()');j=s.index('local pages = lobby.Pages')
HEAD='''local function dailyPart()
	local f = fader(update, "BackgroundTransparency", PANEL_T)
	local top = update.Position.Y.Offset - update.Size.Y.Offset
	local X = update.Position.X.Offset
	local list = Daily.list(Daily.day())
	local d = { have = { 1, 5, 2 } }
	local function line(parent, x, y, w, h) make("Frame", { Position = at(x, y), Size = at(w, h), BackgroundColor3 = TEXT, BackgroundTransparency = 0.9 }, parent, f) end
	local function count(i) local q = list[i] local h = math.min(d.have[i], q.need) return h >= q.need and "Done" or h .. " / " .. q.need, h >= q.need and ACCENT or TEXT end
	local function dot(box, y) round(make("Frame", { Position = at(20, y), Size = at(8, 8), BackgroundColor3 = ACCENT, BackgroundTransparency = 0 }, box, f), 2) end
	local function skip(box, x, y, w, h)
		local b = round(make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = at(x, y), Size = at(w, h), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, AutoButtonColor = false, Font = Enum.Font.PatrickHand, Text = "Skip R$ 15", TextSize = 25, TextColor3 = DARK }, box, f), 10)
	end
	local function card(h) return round(make("Frame", { Name = "Daily", Position = at(X, top - 12 - h), Size = at(420, h), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T }, home, f), 14) end
	local function rows(box, y, step)
		for i, q in ipairs(list) do
			local c = y + (i - 1) * step + step / 2
			picture(box, "rbxassetid://" .. q.image, 30, 35, c, WHITE, f)
			label(box, q.text, 26, at(60, c - 15), at(250, 30), f)
			local t, col = count(i)
			label(box, t, 26, at(20, c - 15), at(380, 30), f, { TextXAlignment = RIGHT, TextColor3 = col })
			if i < 3 then line(box, 20, y + i * step - 1, 380, 1) end
		end
	end
'''
A='''	local box = card(170)
	dot(box, 24.5)
	label(box, "Daily", 25, at(36, 16), at(80, 23), f, { TextColor3 = ACCENT })
	picture(box, ICON.dna, 26, 107, 28.5, ACCENT, f)
	label(box, "1 free spin", 24, at(124, 16), at(200, 24), f)
	skip(box, 400, 11, 104, 36)
	rows(box, 54, 36)
'''
B='''	local box = card(170)
	dot(box, 24.5)
	label(box, "Daily", 25, at(36, 16), at(80, 23), f, { TextColor3 = ACCENT })
	picture(box, ICON.dna, 26, 107, 28.5, ACCENT, f)
	label(box, "1 free spin", 24, at(124, 16), at(200, 24), f)
	skip(box, 400, 11, 104, 36)
	for i, q in ipairs(list) do
		local x = 20 + (i - 1) * 126.7
		picture(box, "rbxassetid://" .. q.image, 50, x + 63, 82, WHITE, f)
		local t, col = count(i)
		label(box, t, 27, at(x, 107), at(126.7, 26), f, { TextXAlignment = CENTER, TextColor3 = col })
		label(box, ({ fish = "Catch fish", cooked = "Eat cooked", water = "Drink water", tree = "Chop trees", stone = "Mine stone", build = "Build", craft = "Craft", zombie = "Kill zombies", night = "Survive", hunt = "Hunt" })[q.key], 22, at(x, 132), at(126.7, 24), f, { TextXAlignment = CENTER, TextTransparency = 0.3 })
		if i > 1 then line(box, x, 62, 1, 90) end
	end
'''
C='''	local H = 168
	update.Size += at(0, H)
	for _, c in ipairs(update:GetChildren()) do if c:IsA("GuiObject") then c.Position += at(0, H) end end
	local box = make("Frame", { Name = "Daily", Position = at(X, top - H), Size = at(420, H) }, home)
	dot(box, 27.5)
	label(box, "Daily", 25, at(36, 19), at(80, 23), f, { TextColor3 = ACCENT })
	picture(box, ICON.dna, 26, 107, 31.5, ACCENT, f)
	label(box, "1 free spin", 24, at(124, 19), at(200, 24), f)
	skip(box, 400, 13, 104, 36)
	rows(box, 54, 35)
	line(box, 20, H, 380, 1)
'''
for n,b in zip('ABC',(A,B,C)): P.patch('new3.rbxl','d%s.rbxl'%n,{int(k):s[:i]+HEAD+b+'end\n\n'+s[j:]})
