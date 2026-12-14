local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local old = SPS:FindFirstChild("FaceFix")
if old then old:Destroy() end
local s = Instance.new("LocalScript")
s.Name = "FaceFix"
s.Source = [==[local AssetService = game:GetService("AssetService")

local ok, img = pcall(function()
	local ei = AssetService:CreateEditableImageAsync(Content.fromUri("rbxassetid://20612916"))
	ei:DrawRectangle(Vector2.new(0, 48), Vector2.new(36, 28), Color3.new(), 1, Enum.ImageCombineType.Overwrite)
	ei:DrawRectangle(Vector2.new(0, 56), Vector2.new(40, 20), Color3.new(), 1, Enum.ImageCombineType.Overwrite)
	ei:DrawRectangle(Vector2.new(0, 76), Vector2.new(48, 24), Color3.new(), 1, Enum.ImageCombineType.Overwrite)
	return ei
end)
if not ok then return end
local content = Content.fromObject(img)

local function fix(d)
	if d:IsA("Decal") and d:GetAttribute("NoEarpiece") then
		d.TextureContent = content
	end
end

for _, d in ipairs(workspace:GetDescendants()) do fix(d) end
workspace.DescendantAdded:Connect(fix)
]==]
s.Parent = SPS
return "ok"
