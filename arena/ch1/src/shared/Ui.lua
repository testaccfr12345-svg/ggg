--STUB (owner: job UI-TEXT). Client. Makes every text, icon and strip of the game: nobody else types a font, size or colour. Numbers: UI_SPEC.md
local Ui = {}
Ui.C = { W = Color3.fromRGB(233, 230, 225), RED = Color3.fromRGB(216, 69, 42), WHITE = Color3.new(1, 1, 1), GREY = Color3.fromRGB(143, 138, 131), BG = Color3.fromRGB(14, 14, 15) }
-- Ui.k() -> number: size of the HUD on this screen, 1 on an iPhone 11. Ui.changed: signal, screen or input device is another one now
-- Ui.safe() -> left, top, right, bottom: free edges in points (notch, Roblox bar, home line)
-- Ui.device() -> "touch" | "keys" | "pad" (last input wins). Ui.touch() -> boolean
-- Ui.gui(name, order, insets) -> ScreenGui, made once, stays over respawns. insets = "safe" | "full" | "top"
-- Ui.text(parent, { text, css, weight = "Bold", color, caps, space, wrap, align, shadow, rich, name }) -> label object: .gui, :set(text), :color(c), .width, .height. css = CSS px, Ui turns it into TextSize (x 1.48) and k
-- Ui.icon(parent, name, points, color) -> ImageLabel. Ui.image(name) -> asset id out of RS.Ids
-- Ui.strip(parent, kind) -> { gui, :fit(width, height), :fade(on, seconds) }: the backing behind the text at the bottom ("say" | "goal" | "note")
-- Ui.round(parent, { right, bottom, size, icon, word, red }) -> button object: .gui, .down, .up (signals), :show(on), :on(boolean) (outline brighter), :word(text), :icon(name)
-- Ui.flat(parent, { x, y, w, h, word, red, css }) -> menu button on the 1280 x 720 canvas: .tapped (signal), :word(text), :enable(on)
-- Ui.canvas(gui) -> Frame 1280 x 720 with the scale "Fit"
-- Ui.show(object, seconds), Ui.hide(object, seconds): soft fade of a whole tree (no slide, no pop); Ui.focus(list): order for pad and keys
return Ui
