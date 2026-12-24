local K, S, UI, V = _G_K, _G_S, _G_UI, _G_Q
local W = UI.window
local bad = 0
local function check(name, ok) if not ok then bad += 1 print("FAIL", name) end end
local function last() return LOG[#LOG] end
local function find(root, n) return root:FindFirstChild(n, true) end
local function click(o) assert(o, "missing") o.Activated:Fire() RUN(0.4) end
local function lit(o) local f = o:FindFirstChild("SelectFill") return f ~= nil and f.BackgroundTransparency == 0 end
RUN(1)
check("button", UI.buttons.Enabled and UI.openButton.Size.X.Offset == 44 and not UI.again.Visible)
click(UI.openButton) check("open", S.open and W.Visible and player_:GetAttribute("OpenUI") == "Troll")
check("6 rows", #UI.list.rows == 6) check("first picked", S.target == 3 and UI.who.Text == "Jane Doe" and lit(UI.rows[3]))
click(UI.rows[2]) check("nova", UI.who.Text == "Nova" and lit(UI.rows[2]) and not lit(UI.rows[3]))
check("13 tiles", #S.tiles == 13)
for _, t in ipairs(S.tiles) do t.b.Activated:Fire() RUN(0.3) check(t.name, last()[1] == "Troll" and last()[2] == t.name and last()[3] == 2 and UI.note.Text == t.name .. ": Nova" and lit(t.b) and t.count.Text == tostring(K.left(t.name)) .. "s left") RUN(0.1) end
click(find(W, "Chicken army")) check("tap again stops", last()[1] == "StopTroll" and last()[2] == "Chicken army" and not lit(find(W, "Chicken army")))
click(find(W, "Dizzy")) check("dizzy stop", last()[1] == "StopTroll") click(find(W, "Dizzy")) RUN(11) check("ends by itself", not lit(find(W, "Dizzy")) and find(find(W, "Dizzy"), "Count").Text == "Can't walk straight" and find(find(W, "Dizzy"), "Count").TextTransparency == 0.5)
click(find(W, "UFO")) click(UI.rows[1]) check("other player not lit", not lit(find(W, "UFO"))) click(UI.rows[2]) check("nova still lit", lit(find(W, "UFO")))
click(find(W, "StopAll")) check("stop all", last()[1] == "StopAll" and not lit(find(W, "UFO")))
click(UI.rows["all"]) click(find(W, "Banana")) check("everyone", last()[3] == "all" and UI.who.Text == "Everyone")
for _, n in ipairs({ "Rock", "Tree", "Animal", "Off" }) do click(find(find(W, "Disguise"), n)) check("disguise " .. n, last()[1] == "Disguise" and last()[2] == (n ~= "Off" and n or nil) and lit(find(find(W, "Disguise"), n))) end
click(UI.rows[2]) click(find(W, "Slap")) RUN(1) click(find(W, "Back")) RUN(1) check("closed", not S.open and not UI.stage.Visible and UI.again.Visible and UI.againText.Text == "Slap Nova")
local n = #LOG click(UI.again) check("again", #LOG == n + 1 and last()[2] == "Slap" and last()[3] == 2)
for i, p in ipairs(PEOPLE) do if p.UserId == 2 then table.remove(PEOPLE, i) break end end game:GetService("Players").PlayerRemoving:Fire() RUN(0.5) check("nova left", not UI.again.Visible)
click(UI.openButton) check("new target", S.target ~= 2 and #UI.list.rows == 5) RUN(1)
PEOPLE = {} game:GetService("Players").PlayerRemoving:Fire() RUN(0.5) check("alone", UI.alone.Visible and S.target == nil and UI.lead.Text == "Pick a player") n = #LOG click(find(W, "Slap")) check("no target", #LOG == n and UI.note.Text == "Pick a player first")
RUN(1) player_:SetAttribute("Troll", false) RUN(0.5) check("not allowed = gone", not S.open and not UI.buttons.Enabled)
local G = PGUI():FindFirstChild("HorizonTrollScreens") local play, stop = G:FindFirstChild("Play"), G:FindFirstChild("Stop") local GS = game:GetService("GuiService")
GS.TouchControlsEnabled = true
play:Fire("Fake kick") RUN(0.5) check("kick", G.Enabled and find(G, "Words").Text == "You were kicked from this experience:\nYou have been kicked.\n(Error Code: 267)" and not GS.TouchControlsEnabled and V.blur.Size == 24)
RUN(3) check("joke", string.find(find(G, "Words").Text, "just kidding") ~= nil) RUN(3) check("kick gone", not G.Enabled and V.root == nil and GS.TouchControlsEnabled and not V.blur.Enabled)
play:Fire("Fake kick") RUN(0.5) click(find(G, "Leave")) check("leave = joke", string.find(find(G, "Words").Text, "LOL") ~= nil) click(find(G, "Leave")) RUN(0.5) check("leave again = gone", not G.Enabled) RUN(4) check("stays gone", not G.Enabled)
play:Fire("Fake death") RUN(1.5) check("died", find(G, "Died").ImageTransparency == 0 and find(G, "Joke").TextTransparency == 1) RUN(1.6) check("kidding", find(G, "Died").ImageTransparency == 1 and find(G, "Joke").TextTransparency == 0) RUN(2) check("death gone", not G.Enabled and GS.TouchControlsEnabled)
play:Fire("Fake death") RUN(1) play:Fire("Fake kick") RUN(1) check("one replaces the other", find(G, "Died") == nil and find(G, "Words") ~= nil) stop:Fire() RUN(1) check("stop", not G.Enabled and GS.TouchControlsEnabled)
play:Fire("Jumpscare") RUN(1) check("no bear = nothing", not G.Enabled) play:Fire("Nothing") RUN(1)
print("fails", bad)
