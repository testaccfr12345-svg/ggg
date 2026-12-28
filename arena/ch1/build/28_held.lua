-- ReplicatedStorage.HeldThings: what his left hand holds up to read. Phone = the model It_Phone upright, the glass to +z, as large as it is right before the eye.
-- src/shared/Held.lua puts the glass with the picture in front of it. Cracks only shows on Tito's phone. The papers need no model: they are painted (Ui_Sheet_*, tools/ui_paper.py)
local LOOKS = K.data("looks.json").It_Phone
local SCALE = 2.18
local things = K.fresh(game:GetService("ReplicatedStorage"), "Folder", "HeldThings")
local model = K.model("It_Phone", "Precise")
for _, p in model:GetChildren() do
	local s = LOOKS[p.Name]
	if s and s.set then
		K.skin(p, s.set)
	else
		p:Destroy() -- the glass of the model: Held has its own
	end
end
model:ScaleTo(SCALE)
local phone = K.new("Model", nil, { Name = "Phone" })
for _, p in model:GetChildren() do
	K.off(p)
	p.Anchored = true
	p.CFrame = CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -0.06, 0) * p.CFrame
	p.Parent = phone
end
phone.WorldPivot = CFrame.new()
phone.Parent = things
K.say("the phone in his hand:", #phone:GetChildren(), "parts")
