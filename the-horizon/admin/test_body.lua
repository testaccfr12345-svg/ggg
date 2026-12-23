local K, S, UI, Q = _G_K, _G_S, _G_UI, _G_Q
local W = UI.window
local bad = 0
local function check(name, ok) if not ok then bad += 1 print("FAIL", name) end end
local function click(o) assert(o, "missing") o.Activated:Fire() RUN(0.4) end
local function last() return LOG[#LOG] end
local function find(root, n) return root:FindFirstChild(n, true) end
local function byText(root, t) for _, d in ipairs(root:GetDescendants()) do if (d.ClassName == "TextLabel") and d.Text == t then local p = d while p and p.ClassName ~= "TextButton" do p = p.Parent end if p then return p end end end end
RUN(1)
click(find(PGUI(), "Open")) check("open", S.open and UI.window.Visible and S.page == 1)
click(find(W, "fly")) check("fly", S.on.fly == true and last()[1] == "Toggle" and last()[2] == "fly")
check("tab lit", UI.tabs[1].b.BackgroundTransparency == 0 and UI.tabs[2].b.BackgroundTransparency == 0.96)
for i = 2, 6 do click(UI.tabs[i].b) check("tab" .. i, S.page == i and S.pages[i].f.Visible and not S.pages[i - 1].f.Visible) end
check("servers", #UI.serversPage.list.rows == 8)
click(find(S.pages[6].f, "Server3")) check("pick server", UI.serversPage.pick.id == 3)
click(byText(S.pages[6].f, "Join hidden")) check("join", last()[1] == "JoinServer" and last()[2] == 3 and last()[3] == true)
click(UI.tabs[2].b)
local I = UI.items
check("quick lit", find(byText(S.pages[2].f, "1"), "SelectFill").BackgroundTransparency == 0)
check("items all", #I.list.rows == #Q.Items)
click(byText(S.pages[2].f, "9999")) check("amount", S.amount == 9999)
click(I.list.rows[12].f) check("choose", I.pick == Q.Items[12])
click(I.give) check("give", last()[1] == "GiveItem" and last()[3] == Q.Items[12].id and last()[4] == 9999)
click(byText(S.pages[2].f, "Recent")) check("recent", #I.list.rows == 1)
click(byText(S.pages[2].f, "Armor")) check("armor", #I.list.rows == 16)
click(byText(S.pages[2].f, "All"))
local inp = find(S.pages[2].f, "Input") inp.Text = "SWORD" RUN(0.1) check("search " .. #I.list.rows, #I.list.rows == 2) inp.Text = "zzz" RUN(.1) check("none", I.none.Visible) inp.Text = "" RUN(.1)
click(UI.tabs[5].b)
local P5 = S.pages[5].f
check("players", #UI.players.list.rows == 6)
click(find(P5, "novaaa22")) check("nova", S.who == 2)
click(find(P5, "Freeze")) check("freeze", last()[1] == "Freeze" and last()[3] == true)
click(find(P5, "fly")) check("pfly", K.state(2).fly == true)
click(find(P5, "Inventory")) check("inv", S.page == 7)
local V = UI.inventory
click(find(V.f, "bag1")) check("slot", V.area == "bag" and V.take.Visible)
click(V.take) check("take", last()[1] == "TakeItem" and last()[5] == "planks" and last()[6] == 64 and K.inventory(2).bag[1] == nil and not V.take.Visible)
click(find(V.f, "armor1")) click(V.delete) check("armor off", last()[1] == "DeleteItem" and last()[3] == "armor")
click(byText(V.f, "Put an item in")) check("put", S.page == 2 and S.target == 2 and I.who.Text == "To Nova")
click(I.give) check("give nova", last()[2] == 2)
click(UI.tabs[5].b) check("still nova", S.who == 2) check("target gone", S.target == nil)
click(byText(P5, "Send animal")) check("send page", S.page == 3 and S.animalFor.kind == "send" and UI.animals.who.Visible)
click(UI.animals.list.rows[5].f) click(byText(S.pages[3].f, "Send it")) check("sent", last()[1] == "SendAnimal" and last()[2] == 2 and S.page == 5)
click(find(P5, "Make animal")) click(byText(S.pages[3].f, "Turn into it")) check("be", last()[1] == "BeAnimal" and last()[2] == 2)
click(UI.tabs[3].b) check("normal", UI.animals.normal.Visible) click(byText(S.pages[3].f, "Spawn 1")) check("spawn", last()[1] == "SpawnAnimal")
click(byText(S.pages[3].f, "Zombies")) check("zombies", #UI.animals.list.rows == 1)
click(byText(S.pages[3].f, "Remove all")) check("ask", S.cover ~= nil) click(byText(S.cover, "Cancel")) check("cancel", S.cover == nil and last()[1] == "SpawnAnimal")
click(byText(S.pages[3].f, "Remove all")) click(byText(S.cover, "Remove")) check("removed", last()[1] == "RemoveAnimals")
click(UI.tabs[4].b) click(find(S.pages[4].f, "Storm")) check("storm", last()[2] == "Storm")
click(find(S.pages[4].f, "Loot drop")) check("loot", S.page == 2 and S.loot) click(I.give) check("loot drop", last()[1] == "LootDrop") click(UI.tabs[2].b) check("loot off", not S.loot)
click(UI.tabs[5].b) click(byText(P5, "Big message")) local mi = find(S.cover, "Input") mi.Text = string.rep("a", 95) check("80", #mi.Text == 80) click(byText(S.cover, "Send to everyone")) check("msg", last()[1] == "BigMessage")
click(byText(W, "Reset all")) check("reset", S.on.fly == false and K.state(2).freeze == nil)
RUN(1) click(find(S.pages[2].f, "x") or find(W, "CloseHit")) check("closed", not S.open and not UI.stage.Visible)
RUN(1) click(find(PGUI(), "Open")) check("reopen", S.open and S.page == 5)
local n = 0 for _, d in ipairs(W:GetDescendants()) do n += 1 if d.ClassName == "TextLabel" and d.Visible and d.TextTransparency > 0.7 then print("faint", d.Text, d.TextTransparency) end end
print("objects", n, "fails", bad)
