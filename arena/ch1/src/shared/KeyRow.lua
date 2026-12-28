-- THE HIT: keys and what they do, one row in the lower right corner (ReplicatedStorage.KeyRow, client). For a picture that has the screen for itself: the scope, the three small games.
-- There the HUD is hidden and HudText.keys with it. Same look, same place. Nothing on a phone: round buttons say it there.
-- KeyRow.new(parent, { { "Shift", "BREATH", pad = "ButtonL3" }, .. }) -> frame      goes away with its parent
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("Ui"))
local KeyRow = {}

-- the numbers of HudText.keys
local LOOK = { css = 15, weight = "SemiBold", space = 1, box = 20, letter = 13, gap = 8, apart = 18, wide = 10, corner = 3, edge = 0.45, right = 28, bottom = 26 }

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
function KeyRow.new(parent, list)
	local strip = Ui.strip(parent, "note")
	local root = strip.gui
	root.Name, root.AnchorPoint, root.Visible = "Keys", Vector2.new(1, 1), false
	local items = {}
	for i, e in list do
		local key = make("Frame", root, { Name = "Key", BackgroundTransparency = 1 })
		local box = make("Frame", key, { Name = "Box", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		make("UICorner", box, { CornerRadius = UDim.new(0, LOOK.corner) })
		make("UIStroke", box, { Color = Ui.C.WHITE, Transparency = LOOK.edge, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner })
		local letter = Ui.text(box, { text = string.upper(e[1]), css = LOOK.letter, weight = "SemiBold", color = Ui.C.WHITE, name = "Letter" })
		letter.gui.AnchorPoint, letter.gui.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		local pad = make("ImageLabel", key, { Name = "Pad", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, Visible = false })
		items[i] = { key = key, box = box, letter = letter, pad = pad, e = e, word = Ui.text(root, { text = e[2], css = LOOK.css, weight = LOOK.weight, space = LOOK.space, caps = true, color = Ui.C.W, name = "Word" }) }
	end
	local function put()
		local onPad = Ui.device() == "pad"
		local at, high, n = 0, 0, Ui.px(LOOK.box)
		for _, it in items do
			high = math.max(high, it.word.height)
			local picture = onPad and it.e.pad
			local w = picture and n or math.max(n, it.letter.width + Ui.px(LOOK.wide))
			it.box.Visible, it.pad.Visible = not picture, picture ~= nil and picture ~= false
			if picture then
				it.pad.Image = UserInputService:GetImageForKeyCode(Enum.KeyCode[picture])
			end
			it.key.Size, it.key.Position = UDim2.fromOffset(w, n), UDim2.fromOffset(at, math.floor((it.word.height - n) / 2 + 0.5))
			at += w + Ui.px(LOOK.gap)
			it.word.gui.Position = UDim2.fromOffset(at, 0)
			at += it.word.width + Ui.px(LOOK.apart)
		end
		strip:fit(math.max(0, at - Ui.px(LOOK.apart)), high)
		local _, _, right, bottom = Ui.safe()
		root.Position = UDim2.new(1, -(right + Ui.px(LOOK.right)), 1, -(bottom + Ui.px(LOOK.bottom)))
		root.Visible = not Ui.touch()
	end
	put()
	local changed = Ui.changed:Connect(put)
	root.Destroying:Once(function()
		changed:Disconnect()
	end)
	return root
end
return KeyRow
