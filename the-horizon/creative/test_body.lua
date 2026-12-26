local K, S, UI, Q = _G_K, _G_S, _G_UI, _G_Q
local W = UI.window
local bad = 0
local function check(name, ok) if not ok then bad += 1 print("FAIL", name) end end
local function last() return LOG[#LOG] end
local function find(root, n) return root:FindFirstChild(n, true) end
local function click(o) assert(o, "missing") o.Activated:Fire() RUN(0.4) end
local function byText(root, t) for _, d in ipairs(root:GetDescendants()) do if d.ClassName == "TextLabel" and d.Text == t then local p = d while p and p.ClassName ~= "TextButton" do p = p.Parent end if p then return p end end end end
local function lit(o) local f = o:FindFirstChild("SelectFill") return f ~= nil and f.BackgroundTransparency == 0 end
local TOUCH = { UserInputType = Enum.UserInputType.Touch }
local function hold(b, t) b.InputBegan:Fire(TOUCH) RUN(t) b.InputEnded:Fire(TOUCH) RUN(0.4) end
local function note(t) check("note " .. t, UI.note.Text == t) end
RUN(1)
local open = find(PGUI(), "Open")
check("button shown", PGUI():FindFirstChild("HorizonCreativeButton").Enabled and UI.openIcon.Image == "rbxassetid://103149563656273" and UI.open.Size.X.Offset == 44)
click(open) check("open", S.open and W.Visible and S.page == 1) check("button hidden while open", UI.open.BackgroundTransparency == 1)
for i = 2, 5 do click(find(W, "Tab" .. Q.Pages[i])) check("tab " .. i, S.page == i and S.pages[i].f.Visible and not S.pages[i - 1].f.Visible) for j, t in ipairs(UI.tabs) do check("tab text", math.abs(t.TextTransparency - (j == i and 0 or 0.25)) < 0.01) end end
click(find(W, "TabItems"))
local I = S.pages[1].f
for _, n in ipairs(Q.ItemChips) do click(byText(I, n)) check("SON in " .. n, #UI.items.list.rows == 1 and lit(UI.items.list.rows[1].f)) end
click(byText(I, "9999")) check("9999", S.amount == 9999 and lit(byText(I, "9999")) and not lit(byText(I, "1")))
click(find(I, "More")) check("max", S.amount == 9999) click(find(I, "Less")) check("less", S.amount == 9998)
click(byText(I, "Take")) check("take", last()[1] == "GiveItem" and last()[2] == "son" and last()[3] == 9998) note("You got 9998 SON")
UI.items.input.Text = "zzz" RUN(0.1) check("none", UI.items.none.Visible) UI.items.input.Text = "so" RUN(0.1) check("found", #UI.items.list.rows == 1) UI.items.input.Text = "" RUN(0.1)
click(byText(I, "Clear inventory")) check("ask", S.cover ~= nil and UI.over.Visible) hold(byText(S.cover, "Hold to clear"), 0.4) check("short hold", S.cover ~= nil and last()[1] == "GiveItem") hold(byText(S.cover, "Hold to clear"), 1.3) check("cleared", S.cover == nil and last()[1] == "ClearInventory" and not UI.over.Visible)
click(find(W, "TabAnimals")) local A = S.pages[2].f
for _, n in ipairs(Q.AnimalChips) do click(byText(A, n)) check("animal in " .. n, #UI.animals.list.rows == 1) end
click(byText(A, "Giant")) check("size", S.size == 3 and lit(byText(A, "Giant")) and not lit(byText(A, "Normal")))
for _ = 1, 25 do click(find(A, "More")) end check("max animals", S.spawn == 20)
click(byText(A, "Spawn 20")) check("spawn", last()[1] == "SpawnAnimal" and last()[2] == "SON" and last()[3] == 20 and last()[4] == 3)
click(byText(A, "Be this animal")) check("be", last()[1] == "BeAnimal" and last()[2] == "SON" and last()[3] == 3) click(byText(A, "Be yourself again")) check("yourself", last()[1] == "BeAnimal" and last()[2] == nil and byText(A, "Be this animal") ~= nil)
click(find(A, "friendly")) check("friendly", last()[2] == "friendly" and last()[3] == true)
click(byText(A, "Remove all")) click(byText(S.cover, "Cancel")) check("cancel", S.cover == nil and last()[1] == "Toggle") click(byText(A, "Remove all")) hold(byText(S.cover, "Hold to remove"), 1.3) check("removed", last()[1] == "RemoveAnimals")
click(find(W, "TabPirates")) local R = S.pages[3].f
for _, n in ipairs({ "Marksman", "Swordsman", "Captain" }) do click(find(R, n)) check(n .. " picked", lit(find(R, n)) and UI.pirates.name.Text == n) click(byText(R, "5")) click(byText(R, "Spawn 5")) check(n .. " spawned", last()[1] == "SpawnPirate" and last()[2] == n and last()[3] == 5) note("Spawned 5 " .. n) end
check("only one lit", not lit(find(R, "Marksman")) and not lit(find(R, "Swordsman")))
click(byText(R, "Remove all")) hold(byText(S.cover, "Hold to remove"), 1.3) check("pirates removed", last()[1] == "RemovePirates")
click(find(W, "TabWorld")) local O = S.pages[4].f
for _, n in ipairs(Q.Weather) do click(byText(O, n)) check(n, last()[1] == "Weather" and last()[2] == n and lit(byText(O, n))) end
for _, n in ipairs({ "DragTime", "Dragworld" }) do check(n, find(O, n) ~= nil) end
click(find(W, "TabMe")) local M = S.pages[5].f
for _, p in ipairs(Q.Powers) do click(find(M, p[2])) check(p[1], last()[1] == "Toggle" and last()[2] == p[2] and last()[3] == true and lit(find(M, p[2]))) click(find(M, p[2])) check(p[1] .. " off", last()[3] == false) end
click(find(M, "fly")) RUN(1) click(find(W, "Back")) check("closed", not S.open and not UI.stage.Visible and player_:GetAttribute("OpenUI") == nil and UI.open.BackgroundTransparency < 0.1)
RUN(1) click(open) check("reopen", S.open and S.page == 5 and lit(find(M, "fly")))
RUN(1) player_:SetAttribute("OpenUI", "Shop") RUN(0.5) check("other menu closes it", not S.open and player_:GetAttribute("OpenUI") == "Shop")
RUN(1) click(open) RUN(1) player_:SetAttribute("Creative", false) RUN(0.5) check("not creative = gone", not S.open and not PGUI():FindFirstChild("HorizonCreativeButton").Enabled)
player_:SetAttribute("Creative", true) RUN(1) click(open) RUN(1) click(find(W, "TabItems")) RUN(1) find(W, "TabPirates").Activated:Fire() find(R, "Marksman").Activated:Fire() RUN(0.09) find(R, "Swordsman").Activated:Fire() RUN(1) check("quick tap", lit(find(R, "Swordsman")) and not lit(find(R, "Marksman")) and not lit(find(R, "Captain")))
find(W, "TabMe").Activated:Fire() RUN(0.05) find(M, "noclip").Activated:Fire() RUN(1) check("quick toggle", lit(find(M, "noclip")) and byText(M, "Noclip").Text ~= nil) for _, d in ipairs(find(M, "noclip"):GetChildren()) do if d.ClassName == "TextLabel" then check("quick toggle text", d.TextTransparency == 0) end end
local n = 0 for _, d in ipairs(W:GetDescendants()) do n += 1 check("no icon", d.ClassName ~= "ImageLabel") end
print("objects", n, "fails", bad)
