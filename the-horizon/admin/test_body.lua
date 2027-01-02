local K, S, UI, Q = _G_K, _G_S, _G_UI, _G_Q
local W = UI.window
local bad = 0
local function check(name, ok) if not ok then bad += 1 print("FAIL", name) end end
local function click(o) assert(o, "missing") o.Activated:Fire() RUN(0.4) end
local function last() return LOG[#LOG] end
local function find(root, n) return root:FindFirstChild(n, true) end
local function byText(root, t) for _, d in ipairs(root:GetDescendants()) do if (d.ClassName == "TextLabel") and d.Text == t then local p = d while p and p.ClassName ~= "TextButton" do p = p.Parent end if p then return p end end end end
local function lit(o) local f = o:FindFirstChild("SelectFill") return f ~= nil and f.BackgroundTransparency == 0 end
local function tab(i) return UI.tabs[i].b end
local back = find(W, "Back")
local TOUCH = { UserInputType = Enum.UserInputType.Touch }
local function hold(b, t) b.InputBegan:Fire(TOUCH) RUN(t) b.InputEnded:Fire(TOUCH) RUN(0.4) end
RUN(1)
click(find(PGUI(), "Open")) check("open", S.open and W.Visible and S.page == 1 and S.section == 1)
check("no X", find(W, "CloseHit") == nil)
click(find(W, "fly")) check("fly", S.on.fly == true and last()[1] == "Toggle" and last()[2] == "fly")
check("tab lit", lit(tab(1)) and not lit(tab(2)))
for i = 2, 5 do click(tab(i)) check("tab" .. i, S.page == i and S.pages[i].f.Visible and not S.pages[i - 1].f.Visible and lit(tab(i)) and not lit(tab(i - 1))) end
click(find(W, "Other servers")) check("away", S.page == 6 and S.section == 2 and UI.away.Visible and not UI.here.Visible and not S.pages[5].f.Visible)
local V6 = S.pages[6].f
check("servers", #UI.serversPage.list.rows == 6)
click(find(V6, "Server3")) check("pick server", UI.serversPage.pick.id == 3)
click(byText(V6, "Join hidden")) check("join asks", S.cover ~= nil and byText(S.cover, "Join") ~= nil and UI.over.Visible) click(byText(S.cover, "Cancel")) check("join cancelled", S.cover == nil and last()[1] ~= "JoinServer" and not UI.over.Visible) click(byText(V6, "Join hidden")) click(byText(S.cover, "Join")) check("join", last()[1] == "JoinServer" and last()[2] == 3 and last()[3] == true)
click(byText(V6, "Join normal")) click(byText(S.cover, "Join")) check("join normal", last()[1] == "JoinServer" and last()[3] == false)
click(byText(V6, "Heal all")) check("server heal", last()[1] == "ServerHeal" and last()[2] == 3)
click(byText(V6, "Message")) find(S.cover, "Input").Text = "hi" click(byText(S.cover, "Send")) check("server msg", last()[1] == "ServerMessage" and last()[2] == 3 and last()[3] == "hi")
click(byText(W, "Message all servers")) find(S.cover, "Input").Text = "yo" click(byText(S.cover, "Send to all")) check("all msg", last()[1] == "AllServersMessage" and last()[2] == "yo" and not S.open) RUN(1) click(find(PGUI(), "Open"))
local sf = find(V6, "Input") sf.Text = "island" RUN(.1) check("server search", #UI.serversPage.list.rows == 1) sf.Text = "" RUN(.1)
click(back) check("back closes away", not S.open and not UI.stage.Visible) RUN(1)
click(find(PGUI(), "Open")) check("reopen away", S.open and S.page == 6 and UI.away.Visible)
click(find(W, "This server")) check("home again", S.page == 5 and UI.here.Visible and not UI.away.Visible and lit(tab(5)))
for _, d in ipairs(UI.here:GetDescendants()) do if d.ClassName == "TextLabel" then check("side text", d.TextTransparency < 0.5) end end
click(tab(2))
local I, P2 = UI.items, S.pages[2].f
check("one item", #Q.Items == 1 and Q.Items[1].name == "SON" and I.pick == Q.Items[1])
for _, n in ipairs({ "All", "Tools", "Weapons", "Armor", "Food", "Parts", "Builds" }) do click(byText(P2, n)) check("SON in " .. n, #I.list.rows == 1 and lit(I.list.rows[1].f)) end
check("quick lit", lit(byText(P2, "1")))
click(byText(P2, "9999")) check("amount", S.amount == 9999)
click(I.give) check("give", last()[1] == "GiveItem" and last()[3] == "son" and last()[4] == 9999)
local inp = find(P2, "Input") inp.Text = "SO" RUN(0.1) check("search", #I.list.rows == 1) inp.Text = "zzz" RUN(.1) check("none", I.none.Visible) inp.Text = "" RUN(.1)
click(find(P2, "Trash")) check("ask clear", S.cover ~= nil) hold(byText(S.cover, "Hold to clear"), 0.4) check("short hold does nothing", S.cover ~= nil and last()[1] ~= "ClearInventory") hold(byText(S.cover, "Hold to clear"), 1.3) check("cleared", S.cover == nil and last()[1] == "ClearInventory" and last()[2] ~= 2)
I.openWho() RUN(.3) check("chooser", S.chooser ~= nil) click(back) check("back closes chooser", S.chooser == nil and S.open and S.page == 2)
I.openWho() RUN(.3) click(byText(S.chooser, "Nova")) check("to nova", S.target == 2 and S.chooser == nil)
click(tab(5))
local P5 = S.pages[5].f
check("players", #UI.players.list.rows == 7)
click(find(P5, "everyone")) check("everyone", S.who == "all" and find(P5, "Everyone").Visible)
click(find(P5, "Bring everyone")) check("bring all", last()[1] == "BringAll")
click(find(P5, "Heal all")) check("heal all", last()[1] == "HealAll")
click(find(P5, "Big message")) local mi = find(S.cover, "Input") mi.Text = string.rep("a", 95) check("80", #mi.Text == 80) check("live preview", find(S.cover, "Preview").Text == mi.Text) click(byText(S.cover, "Send")) check("msg", last()[1] == "BigMessage" and not S.open) RUN(1) click(find(PGUI(), "Open"))
click(find(P5, "Big message")) click(byText(S.cover, "Send")) check("empty not sent", S.cover ~= nil) click(byText(S.cover, "Cancel")) click(byText(W, "Reset all")) click(byText(S.cover, "Reset")) check("reset everyone", S.who == "all" and S.on.fly == false)
click(find(P5, "novaaa22")) check("nova", S.who == 2 and not find(P5, "Everyone").Visible)
click(find(P5, "Freeze")) check("freeze", last()[1] == "Freeze" and last()[3] == true)
click(find(P5, "fly")) check("pfly", K.state(2).fly == true)
click(find(P5, "Inventory")) check("inv", S.page == 7 and lit(tab(5)))
local V = UI.inventory
click(find(V.f, "bag1")) check("slot", V.area == "bag" and V.take.Visible)
click(V.take) check("take", last()[1] == "TakeItem" and last()[5] == "son" and last()[6] == 64 and K.inventory(2).bag[1] == nil and not V.take.Visible)
click(find(V.f, "armor1")) click(V.delete) check("armor off", last()[1] == "DeleteItem" and last()[3] == "armor")
click(byText(V.f, "Put item in")) check("put", S.page == 2 and S.target == 2 and I.who.Text == "To Nova")
click(I.give) check("give nova", last()[2] == 2)
click(back) check("back to inventory", S.page == 7 and S.who == 2) click(back) check("back to players", S.page == 5 and S.open and S.target == nil)
UI.setInventory:Fire(2, { bag = { { "weird_id", 3 } } }) click(find(P5, "Inventory")) check("unknown item", find(find(V.f, "bag1"), "Fallback").Text == "weird_id") click(back)
click(byText(P5, "Send animal")) check("send page", S.page == 3 and S.animalFor.kind == "send" and UI.animals.who.Visible)
click(back) check("back from send", S.page == 5 and S.animalFor == nil)
click(byText(P5, "Send animal")) check("one animal", #Q.Animals == 1 and Q.Animals[1].name == "SON") click(UI.animals.list.rows[1].f) click(byText(S.pages[3].f, "Send it")) check("sent", last()[1] == "SendAnimal" and last()[2] == 2 and S.page == 5)
click(find(P5, "Make animal")) click(byText(S.pages[3].f, "Turn into it")) check("be", last()[1] == "BeAnimal" and last()[2] == 2)
click(tab(3)) check("normal", UI.animals.normal.Visible) click(byText(S.pages[3].f, "Spawn 1")) check("spawn", last()[1] == "SpawnAnimal")
for _, n in ipairs({ "Land", "Sea", "Birds", "Zombies" }) do click(byText(S.pages[3].f, n)) check("SON in " .. n, #UI.animals.list.rows == 1) end
click(UI.animals.trash) check("ask", S.cover ~= nil) click(byText(S.cover, "Cancel")) check("cancel", S.cover == nil and last()[1] == "SpawnAnimal")
click(UI.animals.trash) hold(byText(S.cover, "Hold to remove"), 1.3) check("removed", last()[1] == "RemoveAnimals")
click(tab(4)) click(find(S.pages[4].f, "Storm")) check("storm", last()[2] == "Storm")
click(find(S.pages[4].f, "Loot drop")) check("loot", S.page == 2 and S.loot) click(I.give) check("loot drop", last()[1] == "LootDrop") click(back) check("back from loot", S.page == 4 and not S.loot)
click(tab(5)) click(byText(W, "Reset all")) click(byText(S.cover, "Reset")) check("reset", K.state(2).freeze == nil)
RUN(1) click(back) check("closed", not S.open and not UI.stage.Visible)
RUN(1) click(find(PGUI(), "Open")) check("reopen", S.open and S.page == 5 and lit(tab(5)))
local n = 0 for _, d in ipairs(W:GetDescendants()) do n += 1 if d.ClassName == "TextLabel" and d.Visible and d.TextTransparency > 0.7 then print("faint", d.Text, d.TextTransparency) end end
print("objects", n, "fails", bad)
do
	local PG = PGUI() local g = PG:FindFirstChild("HorizonAnnouncement")
	check("one script has the announcement", g ~= nil and g:FindFirstChild("Announce") ~= nil)
	for _ = 1, 80 do RUN(0.5) end
	g:FindFirstChild("Announce"):Fire("Hello all")
	RUN(0.2)
	check("announcement text", find(g, "Words").Text == "Hello all")
	print("fails after announcement", bad)
end
