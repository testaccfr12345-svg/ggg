-- THE HIT: one small line at the top of the screen, only in files for tests (build.py --tools): version, pictures a second, memory, what is still on its way and what did not come.
-- One picture of the owner's phone then says what is wrong there. It goes when everything is here, and it stays when something is missing.
if not workspace:GetAttribute("TestTools") then
	return
end
local ContentProvider = game:GetService("ContentProvider")
local LogService = game:GetService("LogService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Fetch = require(RS:WaitForChild("Fetch"))
local Ui = require(RS:WaitForChild("Ui"))

local STAY = 12 -- s after the last thing has come
local gui = Ui.gui("HitTest", 60, "full")
local line = Instance.new("TextLabel")
line.Name, line.BackgroundColor3, line.BackgroundTransparency, line.BorderSizePixel = "Line", Color3.new(), 0.35, 0
line.AnchorPoint, line.Position, line.AutomaticSize = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 2), Enum.AutomaticSize.XY
line.FontFace, line.TextSize, line.TextColor3, line.Text = Ui.font("Medium"), 11, Color3.new(1, 1, 1), ""
line.Parent = gui
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 2), UDim.new(0, 2)
pad.Parent = line

local wrong, count = nil, 0 -- what the engine says about something that did not come
local function hear(text)
	text = tostring(text)
	if string.find(text, "PBR textures may not") then -- it says so and shows them all the same
		return
	end
	if string.find(text, "ailed to load") or string.find(text, "not authorized") or string.find(text, "HTTP 4") or string.find(text, "ermission") then
		count += 1
		wrong = wrong or string.sub(text, 1, 130)
	end
end
pcall(function()
	for _, e in LogService:GetLogHistory() do
		hear(e.message)
	end
end)
LogService.MessageOut:Connect(hear)

local gun = "" -- how the stored pistol lies in this engine: 180 / 0 is right
pcall(function()
	local m = RS.Guns.USP_Compact
	local function turn(cf)
		return math.round(math.deg(math.acos(math.clamp(-cf.LookVector.Z, -1, 1))))
	end
	gun = string.format("   gun %d/%d", turn(m.Slide.CFrame), turn(m:GetPivot()))
end)
local frames, quiet = 0, 0
RunService.RenderStepped:Connect(function()
	frames += 1
end)
while true do
	local before = os.clock()
	frames = 0
	task.wait(1)
	local r = Fetch.report()
	local ok, queue = pcall(function()
		return ContentProvider.RequestQueueSize
	end)
	local fine, memory = pcall(function()
		return Stats:GetTotalMemoryUsageMb()
	end)
	queue = ok and queue or 0
	quiet = (r.open > 0 or queue > 0) and 0 or quiet + 1
	local first = next(r.lost)
	line.Visible = quiet < STAY or r.failed > 0 or count > 0
	line.Text = string.format("TEST v%d   %d fps   %d MB   here %d   on the way %d (%d)%s%s%s", game.PlaceVersion, math.round(frames / (os.clock() - before)), fine and memory or 0, r.ok, r.open, queue, gun,
		r.failed > 0 and string.format("   MISSING %d: %s %s", r.failed, string.match(first, "%d+$") or first, r.lost[first]) or "",
		wrong and string.format("\n%d x %s", count, wrong) or "")
end
