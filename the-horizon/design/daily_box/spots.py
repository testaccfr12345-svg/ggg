import json,sys
sys.path[:0]=['/home/user/ggg/the-horizon/tools'];import rbxl_patch as P
import subprocess
subprocess.run([sys.executable,'-B','/home/user/roblox-test/pending/ex.py','new3.rbxl','l3.json'],check=True,stdout=subprocess.DEVNULL)
d=json.load(open('l3.json'));k=[k for k,x in d.items() if x[1]=='StarterPlayer/StarterPlayerScripts/HorizonNewUI'][0];s=d[k][2]
i=s.index('local function dailyPart()');j=s.index('local pages = lobby.Pages')
N='''local function dailyPart()
	local mf = fader(update, "BackgroundTransparency", PANEL_T)
	local list = Daily.list(Daily.day())
	local have = { 1, 5, 2 }
	local ready = 0
	for i, q in ipairs(list) do ready += have[i] >= q.need and 1 or 0 end
	local r = menu.CustomizeButton:FindFirstChildOfClass("UICorner").CornerRadius.Offset
	local foot = update.Footer
	local A = make("Frame", { Name = "DA", Position = at(214, 0), Size = at(166, 48) }, foot)
	local ab = round(make("TextButton", { Size = at(48, 48), Position = at(0, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false }, A, mf), r)
	stroke(ab, 0.86, mf)
	label(A, "Daily", 26, at(62, 1.8), at(100, 26), mf)
	label(A, ready .. " / 3", 22, at(62, 22.6), at(100, 22), mf, { TextColor3 = ACCENT })
	local function pill(anchor, pos)
		local b = round(make("TextButton", { AnchorPoint = anchor, Position = pos, Size = at(188, 56), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Text = "", AutoButtonColor = false }, home, mf), r)
		stroke(b, 0.86, mf)
		label(b, "Daily", 32, at(57, 12), at(80, 32), mf)
		label(b, ready .. " / 3", 28, at(0, 12), dim2(1, -18, 0, 32), mf, { TextXAlignment = RIGHT, TextColor3 = ACCENT })
		return b
	end
	local mr = menu.Position
	local B = pill(Vector2.new(1, 0), dim2(1, mr.X.Offset + 5, 0, 66))
	local C = pill(Vector2.new(0.5, 1), dim2(0.5, 0, 0, 664))
	local b = ab
	game:GetService("RunService").RenderStepped:Connect(function()
		local t = time()
		A.Visible = t < 27 B.Visible = t >= 27 and t < 28 C.Visible = t >= 28
		_G.dp = _G.dp or {}
	end)
	task.delay(26, function() for _, v in ipairs({ ab, B, C }) do warn("POS", v.AbsolutePosition.X, v.AbsolutePosition.Y, v.AbsoluteSize.X, v.AbsoluteSize.Y) end end)
	local f = fader()
	local Z = { ZIndex = 22 }
	local card = round(make("Frame", { Name = "DailyWindow", AnchorPoint = MIDDLE, Position = dim2(0.5, 0, 0, 372), Size = at(760, 402), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Active = true, ZIndex = 20 }, gui:WaitForChild("Top"), f), 14)
	label(card, "Daily", 45, at(24, 17), at(500, 44), f, Z)
	label(card, "Finish all 3 and get a free spin.", 27, at(24, 58), at(600, 28), f, { TextTransparency = 0.4, ZIndex = 22 })
	for i, q in ipairs(list) do
		local done = have[i] >= q.need
		local c = round(make("Frame", { Position = at(24 + (i - 1) * 240.5, 104), Size = at(231, 182), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, ZIndex = 21 }, card, f), 12)
		if done then creamFade(c, true, 12, f).ZIndex = 21 end
		picture(c, "rbxassetid://" .. q.image, 78, 115.5, 58, WHITE, f, Z)
		label(c, q.text, 26, at(0, 104), at(231, 28), f, { TextXAlignment = CENTER, ZIndex = 22 })
		label(c, done and "Done" or have[i] .. " / " .. q.need, 32, at(0, 134), at(231, 34), f, { TextXAlignment = CENTER, TextColor3 = done and ACCENT or TEXT, ZIndex = 22 })
	end
	make("Frame", { Position = at(24, 304), Size = at(712, 2), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local back = round(make("TextButton", { Name = "BackButton", Position = at(24, 326), Size = at(140, 56), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	stroke(back, 0.86, f)
	picture(back, ICON.back, 26, 29, 28, TEXT, f, Z)
	label(back, "Back", 32, at(50, 0), dim2(1, -54, 1, 0), f, Z)
	label(card, "New tasks in", 25, at(188, 325), at(200, 25), f, { TextTransparency = 0.4, ZIndex = 22 })
	label(card, "4 hours", 40, at(188, 346), at(240, 38), f, Z)
	local skip = round(make("TextButton", { Name = "Skip", Position = at(516, 326), Size = at(220, 56), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	label(skip, "Skip R$ 15", 36, at(0, -1), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = 22 })
	local pop = popup(card, f, dim2(0.5, 0, 0, 372), {})
	local haze = make("BlurEffect", { Size = 0 }, workspace.CurrentCamera)
	local dark = make("Frame", { Size = dim2(1, 600, 1, 600), Position = at(-300, -300), BackgroundColor3 = DIM, BackgroundTransparency = 1, ZIndex = 0 }, gui)
	tap(b, function() pop(true) TweenService:Create(haze, TweenInfo.new(0.18), { Size = 14 }):Play() TweenService:Create(dark, TweenInfo.new(0.18), { BackgroundTransparency = 0.72 }):Play() end)
	tap(back, function() pop(false) end)
end

'''
s=s[:i]+N+s[j:]
# the page that is blurred behind is the main menu here
s=s.replace('c.Name ~= "Pages" then','c.Name ~= (lobby.Pages.Visible and "Pages" or "Main") then').replace('behind.hide(lobby.Pages)','behind.hide(lobby.Pages.Visible and lobby.Pages or lobby.Main)')
P.patch('new3.rbxl','dF.rbxl',{int(k):s}); open('dF.lua','w').write(s)
