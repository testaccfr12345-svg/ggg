-- StarterGui.MainMenu: only the dark ground that is there before any script runs, so nobody sees the empty world first. src/gui/Nav.client.lua lies in it (90_scripts.lua) and
-- starts the menu; all pages with their numbers are in src/shared/Menus.lua.
local SG = game:GetService("StarterGui")
local gui = K.fresh(SG, "ScreenGui", "MainMenu", { IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 10, ClipToDeviceSafeArea = false })
K.fresh(gui, "Frame", "Bg", { BackgroundColor3 = Color3.fromRGB(14, 14, 15), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
