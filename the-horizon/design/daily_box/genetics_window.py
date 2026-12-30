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
	move(menu.PlayButton, at(5, -76))
	local b = round(make("TextButton", { Name = "DailyButton", Position = at(5, -10), Size = dim2(1, 0, 0, 56), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Text = "", AutoButtonColor = false }, menu, mf), menu.CustomizeButton:FindFirstChildOfClass("UICorner").CornerRadius.Offset)
	stroke(b, 0.86, mf)
	label(b, "Daily", 32, at(59, 12), at(150, 32), mf)
	label(b, ready .. " / 3", 30, at(0, 12), dim2(1, -20, 0, 32), mf, { TextXAlignment = RIGHT, TextColor3 = ACCENT })
	local f = fader()
	local Z = { ZIndex = 22 }
	local card = round(make("Frame", { Name = "DailyWindow", AnchorPoint = MIDDLE, Position = dim2(0.5, 0, 0, 372), Size = at(900, 444), BackgroundColor3 = PANEL, BackgroundTransparency = PANEL_T, Active = true, ZIndex = 20 }, gui:WaitForChild("Top"), f), 14)
	label(card, "Daily tasks", 45, at(24, 17), at(500, 44), f, Z)
	label(card, "Finish all 3 and the free spin is yours.", 27, at(24, 58), at(540, 28), f, { TextTransparency = 0.4, ZIndex = 22 })
	local SETS = {
		{ { 75522883477679, "Catch 3 fish", 3, 1 }, { 76829177863171, "Place 3 wooden spikes", 3, 2 }, { 92686583521831, "Kill 5 zombies", 5, 5 } },
		{ { 121214031929295, "Eat 3 cooked meals", 3, 3 }, { 122804890575974, "Mine 30 stone", 30, 12 }, { 110725796272024, "Survive 1 night", 1, 0 } },
		{ { 77236087233843, "Grow 3 plants", 3, 1 }, { 99462309959366, "Sail to another island", 1, 1 }, { 129362312634283, "Hunt a bear", 1, 0 } },
	}
	local groups = {}
	for g, set in ipairs(SETS) do
		local G = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 21, Visible = g == 1 }, card)
		groups[g] = G
		for i, q in ipairs(set) do
			local done = q[4] >= q[3]
			local c = round(make("Frame", { Position = at(24 + (i - 1) * 188, 104), Size = at(180, 222), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, ZIndex = 21 }, G, f), 12)
			if done then creamFade(c, true, 12, f).ZIndex = 21 end
			if q[1] ~= 92686583521831 then picture(c, "rbxassetid://" .. q[1], q[1] == 110725796272024 and 134 or q[1] == 92686583521831 and 78 or 88, 90, 60, q[1] == 92686583521831 and TEXT or WHITE, f, Z) end
			label(c, q[2], 27, at(6, 114), at(168, 56), f, { TextXAlignment = CENTER, TextWrapped = true, LineHeight = 0.9, ZIndex = 22 })
			label(c, done and "Done" or q[4] .. " / " .. q[3], 35, at(0, 174), at(180, 36), f, { TextXAlignment = CENTER, TextColor3 = done and ACCENT or TEXT, ZIndex = 22 })
		end
	end
	game:GetService("RunService").RenderStepped:Connect(function()
		local n = time() < 29.5 and 1 or time() < 30.5 and 2 or 3
		for g, G in ipairs(groups) do G.Visible = g == n end
	end)
	make("Frame", { Position = at(601, 24), Size = at(2, 302), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local prize = make("Frame", { Name = "Reward", Position = at(624, 14), Size = at(252, 312), BackgroundTransparency = 1, ZIndex = 21 }, card)
	local CX, CY = 126, 129
	local ball = round(make("Frame", { AnchorPoint = MIDDLE, Position = at(CX, CY), Size = at(206, 206), BackgroundColor3 = WHITE, BackgroundTransparency = 0, ZIndex = 22 }, prize, f), 103)
	local og = Instance.new("UIGradient")
	og.Rotation = 55
	og.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(248, 220, 146)), ColorSequenceKeypoint.new(0.45, ACCENT), ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 120, 24)) })
	og.Parent = ball
	label(ball, "SPIN", 70, at(0, -2), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = 23 })
	label(prize, "1 free spin", 44, at(0, 258), at(252, 46), f, { TextXAlignment = CENTER, ZIndex = 22 })
	make("Frame", { Position = at(24, 344), Size = at(852, 2), BackgroundColor3 = TEXT, BackgroundTransparency = 0.88, ZIndex = 21 }, card, f)
	local back = round(make("TextButton", { Name = "BackButton", Position = at(24, 366), Size = at(140, 56), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	stroke(back, 0.86, f)
	picture(back, ICON.back, 26, 29, 28, TEXT, f, Z)
	label(back, "Back", 32, at(50, 0), dim2(1, -54, 1, 0), f, Z)
	label(card, "New tasks in", 25, at(188, 365), at(200, 25), f, { TextTransparency = 0.4, ZIndex = 22 })
	label(card, "4 hours", 40, at(188, 386), at(240, 38), f, Z)
	local skip = round(make("TextButton", { Name = "Skip", Position = at(624, 366), Size = at(252, 56), BackgroundColor3 = ACCENT, BackgroundTransparency = 0, Text = "", AutoButtonColor = false, ZIndex = 21 }, card, f), 12)
	label(skip, "Skip R$ 15", 36, at(0, -1), UDim2.fromScale(1, 1), f, { TextXAlignment = CENTER, TextColor3 = DARK, ZIndex = 22 })
	local pop = popup(card, f, dim2(0.5, 0, 0, 372), {})
	local haze = make("BlurEffect", { Size = 0 }, workspace.CurrentCamera)
	local dark = make("Frame", { Size = dim2(1, 600, 1, 600), Position = at(-300, -300), BackgroundColor3 = DIM, BackgroundTransparency = 1, ZIndex = 0 }, gui)
	tap(b, function() pop(true) TweenService:Create(haze, TweenInfo.new(0.18), { Size = 14 }):Play() TweenService:Create(dark, TweenInfo.new(0.18), { BackgroundTransparency = 0.72 }):Play() task.delay(0.6, function() local q = workspace:FindFirstChild("BlurredPage") if q then q:Destroy() end end) end)
	tap(back, function() pop(false) end)
end

'''
s=s[:i]+N+s[j:]
# the page that is blurred behind is the main menu here
s=s.replace('c.Name ~= "Pages" then','c.Name ~= (lobby.Pages.Visible and "Pages" or "Main") then').replace('behind.hide(lobby.Pages)','behind.hide(lobby.Pages.Visible and lobby.Pages or lobby.Main)')
P.patch('new3.rbxl','dK.rbxl',{int(k):s}); open('dK.lua','w').write(s)
