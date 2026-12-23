local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local CONFIG = {
	Title = "Announcement",
	Sheet = "rbxassetid://0",
	IconOffset = Vector2.new(512, 640),
	IconSize = Vector2.new(128, 128),
	Gap = 14,
	Width = 560,
	TitleSize = 24,
	TextSize = 34,
	MinTime = 5,
	TimePerLetter = 0.05,
	Font = Enum.Font.PatrickHand,
	Accent = Color3.fromRGB(233, 185, 73),
	Light = Color3.fromRGB(255, 226, 150),
}

local function new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = new("ScreenGui", { Name = "HorizonAnnouncement", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 58, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
local announce = new("BindableEvent", { Name = "Announce" }, gui)
local stage = new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", {}, stage)
local home = UDim2.new(0.5, 0, 0, 64)
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0), Position = home, Size = UDim2.fromOffset(CONFIG.Width, 110), BackgroundTransparency = 1, Visible = false }, stage)
local titleWidth = TextService:GetTextSize(CONFIG.Title, CONFIG.TitleSize, CONFIG.Font, Vector2.new(1000, 100)).X
local icon = new("ImageLabel", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -titleWidth / 2 - 3, 0, 13), Size = UDim2.fromOffset(23, 23), BackgroundTransparency = 1, Image = CONFIG.Sheet, ImageRectOffset = CONFIG.IconOffset, ImageRectSize = CONFIG.IconSize, ImageColor3 = CONFIG.Accent, ImageTransparency = 1 }, holder)
local title = new("TextLabel", { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 12, 0, 0), Size = UDim2.fromOffset(titleWidth + 12, 26), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = CONFIG.TitleSize, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, Text = CONFIG.Title }, holder)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, CONFIG.Light), ColorSequenceKeypoint.new(0.2, CONFIG.Light), ColorSequenceKeypoint.new(0.8, CONFIG.Accent), ColorSequenceKeypoint.new(1, CONFIG.Accent) }) }, title)
local words = new("TextLabel", { Name = "Words", Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, 0, 0, 80), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = CONFIG.TextSize, TextColor3 = Color3.new(1, 1, 1), TextTransparency = 1, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, holder)

local function fit()
	local v = gui.AbsoluteSize
	if v.X < 2 then
		return
	end
	local k = math.min(v.X / 896, v.Y / 414)
	local ok, bar = pcall(function()
		return GuiService.TopbarInset.Max.Y
	end)
	scale.Scale = k
	home = UDim2.new(0.5, 0, 0, (ok and bar > 0 and bar or 58) / k + CONFIG.Gap)
	holder.Position = home
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local fades = { { icon, "ImageTransparency", 0 }, { title, "TextTransparency", 0 }, { words, "TextTransparency", 0 } }
for _, label in ipairs({ title, words }) do
	pcall(function()
		local shadow = new("UIShadow", { Color = Color3.new(0, 0, 0), Transparency = 1 }, label)
		shadow.Mode = Enum.ApplyShadowMode.Text
		shadow.Offset = UDim2.fromOffset(0, 1)
		shadow.BlurRadius = UDim.new(0, 3)
		table.insert(fades, { shadow, "Transparency", 0.4 })
	end)
end

local function play(show)
	local time = show and 0.4 or 0.2
	local info = TweenInfo.new(time, show and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad, show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	for _, f in ipairs(fades) do
		TweenService:Create(f[1], info, { [f[2]] = show and f[3] or 1 }):Play()
	end
	holder.Position = show and home - UDim2.fromOffset(0, 16) or home
	TweenService:Create(holder, info, { Position = show and home or home - UDim2.fromOffset(0, 8) }):Play()
	return time
end

local queue = {}
local busy = false
local function run()
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		local text = table.remove(queue, 1)
		fit()
		words.Text = text
		holder.Visible = true
		play(true)
		task.wait(math.max(CONFIG.MinTime, #text * CONFIG.TimePerLetter + 2.5))
		task.wait(play(false) + 0.15)
		holder.Visible = false
	end
	busy = false
end

announce.Event:Connect(function(text)
	if type(text) ~= "string" or not string.find(text, "%S") then
		return
	end
	table.insert(queue, text)
	task.spawn(run)
end)
