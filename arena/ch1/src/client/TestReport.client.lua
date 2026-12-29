-- THE HIT: two small buttons at the top, only in files for tests (build.py --open). Owner, 29 Dec 2026: "add a button that i can click after playing that copies every error and bad thing".
--   BUG      marks this moment: where he stands, what runs, the last words. One tap, the game goes on
--   REPORT   all errors of phone and server, what did not load, how it ran, his marks. Roblox lets no script copy: the text lies in a field, a tap selects all of it, then Copy
if not workspace:GetAttribute("AllOpen") then
	return
end
local GuiService = game:GetService("GuiService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Fetch, HudText, Ui = require(RS:WaitForChild("Fetch")), require(RS:WaitForChild("HudText")), require(RS:WaitForChild("Ui"))
local player = Players.LocalPlayer

local born = os.clock()
local function since(t)
	t = math.floor((t or os.clock()) - born)
	return string.format("%d:%02d", t // 60, t % 60)
end
local function where()
	return tostring(workspace:GetAttribute("Mission") or workspace:GetAttribute("Phase") or "menu") .. "/" .. tostring(workspace:GetAttribute("Beat") or "-")
end

-- ===== what is collected
local seen, wrong = {}, {}
local function hear(text, kind)
	if kind ~= Enum.MessageType.MessageError and kind ~= Enum.MessageType.MessageWarning then
		return
	end
	text = string.sub(tostring(text), 1, 260)
	local key = string.gsub(text, "%d+", "#") -- the same trouble with another number is the same trouble
	local e = seen[key]
	if e then
		e.n += 1
	elseif #wrong < 60 then
		e = { text = text, n = 1, bad = kind == Enum.MessageType.MessageError, at = where() }
		seen[key] = e
		table.insert(wrong, e)
	end
end
pcall(function()
	for _, m in LogService:GetLogHistory() do
		hear(m.message, m.messageType)
	end
end)
LogService.MessageOut:Connect(hear)
local way, marks = {}, {}
local function step()
	table.insert(way, where() .. " " .. since())
end
workspace:GetAttributeChangedSignal("Beat"):Connect(step)
workspace:GetAttributeChangedSignal("Phase"):Connect(function()
	local p = workspace:GetAttribute("Phase")
	if p == "down" or p == "end" or p == "menu" then
		table.insert(way, string.upper(p) .. " " .. since())
	end
end)
local frames, sum, count, least, leastAt, most = 0, 0, 0, 999, "", 0
RunService.RenderStepped:Connect(function()
	frames += 1
end)
task.spawn(function()
	while true do
		frames = 0
		local t = os.clock()
		task.wait(2)
		local fps = frames / (os.clock() - t)
		if workspace:GetAttribute("Phase") == "play" then
			sum += fps
			count += 1
			if fps < least then
				least, leastAt = fps, where()
			end
		end
		local ok, mb = pcall(function()
			return Stats:GetTotalMemoryUsageMb()
		end)
		most = math.max(most, ok and mb or 0)
	end
end)
local function mark()
	local c = workspace.CurrentCamera.CFrame
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position or c.Position
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	local log = HudText.log()
	local last = log and log[#log]
	table.insert(marks, string.format("%s %s at %.0f %.0f %.0f looks %.0f %.0f hand %s goal %s last \"%s\"", where(), since(), at.X, at.Y, at.Z, math.deg(math.atan2(-c.LookVector.X, -c.LookVector.Z)), math.deg(math.asin(c.LookVector.Y)),
		tool and tool.Name or "-", tostring(HudText.goal()), last and tostring(last[2]) or "-"))
end
local function text()
	local r = Fetch.report()
	local cam = workspace.CurrentCamera.ViewportSize
	local out = {
		string.format("THE HIT v%d | %.0fx%.0f %s | %s | %s", game.PlaceVersion, cam.X, cam.Y, Ui.device(), since(), where()),
		string.format("fps %.0f, least %.0f in %s | memory %.0f MB | loaded %d, missing %d, waiting %d", count > 0 and sum / count or 0, count > 0 and least or 0, leastAt, most, r.ok, r.failed, r.open),
	}
	pcall(function()
		table.insert(out, "volume " .. tostring(UserSettings():GetService("UserGameSettings").MasterVolume))
	end)
	local function list(title, rows)
		table.insert(out, "")
		table.insert(out, title .. " (" .. #rows .. ")")
		for _, l in rows do
			table.insert(out, l)
		end
	end
	list("MY BUGS", marks)
	local function rows(from, bad)
		local l = {}
		for _, e in from do
			if e.bad == bad then
				table.insert(l, string.format("%dx [%s] %s", e.n, e.at, e.text))
			end
		end
		return l
	end
	list("PHONE ERRORS", rows(wrong, true))
	local ok, server = pcall(function()
		return RS:WaitForChild("TestLog", 5):InvokeServer()
	end)
	server = ok and type(server) == "table" and server or {}
	list("SERVER ERRORS", rows(server, true))
	list("SERVER WARNINGS", rows(server, false))
	list("PHONE WARNINGS", rows(wrong, false))
	local lost = {}
	for id, why in r.lost do
		if #lost < 40 then
			table.insert(lost, id .. " " .. why)
		end
	end
	list("NOT LOADED", lost)
	list("WAY", { table.concat(way, ", ") })
	return table.concat(out, "\n")
end

-- ===== the buttons
local gui = Ui.gui("HitReport", 61, "full")
local function button(parent, word, w)
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.FontFace, b.TextSize, b.TextColor3 = word, word, Ui.font("SemiBold"), 13, Color3.new(1, 1, 1)
	b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel, b.Size = Color3.fromRGB(14, 14, 15), 0.35, 0, UDim2.fromOffset(w, 32)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = b
	b.Parent = parent
	return b
end
local bug, report = button(gui, "BUG", 52), button(gui, "REPORT", 74)
local function place()
	local x = 0
	pcall(function()
		x = GuiService.TopbarInset.Min.X
	end)
	x += Ui.px(28 + 40 + 14)
	bug.Position, report.Position = UDim2.fromOffset(x, 18), UDim2.fromOffset(x + 58, 18)
end
place()
Ui.changed:Connect(place)
pcall(function()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
end)
bug.Activated:Connect(function()
	mark()
	bug.Text = "OK " .. #marks
	task.wait(1.2)
	bug.Text = "BUG"
end)

local page = Instance.new("Frame")
page.Name, page.Size, page.BackgroundColor3, page.BackgroundTransparency, page.BorderSizePixel, page.Active, page.Visible, page.ZIndex = "Page", UDim2.fromScale(1, 1), Color3.fromRGB(14, 14, 15), 0.04, 0, true, false, 5
page.Parent = gui
local head = Instance.new("TextLabel")
head.Text, head.FontFace, head.TextSize, head.TextColor3, head.BackgroundTransparency = "Tap the text, then tap Copy. Send it to Claude.", Ui.font("SemiBold"), 17, Color3.new(1, 1, 1), 1
head.Position, head.Size, head.TextXAlignment, head.ZIndex = UDim2.new(0, 70, 0, 14), UDim2.new(1, -260, 0, 32), Enum.TextXAlignment.Left, 6
head.Parent = page
local shut = button(page, "CLOSE", 90)
shut.AnchorPoint, shut.Position, shut.BackgroundColor3, shut.BackgroundTransparency, shut.ZIndex = Vector2.new(1, 0), UDim2.new(1, -70, 0, 14), Ui.C.RED, 0, 6
local box = Instance.new("TextBox")
box.MultiLine, box.ClearTextOnFocus, box.TextWrapped, box.TextXAlignment, box.TextYAlignment = true, false, true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
box.Position, box.Size, box.BackgroundColor3, box.BorderSizePixel, box.ZIndex = UDim2.new(0, 70, 0, 56), UDim2.new(1, -140, 1, -76), Color3.fromRGB(28, 28, 30), 0, 6
box.FontFace, box.TextSize, box.TextColor3, box.ClipsDescendants, box.Text = Ui.font("Regular"), 11, Color3.fromRGB(230, 230, 228), true, ""
box.Parent = page
local whole = ""
box.Focused:Connect(function()
	task.wait()
	box.Text = whole
	box.SelectionStart, box.CursorPosition = 1, #whole + 1
end)
box.FocusLost:Connect(function()
	box.Text = whole
end)
report.Activated:Connect(function()
	report.Text = "..."
	local ok, got = pcall(text)
	whole = ok and got or "report failed: " .. tostring(got)
	report.Text, box.Text, page.Visible = "REPORT", whole, true
end)
shut.Activated:Connect(function()
	page.Visible = false
end)
