# The Horizon — handoff for Claude Code

Roblox open-world survival game (R6, first person, PC + mobile) by Darya / Quartz Interactive.
Full game overview: `docs/THE_HORIZON_PROJECT_OVERVIEW.txt`. Read it first. It lists what is
designed vs. actually working and the rules for working on this project.

## Where things stand
- **UI exists, gameplay mostly doesn't.** The UI screens were designed earlier. Almost nothing is server-side yet:
  no server inventory, gathering, saving, building, combat or NPC logic.
- **New this session:** the Inventory + Crafting + Hotbar screen, designed as an HTML preview
  and then built in Roblox (`roblox/HorizonInventoryUI.client.lua`).

## Files
| Path | What it is |
| --- | --- |
| `roblox/HorizonInventoryUI.client.lua` | LocalScript (StarterPlayerScripts). The full inventory/crafting/hotbar UI with a LOCAL demo inventory. **The only script for now — the user wants UI only, no server scripts yet.** |
| `roblox/InventoryModule.module.lua` | ModuleScript named `InventoryModule` (was `Motion`), INSIDE the HorizonInventoryUI LocalScript (required, the UI waits for it). Flying items, drag ghost, drop pill, landing pop, hit-testing. |
| `design/InventoryCrafting_preview.html` | **Open this in a browser** to see the approved design working (Tab = open/close, 1–8 = hotbar, Craft/All test the queue). Standalone, matches the latest decisions. |
| `design/InventoryCrafting.dc.html` | Source of the approved HTML preview (Claude Design canvas format; needs the canvas runtime to render). Live canvas: https://claude.ai/artifact/THsdwNwjTZUf2NXa1FVNbJ |
| `design/icons/*.svg` | Placeholder item icons used in the preview only. The Roblox script uses the user's real `rbxassetid` images. |
| `docs/old_SurvivalCraftingUI_reference.lua` | The user's OLD crafting UI script. Reference for style, the original `CraftingProgress` element, asset IDs and recipes. Don't run it alongside the new script. |
| `docs/THE_HORIZON_PROJECT_OVERVIEW.txt` | Whole-game design doc + status + rules. |

## NEW UI LIST (user, 2026-12-04) - work through these when asked
1. Campfire  2. Map (REMOVED by user)  3. Tool Durability  4. Crop Plot  5. Torch / Fuel  6. Player List  7. Raft / Boat

## Campfire (UI only, LocalScript + module) - item 1 of the new list
- `roblox/HorizonCampfireUI.client.lua` (+ txt) with ModuleScript `CampfireModule` INSIDE it. EXACT copy of the Refining Forge (HorizonForgeUI + ForgeModule) with Forge->Campfire renamed everywhere (hooks, events, gui/blur names) and only these changes: title "Campfire", 12 slots (6x2), status "Cooking... (m:ss)" (label "CookingStatus"), help "Requires fuel to activate. Put raw meat or fish in this to cook it.", backpack hint "Tap/Click food or fuel to put it in", toast "Campfire is full", sound name CookDone, items raw_meat "Raw Meat" + raw_fish "Raw Fish" (Image "" = shows the name). Mockup: user's IMG_8061.
- Hooks (no comments allowed): `CampfireHooks.OpenCampfire(campfireId)`, `MoveToCampfire(slot, amount)`, `TakeFromCampfire(slot, amount)`, `TakeAll()`, `LightFire()`, `PutOutFire()`. BindableEvents in PlayerGui.HorizonCampfireUI: `OpenCampfire:Fire(id)`, `CloseCampfire:Fire()`, `SetCampfireState:Fire({ Items, HasFuel, Burning, TimeLeft })`.
- Test (SHOW_TEST_BUTTONS): "Campfire" button, campfire starts with Raw Meat 2, Raw Meat 1, Raw Fish 3, Planks 12; planks = fuel; Light fire runs the forge's fake 16s loop.
- RULE for EVERY forge-style screen (user, "i will not repeat ts again"): the X and the "used / N" count use EXACTLY the forge's size and position (X (1,-54,0,12) 41x41, count (1,-21,0,63) T32). Fire: no fuel = can't light ("No fuel" grey); lighting works even with no food/ore inside.

## Tool durability (in HorizonInventoryUI + InventoryModule) - item 3 of the new list
- Picked from design/durability_options.png = A: thin bar at the BOTTOM of backpack + hotbar slots (inset 8, 4 tall, 6 from bottom, black @0.41, radius 3, fill inset 1): colour SLIDES smoothly (user picked 2 in design/durability_bar_v2.png): red rgb(224,122,110) at 0 -> yellow accent at 50% -> green rgb(127,200,107) at 100% (Color3:Lerp). HIDDEN at full durability (user). Name line (invInfo) shows "Stone Pickaxe  80/100" for tools (user picked).
- Split bar (hold amount) + throw bar restyled to the same thin bar at the TOP (8, 6): split = solid yellow, throw = solid coral; no gradient/glow/stroke (user picked C from design/split_throw_name_explain.png). Bars are built by `Motion:thinBar(button, name, pos)` in InventoryModule.
- Data: slot entry `{ id, n, d }`, d = durability left (nil = full). ITEMS[id].Durability = max: 100 PLACEHOLDER on stone_axe, stone_pickaxe, stone_spear, wooden_club, stone_sword, bow, wooden_shield, building_hammer (torch left out: Torch/Fuel is its own list item). Items with Durability NEVER stack (addItem, moveTo, PC placeOne/gather) and keep d when moved/picked/returned (PC cursor carries d).
- Hook (no comments allowed): `PlayerGui.HorizonInventoryUI.SetDurability:Fire(area, slot, value)` (area "bp"/"hb"). Demo: hotbar Stone Axe 80, backpack slot 9 Stone Pickaxe 20.
- LocalScript is ~69.2k raw (limit ~70k): put new code in InventoryModule.
- Fix (user video): renderSlot compared booleans when a slot was Hidden during a fly (max = false) -> error stopped the refresh, the source slot kept the item. Now `... or nil`.
- invInfo name line fades in 0.15 Sine Out from empty / out 0.12 then clears (`Motion:fadeText`); text-to-text changes are instant (hold amount updates).
- Crafting strip: NO scrollbar; strips live in CanvasGroup "StripFade" (20,73, 1,-40 x 112) with the build menu's edge fade (`Motion:edgeFade`: UIGradient 22% edges, left when scrolled, right while more to the right, 0.18 Sine).
- HOTBAR UPDATE (user prompt + IMG_8068 picture, supersedes the colour/outline rules above): equipped hotbar slot = NO yellow outline; cream #EDE8DC fade Frame "EquipFade" (ZIndex 0, UIGradient Rotation -90, transparency 0.65 at bottom -> 1 at 75%) + UIScale 1.05 on the slot (slot anchor 0.5,0.5 so it grows in place), both tweened 0.12 Quad Out (`Motion:equipLook`, `Motion:setEquipped`). ALWAYS one slot equipped (user: never unequip all), so the selected slot keeps the look even when empty; name only shows when it holds an item. Yellow ring still used for pick/drag/hover (user: keep). Held name: size 22, no stroke, scaled by the hotbar scale (same look PC/mobile), bottom at -(16 + slot)*hb, fades in 0.15, stays 1.5s, out 0.25; switching restarts it. Durability bar now `Motion:durBar`: 3 tall, inset 8, bottom 6 up, black @0.55, fully rounded, fill = full track height; colour cream > 30%, yellow <= 30%, red #C4553F <= 10%; HIDDEN at 100% (user), shown in backpack + hotbar. SetDurability value <= 0 = item breaks (slot emptied; equipped -> name fades out).
- SELECT LOOK (user spec 7 + IMG_8073, replaces the yellow outline in the inventory grids): `Motion:selectParts(ui, radius)` adds "SelectFill" (cream, ZIndex 0) + "SelectRing" (inset 1, cream 1px UIStroke) to every backpack + hotbar slot; `Motion:selectLook(ui, level, instant)` tweens 0.12 Quad Out. Level 2 = FULL (picked / hold-amount pick): fill 0.84 + border 0.65. Level 1 = HALF (PC hover, drag-over target, PC split marks): border 0.8, no fill (picture shows no fill change). Equipment slots: their own thin border 0.88 -> 0.8 on hover/drag-over. Picked hotbar slots use it too (user). The old yellow Stroke is now only the "crafted" flash. Recipe tiles unchanged. Station screens NOT done yet (user: not now). Confirmations: later (user).
- SELECT LOOK v2 (user took the cream box back): FULL (picked) = the hotbar's bottom fade but 40% less white (SelectFill UIGradient 0.79 at bottom -> 1 at 75%, no border, no scale). HALF (hover/drag-over) unchanged = border 0.8.
- LANDING TICK FIX (user videos): real cause = UDim Offset is an INTEGER, so the flyer's centre/size (UDim2.fromOffset of float AbsolutePositions) were truncated and it landed up to 1pt off, then snapped to the real icon. Flyer, ghost and PC cursor picture now use `Motion:at(v)` = UDim2.fromScale(v / layer.AbsoluteSize) (exact). Crossfade removed again (instant swap). The durability bar fades in 0.2s on landing (`Motion:fadeBar`). Station modules (Chest/Forge/etc.) still have the old offset flyer (not asked yet).
- Inventory main chunk has ~222 top-level locals by line count (Lua 5.x refuses >200, but it runs in the user's game). Never add new top-level locals; put things in the module.

## HANDOFF FROM THE USER'S OTHER CHAT (2026-12-04) - this chat is the only one from now on
- Full text: `handoff/HANDOFF_PROMPT.txt`. Scripts: `handoff/Scripts/<Name>/` (RespawnAndDeath, HealthHUD, InteractionPrompt, MobileButtons, PCKeyHints, Notification (ModuleScript, notify(text)), LookInfo, ItemFeed, Objectives, MobileInGameSettings, PCInGameSettings, DryingRack+DryingRackModule, LootBag+LootBagModule, ArmorStand+ArmorStandModule), `handoff/Lobby/` (HorizonLobbyUI + Lobby2Module + Genetics + GeneticsReveal), `handoff/Images/`. These are the user's NEWEST versions; edit these, not older copies.
- ItemFeed and LookInfo from the handoff REPLACED roblox/HorizonItemFeed + HorizonLookInfo (+ txt): the feed now sits bottom-left ABOVE the HealthHUD (Left 18, Bottom 79); LookInfo no longer moves the feed (SetFeedSide gone). This move (done in the other chat) was what the user meant by "move the -+ above the health HUD" = the feed itself. DONE. Its "+ Item / - Item" TestButtons stay at (0,12, 0.5,0).
- Extra rules from the handoff (on top of the ones below):
  - Change ONLY what is asked. Match HTML/pictures EXACTLY (measure). Unsure change = preview picture first, wait for approval.
  - Send scripts as .txt; zip only when asked, one folder per UI (LocalScript .txt + its module .txt).
  - Inventory panel (left panel in Forge / Drying Rack / Loot Bag / Armor Stand) stays exactly like the Refining Forge one unless asked.
  - Animations: TweenService directly on real properties (no NumberValue + Changed per frame, the test app stutters); Sine or Quint easing, no instant snaps.
  - No click sound when tapping something already selected (same tab / same Off-On option). Click sound 117258347937945 (volume 0.7).
  - Test app Lua: NO generalized iteration (always pairs/ipairs); keep top-level locals well under 200 (else "invalid argument #2 to 'format'" with no line); avoid the utf8 library (string.gmatch byte pattern instead); compound operators OK; connect Tween.Completed BEFORE :Play(). (Note: HorizonBuildUI and HorizonSignUI still use utf8.* - they worked for the user; don't change unless asked.)
- Style from the handoff: dim rgb(6,9,8); buttons corner 12, white @0.93 + cream stroke @0.86, yellow buttons solid; two-option switch = black @0.68 box 46 tall, inset 3, 40-tall pill slides 0.22 Quint Out ("Off" pill cream @0.15, "On" yellow); sliders: no outline, track black @0.68, yellow fill, cream dot grows 3% while held. Lobby/settings canvas: s = max(min(vpY/720, vpX/1280), 0.2) on 1280x720. HUDs (ItemFeed, LookInfo, Objectives): 896x414 scaled by min(w/896, h/414).
- Image IDs: Settings gear 93120520305809, Display 87416244203700, HUD 93361219046437, Controls 130638751737176, Reset 71974012930914, Save 111286788745824, Return to lobby 84917143654767, Lobby back arrow 111560708284255, Lobby chevron 137935344939357, Move (Edit) 112814575203769, Keyboard (Rebind) 129169249218508, Poses normal 86094579359802 / hands out 78804929230434 / wave 139299437235846, Objective line 108505609547062, Mobile Jump 90498940473124 / Sprint 116064107344508 / Crouch 116577259921226. Not uploaded yet: Settings_editor_tab.png, Settings_editor_chevron.png (mobile settings uses a plain rounded tab until then).
- Chestplate/Leggings Equipment labels: DONE in this chat for Inventory, Storage, Forge, FishTrap, PreservingBox, CompostBin (handoff's DryingRack/LootBag/ArmorStand already had it).
- Still to do (when asked): image ids for raw meat, raw fish, jerky, real armor; before release PCKeyHints FORCE_SHOW = false and every SHOW_TEST_BUTTONS = false; all real game logic (UI only, empty hooks).

## Build UI (UI only, separate LocalScript)
- `roblox/HorizonBuildUI.client.lua` (+ `txt/HorizonBuildUI.txt`): LocalScript in StarterPlayerScripts. Reference: `design/Horizon_Build_UI.html` (896x414, safe area).
- UI only. Everything it reads/triggers goes through the `BuildHooks` functions at the top (IsHammerEquipped = character holds a Tool named "Building Hammer";
  GetLookedAtPiece returns nil; GetMaterialCount uses PLACEHOLDER_MATERIALS; GetPieceCost uses the HTML structure costs, placeables return nil = Select disabled;
  StartPlacing/RotatePlacing/PlacePiece/CancelPlacing/Upgrade/Repair/Destroy are empty). No comments, so the hook list lives here.
- Icons/pictures: `design/build_icons/*.png` (rendered from the HTML SVGs, cream). IDs go in CONFIG.Icons and CONFIG.PieceImages.
- User said the Jump/Sprint/Crouch buttons in the HTML don't exist in the build script; they live in the user's own `HorizonMobileButtons` script.
  The Build/Rotate mobile buttons copy that script's style and placement (own ScreenGui, real px, placed relative to the native TouchGui JumpButton: Build at +26.5,-131, Rotate at +26.5,-189 from its centre).
- Build menu = a copy of the inventory's Crafting panel (user: "literally use the craft side"): 640x560 inventory design units, widened by the same stretch,
  same scale and vertical centre as the inventory menu, centred horizontally. Same title, close button, tabs (auto-shrink to fit 5 tabs), tiles 90x100,
  preview card, material row, "Recipe not set yet" box and button as crafting. Same dim (rgb 12,11,6 @ 0.16), panel 0.32 and blur 12.
  Open/close animation is an exact copy of the inventory's (fade + text fade, 0.985 -> 1 grow, close shrink to 0.96, same timings and lock).
- Material row and Select button copy the inventory crafting style (row 52 tall, icon 42, Ready = yellow, missing = rgb 244,164,124). `TestPieceImage` (wall) fills every piece with no picture.
- Tiles never show the word "Wooden" (only the preview name does). Tiles are square 100x100, gap 7, no scrollbar. ExtraWidth = 100 (user tuned). Row is 100 tall (no scrollbar gap), preview/side moved up to y 186 and 354 tall. Build button + PC key legend stay visible while the menu is open (button gui DisplayOrder 13, above the dim). Tapping the dim does NOT close the menu. The row sits in a CanvasGroup (user asked) with a UIGradient edge fade (22%):
  right fade while more tiles are to the right, left fade once scrolled; no fades if everything fits (fades tween in/out 0.18s). Detected from first/last tile positions.
- The width tuner was removed (user). `ShowPieceMenuForTesting = true` makes GetLookedAtPiece return a demo Wooden Wall (60/100 hp) so the Upgrade/Repair/Destroy menu always shows (no building system yet).
- Piece menu = the user's mockup: centred, name in spaced caps + thin health bar, then 3 columns (keycap icon/E R X, UPGRADE / REPAIR / DESTROY, cost) with no row boxes,
  interaction-prompt styling (UIShadow, keycap rgb 37,30,24). Own ScreenGui "HorizonBuildPieceMenu"; its bottom sits above the inventory hotbar and the held-item name (same hotbar math), scale like the prompt.
- PLACE PROMPT v2 (user mockup IMG_7941, 2x of 896x414): key (as before) -> STATUS line (13, caps, letter spacing 1 via spaced(), green #9CCB8E "READY TO PLACE" or red #E07A6E reason; key fades to 0.45 alpha when blocked, 0.15s) -> name "PLACE <PIECE>" (as before) -> stability bar 200x4 (dark @0.45, cream 1px stroke @0.92, rounded, fill tweened 0.15 Quad Out: >=0.7 green "Strong support", >=0.35 yellow "Weak support", >0 red "Very weak support", 0 red "No support") -> bottom row 200 wide: support text left, cost "4 Planks" right (cream @0.3). Design px converted to prompt units via ActionTextSize/17 (name line = size 17). Gaps measured from the mockup.
  Hooks (TODO build system): BuildHooks.GetStability(name, stone) -> CONFIG.TestStability (0.4), BuildHooks.GetPlaceBlockReason(name, stone) -> CONFIG.TestBlockReason ("" = none; e.g. "NEEDS SUPPORT", "SOMETHING IN THE WAY", "TOO FAR"); not enough materials -> "NEED X MORE <MATERIAL>" automatically from GetMaterialCount. Refreshed in renderHud and every 0.1s while placing (only changes when values change).
  LOCALS LIMIT: the build script's main chunk is at ~200 locals (Lua/Luau hard limit). New prompt objects live in ONE table `PX` (PX.promptStatus, PX.promptBar, ...). Add new top-level things to PX, not as new locals. Script ~67k raw.
- `ShowWithoutHammer = true` is a test switch (UI shows without the hammer). Place prompt = exact copy of the user's HorizonInteractionPrompt script (own ScreenGui "HorizonBuildPrompt", same settings, UIShadow, haze, fade). Text "PLACE WOODEN WALL"; keycap TAP on mobile, CLICK on PC (box widens to fit CLICK). The cost line under it was dropped to match their prompt.

## Item feed (UI only, separate LocalScript)
- `roblox/HorizonItemFeed.client.lua` (+ txt): top-centre feed of added/removed items (ref 896x414 safe area, 8px from top (user: slightly up)). No panel; 16px icon + Patrick Hand text with UIShadow.
  Added cream, removed rgb 224,122,110 (text only; icons keep their normal colours). Newest on top, max 3, rank alpha 1/0.7/0.4, 2s then fade. NO merging: every gain/loss is its own new line (user). Older lines slide down and dim smoothly (0.18s); new line drops in from 10px above; the pushed-out oldest slides one slot down while fading.
- Hook (no comments allowed): other LocalScripts fire the BindableEvent (`shared`/`_G` are blocked in the user's in-game script runner, SLVM)
  `PlayerGui.HorizonItemFeed.ItemFeedAdd:Fire(itemName, amount)` (amount < 0 = removed). The inventory should call it wherever items are added/removed (addItem/removeItem/drop etc.).
- `SHOW_TEST_BUTTONS = true` shows a Frame "TestButtons" (+ Item / - Item) on the left middle. Icons: the user supplies their own IDs in CONFIG.Icons. Do NOT make icons for the user unless asked.

## Look-at info box (inside the item feed script)
- NOW ITS OWN SCRIPT (user asked to split): `roblox/HorizonLookInfo.client.lua` (+ txt), ScreenGui "HorizonLookInfo" = info box + crosshair dot + outline. The feed stays in `HorizonItemFeed.client.lua` (+/- test buttons). Link: the feed has a BindableEvent `SetFeedSide` (arg = box width in 896x414 design units, or nil = back to centre); the look script fires it from placeFeed() if the feed gui exists. Reference: done.png + `design/Horizon_LookAt_Info.html`.
  Frame "LookInfo" top-centre (8px; CanvasGroup was dropped: it clipped the brackets and shifted colours, fade is manual via lookAlpha), box rgb 16,21,19 @ 0.72, padding 6/7/20/20, NO min width: hugs the text. The Box has NO AutomaticSize: its size is computed in sizeLookBox() from TextService text widths (AutomaticSize caused corner glitches on the chest box), 4 yellow corner brackets ON the box corners (user went back to this): two bars per corner, children of the Box itself (same transform as the background, so they cannot drift), length 10, thickness 2, 1 unit outside the box edge (LOOK.CornerOut) = the user's reference pic (IMG_7849, 3x of 896x414, measured pixel by pixel). Box width = text advance + 40 rounded to nearest even, height 59 (2 lines) / 37 (1 line). Line 1 "Name:" yellow + health cream (20), line 2 (18) "Fuel: N" / "No Fuel" both CREAM (pic). Refining strip 148 wide (ARK ratio: 0.78x line-1 text width, user "exact length as ark"), centred under the box, 20 tall, 4 under the box, bg panel @ 0.8, fill teal rgb 78,140,134 inset 1 (user: half the old 2, same on all 4 sides; pixel-snapped "Track" frame), fill sized by Scale inside the Track so it moves smoothly at device-pixel precision (whole-point offsets looked steppy), ARK restart: at 0 the whole strip vanishes for 0.13s (LOOK.RestartBlink, measured from the user's ARK clip) then reappears instantly empty with the new time (also when an UpdateLookInfo jumps the time up), time shown with floor like ARK (0:00 in the last second), strip snaps instantly (no 0.15s fade) when the box opens from hidden or switches to a different object name (old forge bar ghosted over the campfire box), "Refining... (0:12)" white size 12, no letter spacing, NO outline (user). lookGroup has an explicit size (no AutomaticSize/UIListLayout anywhere in the box). PIXEL SNAPPED: LookInfo is parented to the ScreenGui (not the UIScale stage); layoutLook() computes box, corners (thickness round(2*sc), length round(10*sc), out floor(t/2)), strip and fill in whole screen pixels so all 4 corners are identical; only the text sits in Content/strip holders with a UIScale = stage scale. Fractional UIScale made corners differ per side.
- Fades: in 0.08s, out 0.11s, LOOK_DELAY 0, checks every frame (user: "way faster"), out 0.2s, strip 0.15s. Feed: when the box shows, the feed column slides to box right edge + 14 (measured from the box AbsoluteSize, re-measured when it changes) and lines anchor left; slides back to centre when hidden (0.25s Quad Out). Feed CONFIG unchanged.
- API (no comments allowed): BindableEvents in PlayerGui.HorizonLookInfo: `ShowLookInfo:Fire(data)`, `UpdateLookInfo:Fire(data)`, `HideLookInfo:Fire()`;
  data = { Name, Health, MaxHealth, Fuel (nil = no fuel line), IsRefining, RefineTimeLeft, RefineTotalTime }. The strip counts down locally from the last update.
- Detection (user asked): white centre dot (own ScreenGui "HorizonCrosshair", 5px), raycast from screen centre every 0.1s (range LOOK_RANGE 14 studs, own character excluded); if the hit part or any ancestor is named in LOOK_TARGETS (Refining Forge, Small Storage, Large Storage, Campfire) the box shows. Data comes from attributes on that object (Health, MaxHealth, Fuel, IsRefining, RefineTimeLeft, RefineTotalTime) or LOOK_TARGETS defaults. Default Refining Forge = refining with a looping 12s test timer (strip shows) unless it has an IsRefining attribute.
- Look-at OUTLINE (ARK-like, same script): reused Highlight "HorizonLookOutline" (core line) + 2 reused glow Highlights "HorizonLookGlow1/2" in workspace, all FillTransparency 1, DepthMode Occluded.
  Glow (user: ARK's is thick and glowing, ours looked thin/instant): the glow Highlights adorn invisible shells ("HorizonGlowShell", part clones at Transparency 0.99, CanQuery/CanCollide/CanTouch off, children stripped except meshes) grown by 1 and 2 screen points (re-sized when distance changes >10%), glow transparencies 0.35 / 0.7 = soft thick band. Max 80 parts, else core line only.
  Two NumberValues drive it: outlinePower (fade in/out) and outlineBright (1 = bright glow, 0 = dimmed: glow gone, core at 0.4). Own = green #7FD36B, not own = yellow #E9B949 (OUTLINE table).
  Timings measured from the user's ARK clip: fades in 0.2s (Sine Out), holds 1.3s at full (dim starts 1.5s after looking, user), dims to 0.4 over 2s (Sine InOut; user: dimmed line = 60% of full), stays faint while looking; look away = fade to 1 over 0.15s then Adornee nil; new target = restart. A token cancels old tweens/delays.
  Functions: `SetLookOutline(model, isOwn)` (called right after ShowLookInfo in the detection loop), `ClearLookOutline()` (right after HideLookInfo).
  Placeholders (no comments allowed, so listed here): `GetLookTargetModel(target)` returns the detected object as-is (TODO: real model lookup, user will connect it to the interaction prompt);
  `IsOwnTarget(target)` = attribute IsOwn if set, else LOOK_TARGETS entry Own ~= false (TODO: real owner/tribe check). Test: user renamed a part to "Rock" = yellow (LOOK_TARGETS Rock, Own = false, shows "Rock: 1500/1500"); every other target = green.
- `SHOW_LOOK_TEST` now false (user only wants the +/- test buttons); it had 5 test buttons (Refining 12s loop / Lit / No Fuel / Chest / Hide) next to the feed test buttons (toggle, not Studio-only, because the user tests in an in-game runner).

## Wooden sign (UI only, separate LocalScript)
- `roblox/HorizonSignUI.client.lua` (+ txt), ScreenGui "HorizonSignUI". Built from the user's mockup (IMG_7876 = 2x of 896x414, measured): box 420x176 radius 13, padding 18, title "Write on sign" 24,
  input 384x44 at y 62 (white @0.93 + 1px white stroke @0.82, radius 9, text 19, max 60 chars, single line), "n / 60" counter 14 @0.45, Cancel (white @0.91) + Save (yellow, dark text) 105x40 at y 118, radius 8.
  Scaled with UIScale = min(screen/896x414) * CONFIG.MenuScale 0.7 (user: 30% smaller), centred. Input frame is 382x42 at (19,63) so its outside stroke lands on the mockup 384x44. Text box is NOT auto-focused (user: only when tapped). Same as the inventory (user: "same everything"): panel 0.32, dim rgb 12,11,6 @0.16, blur 12, freeze (WalkSpeed/JumpPower/JumpHeight 0, restored on close: the user's SLVM runner blocks require, so no PlayerModule) + camera Scriptable, touch controls hidden, mouse unlocked, open = fade + 0.985->1 grow, close = text fade + shrink 0.96, same timings and lock.
- Hooks (no comments allowed): `SignHooks.OpenSign(signId)`, `SignHooks.SaveSign(signId, text)` (empty). BindableEvents in PlayerGui.HorizonSignUI: `OpenSign:Fire(signId)`, `CloseSign:Fire()`. The text box ALWAYS opens empty (user), no current-text argument.
  Save button or Enter = SaveSign + close; Cancel closes; tapping the dim does nothing. Server must filter the text (TextService) before showing it on the sign.
- `SHOW_TEST_BUTTONS = true`: "Sign" test button on the left opens it (empty). It lives in its own ScreenGui "HorizonSignTest" (DeviceSafeInsets) because the sign gui ignores insets for the full-screen dim.

## Storage / chests (UI only, separate LocalScript)
- `roblox/HorizonStorageUI.client.lua` (LocalScript, StarterPlayerScripts) + `roblox/ChestModule.module.lua` (ModuleScript named `ChestModule` INSIDE it).
  Built from a copy of the inventory script: inventory panel unchanged, crafting removed, right panel = storage (same width as the inventory panel, like the user's mockup).
  NO hotbar in this script (user: only inventory + chest). Own demo backpack (no server yet). Small = 18 slots, Large = 36 (scrolls, vertical edge fade in a CanvasGroup like the build tiles).
- Storage panel: title "Small Storage"/"Large Storage", X same as the forge X (1,-54,0,12), "Storage" label left and "used / size" right above the grid (like the forge, (1,-21,0,63) T32; the take-it hint was removed), grid, Take all and Store all both yellow (same style). Both ask "Take/Store everything?" in a confirm box first (darker rgb 10,13,12 @ 0.05, 25% bigger than the panels scale, NO outline ever; Cancel + yellow button). Moving everything is instant (no flying animation). Take/Store all = backpack only.
- Mobile: tap = pick, tap a slot = move there, double tap (0.35s) = move whole stack to the other side, hold = amount bar, drag works. Vertical swipe on a chest item scrolls instead of dragging.
- PC: same Minecraft controls as the inventory on both sides; Shift+click moves the whole stack to the other side (ChestModule.attachPC uses api.list(area) and api.quickMove).
- Same freeze, dim, blur and open/close animation as the inventory. `SHOW_TEST_BUTTONS = true` shows a Frame "TestButtons" (Small / Large) on the left to open them.

## Fish Trap (UI only, separate LocalScript)
- `roblox/HorizonFishTrapUI.client.lua` (+ txt) with ModuleScript `FishTrapModule` INSIDE it (`roblox/FishTrapModule.module.lua` = ForgeModule copy; buildPanels makes the trap panel). Built from the forge script.
  Right panel: "Fish Trap" title (clone of "Inventory", 42), "Items" label (20,63), "used / 12" at (1,-21,0,63) T32 and X at (1,-54,0,12) like chest/forge (user), 12 slots (6x2, same size/gap, grid y 92),
  help line (forge help spot (0.5,0,0,477) T28 @0.4): ALWAYS "Catches fish over time while it sits in water." (user: one fixed line, no water/full states; no InWater in SetFishTrapState),
  one full-width yellow "Take all" (confirm box like chest). NO "Catching" label (user said ignore it). Backpack hint "Tap/Click a fish to take it".
- Take-only: tap a trap slot = whole stack to backpack; hold = amount pick then tap a backpack slot; drag trap -> backpack works. Nothing can go INTO the trap (moveTo to "st" refused, quickMove from bp refused, drag hover ignores trap slots, PC cursor lookup excludes trap slots, dim-drop of a trap pick just cancels). Backpack still moves within itself.
- Item `raw_fish` "Raw Fish" with Image "" (shows the name until the user adds an icon ID).
- Hooks (no comments allowed): `FishTrapHooks.OpenTrap(trapId)`, `TakeFish(slot, amount)`, `TakeAll()`. BindableEvents in PlayerGui.HorizonFishTrapUI: `OpenFishTrap:Fire(trapId)`, `CloseFishTrap:Fire()`, `SetFishTrapState:Fire({ Items = {[slot]={id,n}} })`.
- `SHOW_TEST_BUTTONS = true`: one "Fish Trap" button on the left, opens it with 1 Raw Fish.

## Preserving Box (UI only, separate LocalScript)
- `roblox/HorizonPreservingBoxUI.client.lua` (+ txt, zips/PreservingBox.zip) with ModuleScript `PreservingBoxModule` INSIDE it. Copy of the fish trap (same layout: title clone 42, "Items" label, "used / 16" + X like chest, full-width Take all + confirm, fixed help line "Food inside stays fresh much longer.", drag-out drop, no pill) with 16 slots (6/6/4).
- TWO-WAY (user: "put anything in + take"): chest/forge controls (tap pick, tap slot place, double tap whole stack across, hold amount, drag, PC Minecraft + Shift+click). Any item can go in. Backpack hint "Tap/Click an item to put it in". Full box toast "Box is full".
- Hooks (no comments allowed): `PreservingBoxHooks.OpenBox(boxId)`, `MoveToBox(slot, amount)`, `TakeFromBox(slot, amount)`, `TakeAll()`. BindableEvents in PlayerGui.HorizonPreservingBoxUI: `OpenPreservingBox:Fire(boxId)`, `ClosePreservingBox:Fire()`, `SetPreservingBoxState:Fire({ Items = {[slot]={id,n}} })`.
- `SHOW_TEST_BUTTONS = true`: one "Preserving Box" button, opens with 1 Raw Fish.
- Zips the user wants: one folder per LocalScript containing `<LocalScript>.txt` + `<Module>.txt`, NO readme/helper files, .txt not .lua.

## Compost Bin (UI only, separate LocalScript)
- `roblox/HorizonCompostBinUI.client.lua` (+ txt, zips/CompostBin.zip) with ModuleScript `CompostBinModule` INSIDE it. Copy of the preserving box (two-way chest controls, 16 slots, same layout) titled "Compost Bin", help "Put spoiled food and leaves in. It slowly turns into fertilizer."
- Only compostables go in (user): CONFIG.Compostable = { leaves, spoiled_food }; anything else is refused with toast "Can't compost this" (moveTo incl. swaps, quickMove, drag hover, PC cursor via the module's new `api.canPlace(area, id)` check in pc.press). Anything can be taken out.
- Bottom button "Take fertilizer" (full width): yellow when the bin holds `fertilizer`, grey (white @0.92, text @0.5, inactive) when not. Tap = INSTANT (no confirm, user) move of all fertilizer stacks to the backpack (rest stays if full).
- New items with empty images: `spoiled_food` "Spoiled Food", `fertilizer` "Fertilizer". Backpack hint "Tap/Click leaves or spoiled food to put it in". Full bin toast "Bin is full".
- Hooks (no comments allowed): `CompostBinHooks.OpenBin(binId)`, `MoveToBin(slot, amount)`, `TakeFromBin(slot, amount)`, `TakeFertilizer()`. BindableEvents in PlayerGui.HorizonCompostBinUI: `OpenCompostBin:Fire(binId)`, `CloseCompostBin:Fire()`, `SetCompostBinState:Fire({ Items = {[slot]={id,n}} })`.
- `SHOW_TEST_BUTTONS = true`: "Compost Bin" button opens it with 5 spoiled food, 12 leaves, 2 fertilizer.

## Time + temperature HUD (UI only, one LocalScript)
- `roblox/HorizonClockHUD.client.lua` (+ txt), ScreenGui "HorizonClockHUD" (DeviceSafeInsets, 896x414 stage like the feed). Top-right corner of the safe area, no box (user: "always on top right"; was 58 in, which on the iPhone 11 safe area looked far from the corner).
  HZT#1 applied + "a bit bigger" (user), then HZT#2 (whole clock 1 down, temp line 1 down, Normal icon 35 and 1 lower): Right 5, Top 6, Line2Top 34, TimeSize 24, TempSize 19, TextToIcon 17, TimeIconDrop 1, TempIconDrop 3, icons Sun/Moon/Hot 42, Cold 35, Normal 35 (user tuned time icon 36->39, temp icon ->38, then +bigger). Warning message: MessageTop 3 (user moved it up), MessageLineGap -3 (body at ts(26)-3, user tuned 32). Line 1 = "7:20 PM" (Lighting.ClockTime, 12h, no leading zero) cream + Sun (6:00-17:59) / Moon icon; line 2 "18°C" cream + icon centred under the time icon: Cold (<= COLD_MAX 10), Normal, Hot (>= HOT_MIN 28). Icon centres = text centre (ascent 1.042, cap 0.661). Preview: design/clock_bigger.png.
  Time/temp lines have NO outline and NO text shadow (user). Shadow = option B2 (user picked from previews design/clock_shadow_options*.png): one soft radial haze per line ("TimeHaze"/"TempHaze") centred on the line's ink (text left edge -> icon visible right edge, icon ink = 0.55 x size, text ink = 0.72 x em), HazePadX 15 each side, height = max ink x 1.9 + 2 x 7.5, no drop. Haze image = design/clock_icons/Haze.png = rbxassetid://124518107594960 (own radial: alpha 1 -> 0.5 at 55% -> 0), black, ImageTransparency 0.88 (user: 50% less than the 0.24-peak preview). Old 0.85/0.94 text-only hazes were rejected (too obvious / invisible in daytime).
  Warning: <= FREEZE_WARN 0 blue #8EC9EA + Cold glow 0.1 behind, >= HEAT_WARN 35 orange #F2925A + Hot glow (0.25 Quad Out). Icons do NOT grow in warnings (user removed the 1.15 scale).
  Message: top centre (MessageTop), title 26 + line 17 white (body top = ts(26) + MessageLineGap). NO outline now. Title = UIGradient (Rotation 90, top colour to 15%, bottom colour from 80%, TextColor3 white): Freezing white -> blue #8EC9EA, Overheating yellow #FFD66B -> orange-red #EE7B4F (user: H2 'a bit redder'). Both lines get a soft UIShadow (Text mode, black, drop 1, blur 3, transparency 0.55 at full fade). Previews: design/freezing_*.png, overheating_*.png. Drops in from -16 (Quint Out 0.4, fade in) when entering a warning and STAYS until back to normal (user), then lifts to -8 + fades (Quad In 0.2). Switching Freezing <-> Overheating replaces it at once.
  ICON PNGs: the user's uploads had black RGB under transparent pixels = dark rims when Roblox downsamples. Fixed copies (alpha-bled, 512px) in `design/clock_icons/` (Sun, Moon, Cold, Normal, Hot, ColdGlow, HotGlow); re-uploaded, new IDs are in the script. Any future icon PNG: never leave black under transparent pixels.
- ClipToDeviceSafeArea = false on the clock ScreenGui (user: on iPhone 11/notch phones the time/temp haze was cut at the safe-area edge).
- Tuner REMOVED from the clock script (user: "remove tuner keep the buttons only"); old version with runTuner is in git history. Clock still uses a "Clock" frame and WarningMessage/Slide frames.
- Updates every 0.5s via self-rescheduling task.delay; only changes text/images when the value changes. GetTemperature() placeholder (TODO server) returns testTemperature (18). SHOW_TEST_BUTTONS: buttons Normal (21), Hot (41), Cold (-6), Day / Night (toggles Lighting.ClockTime 11:05 AM <-> 3:40 AM).

## Fishing spin minigame (CURRENT fishing UI; replaces the catch-bar one below)
- ONE LocalScript `roblox/HorizonFishing.client.lua` (+ txt), NO module (user was angry about a needless module: only split into modules when a script nears the 200k coloured-text limit). "Cast" test button (SHOW_TEST_BUTTONS; tapping again cancels). Reference: the user's Horizon_Fishing_Spin.html (896x414), centred on screen centre (crosshair), ScreenGui "HorizonFishing" IgnoreGuiInset, UIScale min(screen/896x414).
- API (BindableEvents in PlayerGui.HorizonFishing): `StartWaiting:Fire()`, `Bite:Fire()`, `Cancel:Fire()`, `SetCatch:Fire(name, iconId)`, result = `FishingResult` event (true caught / false lost). Internally the same FishingUI table. WAIT_TIME 4 (TODO server decides the bite; StartWaiting auto-bites after it). One game at a time; Cancel cleans everything.
- DELAYED TWEENS: never Play a tween with DelayTime on a property another tween is animating (Roblox cancels the running one at Play, which made ripples/"!"/bar invisible or broken). tween(..., delay) now creates+plays the tween only when the delay is over (later()), returning a cancellable handle. (Error label removed after the user confirmed it works; the Cast button is still built first, outside main().)
- SMOOTHNESS (user: "feels 10-20 fps"): the user's SLVM runner interprets Lua slowly, so NOTHING is animated per frame in Lua anymore. Every animation is a TweenService tween (engine-side, full fps): ripples, shocks, burst, red flash, !/?, bar, fades. Needle = child of a "Spinner" frame spun by one repeating linear Rotation tween (restarted from the current angle when speed changes; hit test reads Spinner.Rotation % 360). Bar drain = linear Size tween; the logical value is computed from time (P0 - drain*(now-T0)) on press, and a delayed check ends the game when it hits 0. Zone grows by revealing its segments with staggered delays (centre first, cubic-out timing). No RenderStepped/Heartbeat in this script.
- Drawing: full circles = round Frame + UIStroke (diameter 2r - thickness so the line is centred on r). Zone arc = rotated segment frames every 1.5 deg (drawArc), no ring image needed. Needle = 3x20 round frame at r 43. ALL moving/fractional positions and sizes use SCALE via P(x,y) (UDim offsets are integers: integer rounding made the zone jagged and ripples steppy). NO needle trail (user removed it). Waiting ripples (user): every 1.4s, 4 -> 54 over 4s (2x slower, slightly bigger).
- Timings follow the user's prompt (ripples now 1.4s / 4->54 over 4s Quad Out; bite burst/echo/ring land; "!"/"?" use SHRINK+FADE (user chose; Roblox can't squeeze text sideways); needle fades in already spinning at 0.72; input from 0.94). Speed 150 +42/hit, zone 50 -6 (min 24) placed 130-280 ahead, bar 240x8 at +65, starts 25%, drains 7%/s, hit +25 miss -25 (0.2s cubic out visual), win shock 46->110, icon 40x23 + name (20 yellow), hold 2s, fade 0.35; lost = fade 0.35 then "The fish got away" using an exact copy of the user's LOBBY notification script (ScreenGui "HorizonFishingNotification", 1280x720 canvas + their layout() math, PatrickHand 45 white, UIStroke black 1.5 @0.6, drop-in from -28 over 0.4 Quint Out, lift-out to -14 over 0.2 Quad In) but held 3.4s instead of 2.4s (user: "a little longer").
- PERFECT SPOT (user spec): white 7 deg mark in the middle of the zone (same radius/thickness, ZIndex above yellow, grows in with the zone, gone with it). CONFIG.PerfectChance 0.10, only on zones before hits 1-3 (S.Hits < 3), max once per catch (S.PerfectUsed). Perfect hit = needle within 3.5 + 1 deg of the zone middle: +40% (PerfectGain) and an extra white shock 46 -> 84 over 0.46s, thickness 4 -> 0.5, on top of the normal yellow one.
- Caught fires PlayerGui.HorizonItemFeed.ItemFeedAdd(name, 1) if present (TODO confirm with server). Input = M1 / touch, gameProcessed ignored.

## Fishing minigame (UI only, separate LocalScript, no module)
- `roblox/HorizonFishingUI.client.lua` (+ txt, zips/Fishing.zip). Fisch-inspired. Panel 420x104 (896x414 design units, UIScale like the feed), bottom-centre 104 above the screen bottom (clear of the hotbar), panel 0.32 radius 13.
  Status line (16 @0.4 "Keep the fish in the bar" -> "Caught!" yellow / "It got away..." coral), row: left arrow button (44, white @0.91, chevron from 2 frames) + track (white @0.93, radius 9) + right arrow, progress bar under it (8 tall, fill yellow while inside, coral while outside).
  Catch bar = yellow @0.45 + stroke when fish inside, @0.7 when outside. Fish = CONFIG.FishIcon image (empty = cream dot marker), always on top, tilts with its speed.
- Tuning (simulated: idle player ~2% win, quick player ~98%, slow ~44%): StartProgress 0.25, FillRate 0.27/s, DrainRate 0.3/s, BarWidth 0.28, BarSpeed 1.2 track/s, BarAccel 12, FishSpeed 0.6, darts 1.6 (25% chance x difficulty), turns every 0.35-1.3s. Difficulty option scales fish speed/darts/turns.
- Controls: hold arrow buttons (touch/mouse, finger can slide between them), PC A/D or Left/Right (ContextActionService sinks them so the character/camera don't move).
- API (no comments allowed): BindableEvents in PlayerGui.HorizonFishingUI: `StartFishing:Fire({ Difficulty = 1 })`, `StopFishing:Fire()`, `FishingEnded` (fires true = caught / false = escaped). Hooks: `FishingHooks.StartFishing(options)`, `FishCaught()`, `FishEscaped()`.
- `SHOW_TEST_BUTTONS = true`: "Fish" button (own safe-area ScreenGui "HorizonFishingTest").

## Refining Forge (UI only, separate LocalScript)
- `roblox/HorizonForgeUI.client.lua` (+ txt): copy of the chest script; needs `ForgeModule` inside it (roblox/ForgeModule.module.lua: ChestModule code + confirm box, freezer, menu fader, slot bars and itemIcon moved in, because the forge LocalScript hit the 200k coloured-text limit; keep the forge script under ~47k raw). User wants every module named differently per script. No hotbar.
  Right panel = forge (same size as the inventory panel): "Refining Forge" title (same style as "Inventory"), yellow "Refining... (0:16)" status only while burning,
  "used / 16", X; 16 backpack-style slots (6 per row) under the header; help text above the buttons; Fire button (No fuel grey / Light fire / Put out fire) + Take all (confirm box like the chest).
- Controls = same as the chest (user): tap = pick, tap a slot = place, double tap = whole stack to the other side, hold = amount pick, drag, PC Minecraft + Shift+click.
- Title is a Clone() of the inventory's "Inventory" label (exact same look). Forge panel X position is snapped to whole pixels. X = crafting X spot (1,-59,0,17);
  "used / 16" sits right-aligned above the slots (y 63); slots start at y 92.
  Full backpack/forge = nothing moves + toast "Backpack is full"/"Forge is full". Backpack hint "Tap ore or fuel to put it in". Tab or X closes.
- Hooks (no comments allowed): `ForgeHooks.OpenForge(forgeId)`, `MoveToForge(slot, amount)`, `TakeFromForge(slot, amount)`, `TakeAll()`, `LightFire()`, `PutOutFire()` (all empty);
  BindableEvents in PlayerGui.HorizonForgeUI: `OpenForge:Fire(forgeId)`, `CloseForge:Fire()` (walking away), `SetForgeState:Fire({ Items = {[slot]={id,n}}, HasFuel, Burning, TimeLeft })`.
- ForgeTuner was removed again (user).   Applied HZT#2: Close (1,-54,0,12) 41x41; ForgeTitle TextSize 42; count (1,-21,0,63) T32; help text (0.5,0,0,477) T28. Status "Refining..." = label "RefiningStatus", centred horizontally at y 389, TextSize 40 (user HZT). Forge has 18 slots (user). When the timer hits 0 it plays rbxassetid://100545760361878 (only if the forge UI is open); NO fade on second changes (user hated it). The status label fades in/out (0.35s) when burning starts/stops. On restart the shown time counts up smoothly (0.4s) to the new value. Size limit: the editor ratio can reach ~4.15x, so keep the forge LocalScript under ~42k raw. Panel construction (equipment, backpack slots, forge panel) now lives in ForgeModule:buildPanels(d). "Items" label = clone of the Backpack label at (20,63).
- Test mode (`SHOW_TEST_BUTTONS = true`): "Forge" button opens it with demo items; planks count as fuel; Light fire runs a fake 16s countdown display.

## Decisions the user made (keep these)
**Colours and font**
- **Accent is yellow** `#E9B949` (RGB 233,185,73). No teal or second accent colour, and no black/white-only theme. The user rejected both.
- **Font is Patrick Hand** (`Enum.Font.PatrickHand`), used for all text.
- **Text sizes are written as the HTML px sizes** and multiplied by `CONFIG.FontScale = 1.354` in the `text()`/`textButton()` helpers.
  Roblox TextSize is the font's line height; Patrick Hand's line height is 1.354 em, so without this all text came out ~26% too small.
- **Equipment slots** use a dashed outline (built from small Frames) and icons from `design/equipment_icons/*.png`
  once the user uploads them and fills `CONFIG.EquipmentIcons`. The PNGs are solid cream #EDE8DC (512px, transparent
  background); the script sets ImageTransparency 0.7 so they look grey like the HTML. Don't bake grey into the PNGs.
  Worn armour (user, Armor_Durability_Reference IMG_8121): equipped slot looks like an empty slot (same border/background, no glow, no outline change); armour picture full colour, name tweens to TextTransparency 0 (0.45 empty). Vertical durability bar "ArmorDurability" inside on the left: 3 wide, 6 from left, 8 from top, 33 tall (ends above the slot name so it never touches the text), black @0.55 track, rounded, fill grows from the bottom = d/max, ALWAYS shown when equipped (also at 100%), cream > 30%, yellow <= 30%, red #C4553F <= 10%; none when empty. d <= 0 breaks it (SetDurability("eq", slotName, value)). Hide armour items in ITEMS; test armour bp10-14 (100/75/45/25/8).
- **Item icons:** the coloured rbxassetid pictures are final. The HTML's white line icons were placeholders only.
  Only recipe tiles fade (ImageTransparency 0.55) when an item can't be crafted. Map/Compass show their name until they have art.

**Layout**
- **Panels:** dark semi-transparent, RGB 16,21,19, warm off-white text RGB 237,232,220. The user chose **darker than the HTML**
  for the bright game world: `PanelTransparency = 0.15`, menu dim `DimTransparency = 0.45` (HTML was 0.32 / 0.42 black).
  Two panels side by side: Inventory (464×560) and Crafting (640×560), with a 20px gap.
- **Design screen is 1280×720**, matching the HTML. Everything scales from it so proportions match the preview.
  The menu sits between Roblox's top-left buttons (GuiInset) and the hotbar. It must not be huge.
- **Hotbar:** 7 slots (K.HOTBAR_COUNT), keys 1–7. The 7 slots alone are centred (K.HOTBAR_W excludes the bag); the bag button hangs just to the right (overPanels includes it). It **stays visible when the menu is open**.
- **Inventory button** sits **right next to the last hotbar slot** (backpack icon, "TAB" hint on PC). No separate
  bottom-left button. Tab toggles on PC.

**Menu behaviour**
- **While open:** background blur (BlurEffect) and dim. The mouse is unlocked (Modal button) and mobile touch controls are hidden.
- **Animations are fast and snappy:** the menu opens in about 0.16s with the panels snapping in from the sides and a Back overshoot,
  and closes in about 0.1s. Selected items, tabs and slots do quick bounces.
- **Text must stay sharp.** Don't wrap the menu in CanvasGroups; they made the text blurry on mobile.

**Crafting progress** (based on the old `CraftingProgress` in the old script)
- **Look:** top-right of the screen, no background box. White "Crafting <Item>" text on the left, "x<count>" on the right,
  and a thin 4px **yellow** bar underneath. **No seconds timer** under the bar.
- **Per-item bar:** the bar fills once per item. When one finishes the count drops (100x → 99x) with a small pop,
  and the bar slides back to empty very fast and smoothly (not an instant reset).
- **Finish:** when the batch is done it plays the old sound `rbxassetid://100545760361878`, holds about 0.65s, then slides out to the right.
- **Always on screen** while crafting, whether the menu is open or closed.
- **Rejected versions:** a box widget, a top-centre pill, ARK-style slot tiles, and a ring/card version.

**Crafting rules** (ARK-like)
- **Craft only:** Craft adds 1; clicking it again stacks the same item. The All button was removed (user decision).
- **Materials** are taken when each item **starts**, not when it's queued.
- **Clear queue** clears everything except the item currently being crafted.
- **Queue limit:** up to 8 different entries.

**Recipes** (from the overview doc and the old script)
- **Stone Pickaxe:** 4 Planks, 4 Stone, 2 Rope
- **Stone Axe:** 3 Planks, 4 Stone, 2 Rope
- **Stone Spear:** 3 Planks, 1 Stone, 1 Rope
- **Wooden Club:** 3 Planks, 1 Rope
- **Stone Sword:** 3 Planks, 5 Stone, 2 Rope
- **Torch:** 1 Plank, 4 Leaves, 1 Rope
- **Wooden Shield:** 6 Planks, 2 Rope, 1 Hide
- **Map:** 2 Hide, 2 Fiber
- **Compass:** 3 Scrap, 1 Plastic
- **Rope:** 3 Leaves
- **Nails:** 1 Scrap
- **No recipe yet:** Bow, Stone Arrows, Building Hammer, Clean Water Cup. Ask the user before inventing recipes.

**Placeholders still to replace**
- **Craft times** (`CRAFT_TIME` in the script) were made up and need real values.
- **Item images** for Map and Compass don't exist yet, so those items show their name instead.

## Reference image pass (latest)
The user's target is her reference screenshot (older design iteration), "just like the reference":
- "Ready" is cream (not yellow), category line is just "Tools" (no craft time), short HTML descriptions,
  held item name stays visible above the hotbar while the menu is open (28 design px gap menu to hotbar).
- Dim behind menu: `DimColor` rgb(12,11,6) at `DimTransparency` 0.16; panels 0.32; hotbar and bag button `HotbarTransparency` 0.15.
- Selected outlines are drawn INSIDE slots/tiles (inset ring frame), rows/labels use the reference's taller line boxes
  (equipment y 94, backpack grid y 202, material rows 52 tall, pitch 60).
- Hotbar itself is screen-centred; the bag button hangs to its right.
- **Menu is wider on wide screens:** `applyStretch(k)` widens both panels (k up to `MaxWidthStretch` 1.2) so the menu
  approaches `MenuWidthFraction` of the screen width. Vertical placement is unchanged apart from the gap for the item name.
  Panel children are laid out with scale-relative UDim2s so they follow the panel width.

## PC controls (Minecraft-style, mouse) - code lives in the Motion module (`Motion:attachPC(api)`)
- Only one ModuleScript inside the LocalScript: InventoryModule (formerly Motion). PC code is in Motion (user did not want a 3rd module).
- Menu open, mouse: left click item = it sticks to the cursor; left click slot = place/stack/swap; right click item = half; right click slot while holding = place 1.
  Holding + drag across empty/same slots: left = split evenly, right = 1 each. Click outside (dim) while holding: left = drop all, right = drop 1.
  Q on hovered slot = drop 1, Ctrl+Q = drop stack. Double-click = gather all of that item. Shift+click = equip/unequip armour ONLY.
- Backpack <-> hotbar stays DRAG ONLY on PC too (press and drag, like mobile). Cursor items never go into the hotbar by click.
- Closing the menu returns the cursor item to the inventory (or drops it if full). Touch/mobile behaviour is unchanged.

## CHECKPOINT: mobile controls finished
- The user approved the mobile inventory as finished. Saved state = git commit `5155fe0` on branch `claude/new-session-wjmhlh`
  (files: roblox/HorizonInventoryUI.client.lua + Motion and Tuner modules; the Tuner was removed later). Next: PC controls (mouse/keyboard), Minecraft-style.
- PC controls must NOT change how mobile works.

## Mobile inventory controls (Bedrock-style, client only)
- Data: `bp` (24 backpack slots), `hb` (8 hotbar slots), `worn` (armour by slot name). Each slot is nil or `{ id, n }`.
  `pick = { area = "bp"|"hb", i, n }` (n nil = whole stack). `hold` tracks a finger press. Crafting counts items across bp + hb.
- Menu open: tap = pick whole stack (yellow outline only; the user rejected the lift/shadow and the pop after a move); tap another slot = move / stack / swap; tap same = unpick.
  Hold 0.3s on a stack of 2+ = amount bar (auto counts up, slide sideways to adjust); release keeps the partial pick.
  Partial pick onto empty = new stack, onto same item = add, onto different item = cancelled.
  Tap the dim background = drop the pick (no message). Armour: tap slot with a wearable picked (ITEMS[id].Wear == slot name) = equip; tap worn slot = unequip.
- Menu closed: tap hotbar = select; hold hotbar 0.15s + 0.45s coral bar = throw whole stack.
- Settings at top of script: HOLD_DELAY, HOLD_FILL, SLIDE_PX, SLIDE_MIN, SLIDE_MAX, THROW_DELAY, THROW_TIME, TAP_GUARD.
- **Server hook spots** (no comments allowed in the script, so they are listed here): `moveTo` (move / stack / swap / move part of a stack),
  `dropPicked` (drop), `throwHotbar` (throw), `tapEquip` (equip / unequip), crafting `removeItem` / `addItem`.
  The server must verify the player owns the items and spawn drops in the world.
- No armour items exist yet; equipping works as soon as an item has `Wear = "Helmet"` (etc.) in ITEMS.

## Hotbar rules while the menu is open (user decision)
- The selected hotbar slot ALWAYS shows its yellow outline (drawn just OUTSIDE the slot, so it doesn't look smaller).
- Tapping hotbar slots does nothing while the menu is open; keys 1-8 are ignored too. No hold-to-pick on the hotbar.
- Moving items between backpack and hotbar is DRAG ONLY (both ways). Tap-to-move works only inside the backpack.
- Held-item name above the hotbar shows for 2 seconds, a bit higher than before.

## Move animation + drag (Motion module)
- Every move flies the item picture to its new slot (FLY_TIME 0.18, Quint Out, starts at 1.12x). Data changes at once; the destination hides its icon/count (`ui.Hidden`) until landing, stacks keep the old count (`ui.FrozenCount`) until landing.
- NO landing pop and NO pop when crafting finishes (user removed them). The crafted slot keeps only the quick yellow outline flash.
- Swap = two flyers at once. Equip/unequip fly to/from the armour icon. Unequip with a full backpack shows the "Backpack is full" toast (toast UI lives in Motion as motion:toast). Drops never show a message.
- Menu open = character can't move or jump (PlayerModule controls Disable) and the camera is locked (CameraType Scriptable, old type restored on close), PC and mobile.
- New move while flying = old flyers snap (`motion:finishAll()`); closing the menu snaps everything and cancels a drag.
- Drag: move > DRAG_START_PX before the hold bar = drag. Ghost follows the finger (36px above on touch), hover target gets the yellow outline, drag OUTSIDE the panels and release = drop (restored after the user complained; overPanels() check), but NO "Release to drop" pill text anywhere (user hates it): inventory, chest, forge, fish trap (fish trap: only backpack items can be dropped). Release: slot = move (ghost drops in), matching armour = equip, anything else = ghost flies back.
- The drop is where the server must spawn the item (listed here instead of a code comment).

## Confirm dialogs (one design everywhere, user picture IMG_8069)
- One builder `buildConfirm(o)` (same code pasted into each module/script): card 460 wide, PanelColor opaque, radius 14, title 30 left, round X top right, sub + count row, item tiles 72, note, world thumb, Cancel + yellow button 204x52. Sizes are design px; TextSize = px * 1.354.
- Stations (Forge, Campfire, FishTrap, PreservingBox, Storage): `motion:confirm(d)` in the module, `confirm.ask(area, count, slotsOf(area), sizeOf(area))`. "Take everything" / "Goes to your backpack" / Take all; Storage store = "Store everything" / "Goes into storage" / note "Your hotbar and armor stay with you." / Store all. Card UIScale = panels scale * 1.25. CompostBin and LootBag take-all stay instant. No building Destroy confirm (user).
- Inventory Clear queue now asks first (`motion.clearBox`, `motion:askClear`): "Clear queue" / "Crafting" / tiles of what gets cleared / "Materials go back to your backpack." / Clear. Closing the menu hides it.
- Settings (mobile + PC) and lobby: icons removed (user). Texts: lobby "Your world is saved. You can come back any time." Cancel/Leave; reset "All mobile buttons go back to where they started."; key binds "All keys go back to default."; save "You changed some settings." Discard/Save.
- Lobby delete world: "Delete world" + world thumb + name + "Everything in it is gone for good." + red "Hold to delete" (hold 1s fills the button, release early = drains back; a tap does nothing). Discord = single "Got it" button.

## Shared inventory host (user: "only 1 inventory work for all other ones")
- The Inventory script (HorizonInventoryUI + InventoryModule) is the ONLY backpack/hotbar/equipment/drag/drop/double tap/hold-split/PC cursor/confirm/toast/blur/freeze/open-close animation. Every station (Storage, Forge, Campfire, FishTrap, PreservingBox, CompostBin, DryingRack, LootBag, ArmorStand) is ONE small LocalScript with NO module: it builds only its own right-side panel and keeps its own state, Hooks, Open/Close/SetState BindableEvents and test buttons.
- Protocol: station fires `PlayerGui.HorizonInventoryUI.Station` (BindableEvent) with "open" def / "close" / "set" items,size / "take" slot / "takeId" id / "all" area / "ask" area / "toast" id,msg / "give" id,n. Host answers on def.Changed (station-owned BindableEvent): "items" arr / "moved" fromArea,fromIndex,toArea,toIndex,amount / "all" area,onlyId / "closed" / "picked" index. Items always cross as arrays `{ {i=slot,id=,n=,d=} }` (Bindables deep-copy tables and drop functions).
- def: Panel, Home, Size, Items, Changed, GridY (92), GridH, Hint ("Tap "/"Click " + Hint at 0.3 in the backpack header), Put (nil/"all", "none", {id=true}), Refuse, Full, Wear (per slot), TapTakes, Compact, NoDrop, DoubleTap, Buttons (station-built slot frames), IconSize, Picks, ItemDefs (merged into the inventory ITEMS).
- Host code: `Motion:station(d)` / `Motion:slotParts` / `Motion:info` / generic `Motion:attachPC` / `Motion:freezer` / `Motion:fader` in InventoryModule. Main stores the station as `motion.st` and `CONFIG.Station` (slotsOf/sizeOf run before `motion` exists, so they read CONFIG.Station). Station panel replaces the crafting panel (same 464 width as the inventory panel); the hotbar stays visible and usable at stations (new).
- Inventory main has 183 real top-level locals (real Roblox Luau refuses 200+, loop variables count too). Constants live in the table `K` (K.INV_W, K.HOLD_DELAY, ...). Never add top-level locals there. Keep it under ~70k raw.
- The per-station sections above still describe hooks, events, texts and test buttons correctly, but their "module INSIDE it" / own backpack / own controls parts are OUTDATED: those are host work now. Station modules (Chest/Forge/Campfire/FishTrap/PreservingBox/CompostBin/DryingRack/LootBag/ArmorStand) are deleted.
- Host extras: Wear stations hold 1 piece per slot (extra goes back to the backpack), double tap on backpack armor goes to its Wear slot and swaps; tapping an empty slot with Picks sends "picked"; GridRows (grid height = rows of slots, loot bag 4), ScrollBar (3px @0.6 when more than GridRows rows), BackpackFull (loot bag "Inventory full").
- Known differences vs the old stand-alone stations: hooks like TakeAll/TakeFertilizer/TakeJerky fire AFTER the move (on "all"); items can come from the hotbar (hook fromIndex is then a hotbar slot); LootBag full toast is the host toast, not the Notification module; DryingRack and LootBag still show the copy-pasted backpack hint "ore or fuel to put it in" (as their originals did).
- Test buttons: ONE "Test" button (host ScreenGui "HorizonTestMenu", left middle) opens "TestList" (UIGridLayout 140x36, 4 rows); every station parents its test buttons there with a LayoutOrder (Storage 1-2, Forge 3, Campfire 4, FishTrap 5, PreservingBox 6, CompostBin 7, DryingRack 8, LootBag 9-10, ArmorStand 11). Picking one closes the list.
- Publishing: the user's publisher = repo testaccfr12345-svg/roblox-test (Rojo, push to main = live publish to the game "egg"). LocalScripts go in src/client/<Name>.client.lua; the Inventory is src/client/HorizonInventoryUI/init.client.lua + InventoryModule.lua. Read that repo's CLAUDE.md.
- One-script packing (tools/pack) was tried and ABANDONED by the user (coloured text too long). Don't bring it back.

## Next steps
1. **Server side for the inventory — LATER.** The user said UI only for now (one client script). A first server version
   (shared items module, server-owned queue, RemoteEvents) exists in git history (commit 9ddf0dc) if wanted later.
   Look for `SERVER HOOK` in the script. The client must never grant items.
2. **Real equipment slots** (Helmet, Chest, Gloves, Legs, Boots) and drag-and-drop between the backpack and hotbar.
3. **Check this against the user's existing scripts in Roblox Studio** (`SurvivalInventoryUI`, `SurvivalCraftingUI`,
   RemoteEvent names) before wiring anything. The overview's "October 2026 recovery findings" list known mismatches.
4. **Then follow the build order from this session:** inventory server → gathering → crafting server →
   survival stats → saving per world → building → combat → NPCs → world.

## Working with the user
- PUBLISH RULE (user): after every publish to egg, end the message with ✅ (and say the version).
- **Menu open animation (user choice):** everything, text included, fades in together (0.2s) with a tiny grow (UIScale 0.985 -> 1). Roblox snaps text sizes while a UIScale animates, so keep the grow tiny; never delay the text fade.
- **NO ModuleScripts unless a LocalScript would pass the 200k coloured-text limit** (user: modules only exist because of that limit). Default = one LocalScript.
- **Script size limit:** the user pastes scripts into an in-game editor that colour-codes them; the coloured text must stay under Roblox's 200,000-char limit (about 2.7x the raw size). Keep each script under ~70,000 chars; split into ModuleScripts when it grows.
- **IMPORTANT: if anything in a request is unclear, ASK the user before doing it.** Don't guess.
- **NEVER remove or change a value the user tuned with the UI tuner (HZT lines) without asking first.** Later edits must keep them.
- **The UI tuner and the + crosshair were removed (user request).** The tuner is in git history (commit before its removal) if it is ever wanted again.
- **Tuner values for one repeated item apply to all of its kind** (one material row -> all rows, one recipe tile -> all tiles, one backpack slot -> all slots). Exception: armour/equipment slots are per-slot; never touch them unless asked.
- **NEVER put comments or prints in the user's scripts.** No `--` comments, no `print`/`warn`. Explain things in chat instead.
- **Short, direct messages.** They test on mobile (landscape phone) and send screenshots.
- **Screenshots come from an iPhone 11** (896x414 pt, notch): HUDs using DeviceSafeInsets sit further in from the edges there (side safe inset ~48pt), so they don't look tight to the corner. The user also tests on an iPhone 8+ (no notch, no side inset). Judge positions with that in mind.
- **Match the approved preview closely.** Don't restyle things they didn't ask about.
- **Keep their existing names, assets and structure** (see the overview's rules section).

## Icon PNG rules (user's rules, follow exactly)
0. NEVER upload an image to Roblox until you have SHOWN it clearly (preview: big, small, on dark + yellow) and the user has APPROVED it. Always, for every image.
   Previews: ALL the icons together in ONE picture, each with its NAME written above it, each shown ALONE in its real game colour on the dark background (no yellow boxes, no extra sizes/zooms/colours).
1. 512x512 PNG, transparent background. The icon is pure WHITE (255,255,255); Roblox tints it with ImageColor3.
   EVERY pixel is white, including transparent ones (RGB 255,255,255 alpha 0), else Roblox shows a dark fringe.
   Take only the alpha (shape) from the render and put it on a fully white image.
2. Draw as an SVG (24x24 viewBox like Lucide), render at 512 with Playwright (transparent background);
   or draw 8x (4096) and shrink with LANCZOS. Never draw small and scale up. Line icons: round caps/joins,
   stroke ~2-2.4 in the 24 viewBox. Centered, ~4% even margin, symmetric when the shape should be.
3. If the user sends a picture of the icon, MEASURE it (thickness, sizes, positions) and copy it. Don't redesign.
   If they send an icon image, cut the shape out and clean it (white, alpha only, centered, 512).
4. Before sending make a preview: big + real size (~32px), on dark and on yellow (233,185,73), tinted cream
   (237,232,220) and dark (27,26,20). Check blur, black edges, crooked parts, gaps, thickness.
   Send the PNG + preview; the user uploads it and sends the asset ID.
5. Colours: cream 237,232,220; yellow 233,185,73; dark 27,26,20. Icons on dark panels tinted cream, on yellow buttons dark.
Drop icon: design/drop_icon/drop.svg + drop.png (measured from the user's mock). Script: CONFIG.DropIcon = rbxassetid://131337628852406,
`Motion:dropTag(on)` shows icon + "Drop" above the drag ghost while h.world (dragging outside the UI), fades 0.12.
Motion layer (drag ghost, flyers, toasts, drop tag, pill) lives in its own ScreenGui "HorizonInventoryMotion" (ScreenInsets None, IgnoreGuiInset, DisplayOrder = inventory + 1) so it is not clipped at the notch/safe area.
Crafting strip edge fade no longer uses a CanvasGroup (it blurred the tile text): `Motion:edgeFadeItems(strips, isShown)` puts a horizontal "EdgeFade" UIGradient on each visible tile piece (skips objects that already have their own UIGradient, e.g. SelectFill) with the same 22% edge ramp. Same for the confirm item row (edgeFadeItems), the station grid (vertical, `Motion.paintEdgeFade(scroll, true, top, bottom, 0.18)`, repainted in S.edges and S.refresh) and the Build UI strip (own copy in drawEdges). No CanvasGroup fades left.

## Next session (user's list)
All UI on the list is done (Map removed by user). User (2026-12-05): leave the release to-dos (test buttons stay ON, missing item icons, placeholder fuel times, server logic) as they are.

## Raft (UI only, one LocalScript, no module)
- `roblox/HorizonRaftUI.client.lua` (+ txt). Picked by the user from design/raft_speed_icon.png option 3 + design/raft_options_v3.png button layout. Icons: design/raft_icons (speed_sail 86912827406005, forward 100314853617327 (Back = same id rotated 180), left 71235282484275, right 135037784123181, hop off = leave icon 129709589433795).
- Speed: ScreenGui "HorizonRaftUI" (IgnoreGuiInset, ScreenInsets None). Sail icon 17 + number (20, cream, light stroke) centred over a 140x4 bar (track dark @0.55, cream fill = speed/48, 0.15 Quad tween), bottom 8 above the inventory "HotbarGroup" (follows its AbsolutePosition/Size, scale = hotbar height/62). Fades out while the inventory's "HeldItemName" is showing so they never overlap. Speed and buttons fade in/out 0.15 Sine on enter/exit (buttons gui disabled after the fade out).
- Mobile buttons: own ScreenGui "HorizonRaftButtons" (DeviceSafeInsets), the user's MobileButtons style (dark @0.5, cream inner stroke @0.75, icon + label, press = 0.95 + bg 0.46). Hop off = Jump's exact spot/size (read from the native JumpButton before touch controls are hidden). Movement buttons 78 (x jumpSize/70, user: bigger): Back left of Hop off (gap 14), Forward straight above Back (gap 12), Left 24 from the safe-area left, Right next to it (gap 14). Any row that would overlap the hotbar + bag (HotbarGroup/OpenInventory bounds) is lifted so its bottom is 10 above the hotbar top; re-placed when the hotbar moves. While on the raft: GuiService.TouchControlsEnabled = false and HorizonMobileButtons disabled (restored on exit). PC: W/S/A/D + arrows, buttons hidden, speed shown.
- Hooks (no comments allowed): `RaftHooks.EnterRaft(raftId)`, `RaftHooks.SetInput(throttle, steer)` (-1/0/1 each, fires on change), `RaftHooks.HopOff()`. BindableEvents in PlayerGui.HorizonRaftUI: `EnterRaft:Fire(raftId)`, `ExitRaft:Fire()`, `SetRaftSpeed:Fire(speed)` (0-48). MaxSpeed 48.
- SHOW_TEST_BUTTONS: "Raft" in the Test list (LayoutOrder 12) toggles a test raft with fake speed (accel 16/s, brake 28/s, drift 6/s).

## Wall Torch (UI only, station LocalScript on the shared inventory host)
- `roblox/HorizonWallTorchUI.client.lua` (+ txt) = copy of the Campfire station (user: "like our style, like ark"). Title "Wall Torch", "Fuel" label, 6 slots, "used / 6", status "Burning... (m:ss)" (label BurningStatus), help "Put fuel in to keep it burning.", buttons Light torch / Put out / No fuel (0.5s cooldown) + Take all (confirm). Only fuel goes in: CONFIG.FuelItems = burn seconds per item: planks 120 (user: 2 min per plank; ARK wood is 6:40), leaves 30 + fiber 30 (PLACEHOLDER, ask the user). Test mode burns 1 item at a time from the first fuel slot (removes it, host "set"), status = time left on the current piece + all fuel inside; burns out at 0. Put out keeps the partly burnt piece, refuse toast "That's not fuel", full toast "Torch is full", backpack hint "Tap/Click fuel to put it in". No done sound.
- Hooks (no comments allowed): `TorchHooks.OpenTorch(torchId)`, `MoveToTorch(slot, amount)`, `TakeFromTorch(slot, amount)`, `TakeAll()`, `LightTorch()`, `PutOutTorch()`. BindableEvents in PlayerGui.HorizonWallTorchUI: `OpenWallTorch:Fire(id)`, `CloseWallTorch:Fire()`, `SetWallTorchState:Fire({ Items, HasFuel, Burning, TimeLeft })`.
- Test: "Wall Torch" in the Test list (LayoutOrder 13), starts with Planks 6 + Leaves 10 (= 17:00).

## Crop Plot (UI only, station LocalScript on the shared inventory host)
- `roblox/HorizonCropPlotUI.client.lua` (+ txt). Design: design/crop_style.png (user: our station style, ARK-like one inventory), 12 slots (6x2, GridH STATS_Y-8-92). SHORTER PANEL (user: too big, don't touch the inventory): the panel frame itself is transparent and a child "Background" (PANEL_H 470, panel colour 0.32, radius 14, ZIndex 0, Active) is the visible box; LAYOUT FOLLOWS THE GRID (user: no cut-off/fade): GridRows 2 + GridH 200 so the host sizes the grid to exactly 2 rows at any stretch; layout() (on the StationFade Size change + after open) puts stats at gridBottom+18 (icon 22, text 26, bar 4 at y 36), status +60 (T36), help bottom +74, buttons +16, background = buttons+72 (468 at k=1, ~498 at max stretch). design/crop_short.png, NO "Crops ready" (user): status only "Growing..." (yellow) / "Needs water" / "Needs fertilizer" (coral 244,164,124), hidden when there are no seeds. Water + Fertilizer side by side (thin bar under: black @0.55, cream > 30%, yellow <= 30%, red <= 10%). Help "Needs seeds, fertilizer and water." Buttons: Add water (0.5s cooldown; spends 1 cup_clean from the backpack via the host's new "spend" command, +50 water, toast "You need a Clean Water Cup" / "It's already full of water") + Take all (confirm).
- Only seeds + fertilizer go in (refuse "Only seeds and fertilizer"); crops appear in the slots. New items via ItemDefs: seeds, fertilizer, carrot (Image "" for now). Icons: design/crop_icons (water.png = rbxassetid://130702319262470, fertilizer.png = rbxassetid://79840989348951, uploaded by the upload workflow) -> CONFIG.Icons (empty = icon hidden, label moves left).
- Host: `Station:Fire("spend", id, n)` removes n of id from backpack/hotbar if there is enough and answers def.Changed "spent", id, ok (main d.spend uses countItem/removeItem).
- Hooks (no comments allowed): `CropHooks.OpenPlot(plotId)`, `MoveToPlot(slot, amount)`, `TakeFromPlot(slot, amount)`, `TakeAll()`, `AddWater()`. BindableEvents in PlayerGui.HorizonCropPlotUI: `OpenCropPlot:Fire(id)`, `CloseCropPlot:Fire()`, `SetCropPlotState:Fire({ Items, Water, Fertilizer })` (water 0-200, fertilizer 0-100).
- Test: "Crop Plot" in the Test list (LayoutOrder 14): Seeds 3 + Fertilizer 2, water 140; uses 1 water/s and 0.5 fertilizer/s while growing, eats a fertilizer item when <= 50 (+50), a Carrot every 20s.

## Image uploads (roblox-test repo)
- `.github/workflows/upload-assets.yml` uploads every PNG in `assets/upload/` (on push to main touching that folder, or workflow_dispatch) with the ROBLOX_API_KEY secret (key "game", owner user 7192261501 found via the api-keys introspect call; user added asset:read + asset:write). Tries assetType Image then Decal, polls the operation, prints "UPLOADED <name> (<type>) -> rbxassetid://<id>" in the run log. Only add PNGs there AFTER the user approved the picture (rule 0 above). Decal IDs don't work in ImageLabels; prefer the Image result.

## Player List (UI only, one LocalScript, no module)
- `roblox/HorizonPlayerList.client.lua` (+ txt). Designs: design/players_button.png, players_v2.png, players_kickhold_popup.png, players_kick_flow.png. Hides Roblox's own PlayerList (SetCoreGuiEnabled).
- Button: ScreenGui "HorizonPlayerList" (DeviceSafeInsets, no clip), pill "PlayersButton" next to the settings gear (reads PlayerGui.HorizonSettingsGear/HorizonPCSettingsGear.SettingsButton, +8 to its right; fallback 52 right of the gear spot = TopbarInset or 172, y 12), Roblox topbar colour rgb(17,18,22) @0.08, 44 tall, padding 16/15, people icon 21 + count TextSize 27 (measured from the user's IMG_8131), gap 9. Press = the settings gear's highlight (white @0.93 inner circle, inset 4) while held (pressLook). SHOW_TEST_PLAYERS adds a TestSettingsButton (copy of the gear: 44, gear icon 93120520305809 21, same highlight) in the gear spot only when the real settings gear isn't there.
- List "List" under the pill (y+50), 228 wide, padding 9, panel @0.1, radius 14: header people icon 16 + "Players" 18 + "n / 10" (CONFIG.MaxPlayers 10) 16 @0.45, 1px line; rows 40: round headshot 28 (Players:GetUserThumbnailAsync HeadShot, cream ring 1.5 @0.78), display name 17 + yellow crown 13 on the owner + "You" tag 11 (cream @0.88 bg), NO highlight on your row (user), "@username" 12 @0.55. Kick pill 26 tall, icon 13, text 15. Owner first, then A-Z. NO pointer/nub (user saw it glitch). Opens: fade 0.15 + scale 0.96->1; closes on tap outside / button.
- Owner only (PlayerListHooks.GetOwnerUserId(): workspace attribute WorldOwner, else test owner = you): red "Kick" pill (rgb 196,85,63, kick icon 15 + "Kick") on every other row -> pop-up (own ScreenGui, dim rgb 12,11,6 @0.55, card 380x246 opaque, radius 14, scaled min(vp/896x414) clamp 0.6-1.6): "Kick player?", X, avatar 60 + name 26 + @user, note "They leave your world but can join again later.", Cancel + red "Hold to kick" (fill white @0.72 grows linear over CONFIG.HoldTime 1s; let go early = slides back Sine; full = PlayerListHooks.KickPlayer(userId), pop-up shrinks/fades 0.15, row removed, LOBBY notification copy "Successfully kicked <name>" with the lobby check icon 139970393039228 (1280x720 canvas layout, PatrickHand 45 white, stroke 1.5 @0.4, drop from -28 Quint 0.4, hold 2.4, out to -14 Quad 0.2)).
- Icons (uploaded by the workflow): people 114433010356989, kick 78651065260272, crown 97042884021002 (design/player_icons).
- SHOW_TEST_PLAYERS: 3 fake players (Milo/Sam/Nova using userIds 156/261/1 for headshots) and you as owner (CONFIG.TestOwner).
- Player List fixes (user video): the pill is FIXED size (icon at x16, count at x46, width = 46 + text width + 15 via TextService, sizePill()) because AutomaticSize + the press highlight (scale-sized child inside a UIListLayout) blew it up into a long bar. Hold to kick: NO MouseLeave release (mobile fires it right after a touch, which kept restarting the hold); only InputEnded. Hold fill = full-size rounded Frame with a hard-edged UIGradient whose Offset.X tweens -1 -> 0 (no round blob at small widths). Kick notification canvas top = GuiInset.Y + 4 (sits just under the topbar instead of in it).
- Player List open/close: NO UIScale grow (user video: text snapped bigger at the end of the 0.96->1 grow). List = fade 0.15 + slide down 6 (Quint), close = fade 0.12 + slide up 4. Kick pop-up = fade + slide up 8 (UIScale stays at the fit scale), close = fade + slide down 6.
- Kick pop-up "got bigger" bug: popGui.AbsoluteSize is 0 while the gui is disabled, so the first frame used the 0.6 minimum scale. fit() now reads workspace.CurrentCamera.ViewportSize and sets the card UIScale before enabling. Kicked notification: canvas top 0, y 8 (user: all the way up), stroke thickness 1 @0.85 (user: a lot less outline).
- Kick pop-up size: user preferred the small first frame -> CONFIG.KickCardScale 0.7 (user) x the screen fit.

## Loading screen (UI only, one LocalScript, no module)
- `roblox/HorizonLoadingScreen.client.lua` (+ txt). From the user's Horizon_Loading.html (896x414 stage, s = min(w/896, h/414)). Fake 8s progress (user: it's UI, not real loading), HTML ease curve. Forest bg 109346762822915 zoom 22s, dim 0.66, gradient vignette, 18 fireflies (tweens, scale positions), centred title 84 + tagline, wavy bar (rotated segment frames from the HTML path), "Loading... n%" (letter spacing via per-char labels), Beta tag bottom-left 26/22, credit bottom-right 26/22 (Quartz tile 85501549769861 37.5, Inter Bold + Oswald Bold). End: "Ready" -> UI fades -> black in 0.7 -> remove -> black out 0.7 into the game (lobby ignored, user). Corners in a DeviceSafeInsets gui. Test list "Loading" (LayoutOrder 15) replays it. TUNER REMOVED (user, after HZT#2: Title y -45, Tagline y 12 from centre). Was: old UI tuner (clock copy, targets Stage + Corners) with a Stop/Play button that pauses the progress. Wavy bar = 2 images rendered from the HTML path (design/loading_line, track 93313238748286 cream @0.65, fill 102139079276031 yellow; box x -2..282, y -0.9375..7.9375 of the 280x7 bar), fill revealed by a ClipsDescendants frame from x 0 (like the HTML clip rect). Tuner: tapping a letter selects its whole line (holder Frame with Px + LetterSpacing attributes, re-rendered on change); Text bigger = Px, Width = letter spacing. HZT#1 applied (Beta 16/12, Beta+Version text 14, Version x41; Credit 16/12; MADE BY y5 T6.7, QUARTZ y17 T15, INTERACTIVE y31 T5.8). Tuner v2: panel normal size (user did NOT want it bigger), Pick picks the nearest/smallest thing within 28px of the tap (pickAt scans Stage + Corners descendants, skips fireflies + full-screen frames, letters map to their line), Pick/Drag/any change auto-pauses the loading, Size/Height on a text line = text size, faster hold repeat.

## Crafting Table (UI only, inside the shared inventory host)
- User's IMG_8156: only the crafting panel, centred, title "Crafting Table", + hotbar (no backpack panel), Craft button only, latest style. Same queue + top-right progress, materials from backpack/hotbar.
- `motion:tableData(RECIPES, K)` (module, called right after motion is created) adds 3 tabs Table1-3 shown as "No name" (K.TABLE_ORDER, K.TAB_TEXT, K.ALL_CATS) with 10 placeholder recipes table_item_1..10 (4/3/3; ITEMS Name "No name", Image "", Glyph "?" = big "?" fallback icon, random 2-3 materials 1-6 each, seeded). Real recipes: replace these when the user gives them.
- Table panel is 1.25x the crafting width (user: wider), same menu scale (K.MENU_W keeps the normal width), centred.
- Main: K.setTable(on) (hides invPanel, title, selects first tab, centres craftPanel via K.CRAFT_HOME in applyStretch), K.openTable(). Tabs only show for the current mode. Opening the normal inventory/stations resets table mode. overPanels skips invisible panels.
- Open: Test list "Crafting Table" (LayoutOrder 16) or `PlayerGui.HorizonInventoryUI.Station:Fire("table")`. Inventory main is now ~72.5k raw.

## Monetization (user, 2026-12-05) - final list
- Game passes: Auto spin 79, 2x Luck 129, 2 Genetics 249, Genetics Book 149 (Genetics.txt CFG prices still old: 149/199/249/199), Infinite Worlds 399 (NEW, not in scripts yet; was 799), Death Beacon 99 (NEW: beam of light where you died, forever), Creative World Pass 749 (NEW).
- Dev products: +1 World slot 49 each, Genetic spins 1/25, 5/99, 10/179, 25/399, 50/699, 100/1199, Starter Kit 49 (NEW, once per new world: Stone Axe, Stone Pickaxe, Torch x2, Planks 20, Stone 15, Rope 5, Clean Water Cup 2, Hide 2).
- User rejected: Animal Tracker, cosmetics (skins, crosshair, colours, VIP, pets, emotes), world backups, offline progress, rules, time control, start island, backpack/storage size, faster crafting, revive, teleport.
- Gifting: YES (user) - any pass can be bought as a gift for a friend. Rejected: Genetics Bundle, Starter Bundle, World Copy, spin sales.
- All IDs are 0 (not created in Roblox yet).

## Lobby update (user approved design/lobby_final2.png, 2026-12-05)
- handoff/Lobby/HorizonLobbyUI.client.txt: menu = Play full width (old slot 3, y 122) + 2x2 half buttons 166x56 (gap 8): Genetics / Shop, Settings / Support (icon 28 centred at x 34 + label 30 at x 59, same column as Play; user: NOT centred). Shop uses the robux icon for now (no bag icon uploaded) and shows Notify "Shop coming soon" (no shop page yet). Report moved into the update box footer where the Discord button was (same 48 button, report icon); Discord button + its click removed (user: could get the game banned). Small Quartz credit top-right (MARGIN, y 36): tile 85501549769861 40x40, QUARTZ Oswald Bold 24 spacing 4.4, INTERACTIVE Inter Bold 7 spacing 4 @0.25, no "MADE BY".
- egg test setup (user): loading screen no longer auto-runs on join (only Test list "Loading"); Lobby published to egg as src/client/HorizonLobbyUI (init.client.lua + Lobby2Module/Genetics/GeneticsReveal .lua, init.meta.json Disabled) and opened by roblox/HorizonLobbyTestButton.client.lua (Test list "Lobby", LayoutOrder 17, enables the script). Lobby stays until rejoin (user). Shop button does nothing yet (user). Shop bag icon = rbxassetid://81603692822674 (ICONS.shop, approved + uploaded).
- Lobby test button v2: clicking "Lobby" disables every enabled ScreenGui in PlayerGui (hotbar, settings, player list, test menu...), enables the lobby, then runs the old UI tuner (loading-screen v2 copy, no Stop button, target = HorizonLobby gui) when SHOW_TUNER. User will send HZT values for the lobby buttons.
- TUNER RULE (user, angry): Copy all = ONE box with everything at once. NEVER split the export into "Next part" pieces. Lobby tuner fixed.
- Lobby HZT#3 applied: half-button icons centred at x 30 (Genetics/Shop/Settings 28, Support 36), labels x 58 (Genetics) / 59, TextSize 32 (Support 33), label width 97; Credit position (1,-15,0,-10). INTERACTIVE 7 -> 7.6 TextSize, transparency 0.25 -> 0.2 (user: very slightly thicker/bigger).
- LOBBY REBUILT (user: "not the same"): the user's live lobby = the original handoff file (no confirm-dialog changes from commit 3a52260). handoff/Lobby/HorizonLobbyUI.client.txt is now the original + ONLY today's changes (2x2 menu, Report in update box, no Discord button, Quartz credit, shop icon, tagline dots). The 3a52260 lobby confirm/hold-to-delete edits are NOT in it. Lobby2Module/Genetics/GeneticsReveal untouched originals.
- Lobby tagline: the live game shows WIDE letter gaps (its runner ignores the RichText <font size> in spaced()), egg showed tight letters. Fix: plain strings "M a n y   i s l a n d s" / "O n e   h o r i z o n" (same size 31, same positions). No dots (user wants exact original).
- Lobby HZT#1: LatestUpdate (16,-1) T25. Credit lines QUARTZ/INTERACTIVE are now tuner text holders (Px + LetterSpacing attributes, letters marked Char, re-rendered on change, AnchorPoint y 0.5 at cy).
- Lobby HZT#2: INTERACTIVE Px 9.6, spacing 3, centre y 32. Lobby tuner REMOVED from HorizonLobbyTestButton. RULE again: any future tuner copies everything in ONE box, never 'Next part'.
- Genetics (user pics IMG_8182 shop, IMG_8180 auto spin): spin shop rebuilt (GeneticsReveal buildShop): box 593x451, "Get spins" 52 + "You have N spins" 24 under it, round X 34 at (567,26); left BEST VALUE card (100 spins, 245x354 at 16,81, gradient, pill, big 140 number, strike price + Save %, yellow buy 222x48); right 5 rows 300x59.5 pitch 73.6 (number 54 + word 36, strike/save line 20, POPULAR pill on 10, yellow buy 102x36.5). Auto spin box 0.18 -> 0.04 (was see-through). Genetics Book lock got a dark rounded backing. Prices: Auto 79, Luck 129, Book 149.
- Genetics fix pass: no outlines on auto spin panel, keep cards or shop box; selected keep card = flat card + cream bottom fade (0.65 -> 1 at 75%, like the hotbar), others flat; shop box 0.08; Best value card + Popular row get the cream bottom fade (no top gradient), other rows flat; spins/strike line moved up under 100 (y 154 / 187); tags = cream @0.88 with yellow text.
- Genetics fix pass 2: shop box 0.04, 'You have' y 60, shop cream fade 0.8 -> 1 at 75% (keep cards still 0.65), Genetics Book backing removed.
- Genetics fix pass 3: shop box 593x467 @0.02, cards/rows start y 97, X removed (tap outside closes).

## Lobby Shop + Creative mode (2026-12-06)
- Shop = ModuleScript `Shop` in HorizonLobbyUI (handoff/Lobby/Shop.txt). Its OWN PAGE like Support (design/shop_page_select_switch.png #1): nav tabs All/Genetics/Worlds/Items (built by Shop with env.navTab, ui.shopPage.setup(screen) called from setupPage), content = header + vertical scroll: Creative World banner + 4-wide card grid. NO icons yet (user): every card + banner has an empty ImageLabel "Icon"; fill `icon` in its CFG. All pass/product IDs 0; demo mode = tap price unlocks (pass -> green Owned). Gift = "Gifting coming soon".
- New world page: "Mode" row under Difficulty (option A, design/newworld_creative_options.png): Survival / Creative cards. Creative locked (dim + lobby `lock` icon, "Needs the Creative World pass", tap does nothing) unless state.creativeOwned (SETTINGS.CreativePassId, or bought in the Shop). Picking Creative dims the difficulty cards; Backend.createWorld(name, "Creative").
- Lobby init is ~69.9k raw: near the ~70k limit. New lobby code should go in modules.
- Lobby selection look (user): NO yellow outline on selectable cards anymore. K.selFade(btn, r) = cream bottom fade (0.65 -> 1 at 75%, ZIndex 0) shown on the selected card; names stay cream. Used by difficulty, mode, world list, devices, join modes.
- 'Show me in Friends playing' switch = our Off/On style: 150x46 black @0.68 r12, 69x40 pill slides 0.22 Quint (Off cream @0.15, On yellow), labels Off/On 28.
- Lobby confirms now use the new confirm card (ModuleScript `Confirm` in HorizonLobbyUI, handoff/Lobby/Confirm.txt): Delete world = title + dark thumb with the old mountain world icon (user kept it) + name + 'Everything in it is gone for good.' + Cancel + red Hold to delete (1s, no MouseLeave release); World limit = note + Cancel + yellow Buy slot. X closes.
- Lobby test harness: the-horizon/tools/lobbyrun2.py (+ mock_lobby.lua). Run before publishing lobby changes.
- Genetics result with 2 Genetics: 'Tap a slot to put it in' + SLOT 1 / SLOT 2 (no background, 88 ring, trait icon in rarity colour or '+', name) + dark Skip button on the right (= keep current traits). No Spin again there (user). Trait icon on the result screen: AnchorPoint centre (0.5,-345, 0,335), pops 0.5 -> 1 in place (0.6 Quint) and counter-moves the page's -28 slide so it doesn't move.
- RULE (user): new designs/pictures need the user's 'approved' before building. Plain fixes/tweaks the user asks for in text can be published directly (user: 'approved is for images or pics u send, not for every single publish').
- Round 7 (approved): Codes box no outline @0.04; trash button = grey (bgT 0.93, stroke 0.86, cream icon); delete note 'This cannot be undone.'; join modes fade (T.select); switch bug = QUINT was nil in makePages (now K.QUINT). Spin result ALWAYS uses the slot picker: rarity-colour 3px ring on filled slots, drawn + (2 bars), press = ring scale 0.94 + cream @0.92 overlay; 1 slot = Slot 2 locked (lock icon, dim, tap ignored); Skip pinned bottom-right of the result screen (1,-24,1,-24).
- Spin result: Skip at (1,-24,1,-84); slot press = cream overlay @0.96 only (no shrink).
- Legendary reveal = B (design/legendary_full_storyboard.png, approved): white cracks (core 5/3.8/2.8 per stage on the 1642-wide canvas, tapered, rounded), soft FFE6A0 glow 18/14/10 @0.8 on all stages, hairline branches, cracks draw out from the centre in 0.08s at each crack sound (0/0.6/1.1), white hit glow (8 discs) that flashes per sound, faint diagonal shine on the glass, shard edges white @0.4. Shards still use the same crack geometry. Test: tools/legrun.py.

## Loading -> Lobby transition (user approved artifact RyiRm1ECrPUKVeH5e9UF3G, 2026-12-06)
- No black screen. Loading finish: Ready -> UI + flies fade -> waits (max 8s) for PlayerGui.HorizonLobby.Intro (BindableFunction) -> Invoke({tc, tg, sc, sg}) = loading title/tagline centre (global AbsolutePosition) + glyph px (min(TextSize,100) x effective scale; TextSize is capped at 100 without RichText).
- Lobby K.intro (Lobby2Module) answers with its own home title/tagline centre + glyph px, then: raises gui DisplayOrder to 1003 (2s), hides mainSecond, puts UIScale "IntroScale" on mainFirst + Scale-based Position so the lobby title starts exactly on the loading title, tweens both to home (1.1s Quart InOut). Lobby title fades in 0.35-0.55s, loading title fades 0.5-0.7s (crossfade while moving); loading tagline fades 0.22-0.55, lobby tagline 0.55-0.88. Panels at +0.72s: per-object tweens to fade-system base values (no NumberValue fade) + slides (UpdatePanel -26x, buttons +26x staggered .05-.19, Credit -10y), 0.6 Quint Out. busy = true for 2s.
- Loading background morphs into the lobby background during the glide (zoom cancelled, Forest -> Size 1,1 at 0.5,0.5, Dim 0.66 -> 0.65 = lobby Shade, vignettes -> 1), then fades 0.3s and the loading guis are destroyed.
- egg test: Test list "Loading" now enables the HorizonLobbyUI script under the loading screen (disables other ScreenGuis like the Lobby button does) and ends in the lobby. No lobby script / no Intro = old black fade into the game.
- Smoothness pass: all intro tweens (loading + lobby) are CREATED during the Ready pause (Intro step 1 = prepare, returns home rects; step 2 {go=true} = only :Play(), panel timing via TweenInfo DelayTime). Loading waits for the lobby Intro before showing Ready. Loading guis are disabled at the end and destroyed 2s later (no Destroy hitch while panels slide).
- Research notes: tween UIScale for text (never TextSize/TextScaled), Scale-based positions for sub-pixel motion, everything engine tweens (SLVM).
- Quartz intro (user approved, artifact v4): loading has NO tagline and NO bottom-right credit now. Credit = exact copy of the lobby credit (tile 40 + QUARTZ Oswald 24/4.4 at cy 14.5 + INTERACTIVE Inter 9.6/3 @0.2 at cy 32, frame anchor (1,0) at (1,-15,0,-10)) on a 1280x720 canvas in the front gui with the lobby's layout() math, so it sits exactly on the lobby credit and never moves in the lobby handoff (lobby K.intro no longer slides its Credit). Intro: black cover (IntroBlack in back gui) -> waits for preload (forest, tile, fonts) + lobby Intro (max 6s) -> credit pops at screen centre (UIScale 2.43 -> 2.7, 0.6 Quint Out, fade 0.45) -> at 1.0s glides to the corner (0.85 Quart InOut, Scale-based Position) while the cover fades 0.95-1.85 -> title 1.35 (0.7 Quint Out) -> bar/Beta/label 1.6 -> progress starts 2.25s. Fireflies start after 1.2s. "Ready" now fades with the UI (was left on screen in the lobby).

## Joining world + returning to lobby (user approved layout E, artifact RwTdgRpasQbjJTnYdQxEAq, 2026-12-06)
- One builder `buildTravel(mode, title, sub, label)` (same code in two places: ModuleScript `Travel` in HorizonLobbyUI = handoff/Lobby/Travel.txt, and the new LocalScript `HorizonTravelScreen` = handoff/Scripts/TravelScreen/HorizonTravelScreen.txt). ScreenGui "HorizonTravel" (DisplayOrder 1100): forest 109346762822915 + a 256x144 rbxthumb of it stretched on top that fades in = smooth blur (the 8-copy fake blur looked doubled, user hated it) + UIScale zoom 1 -> 1.04 + dim -> 0.46 + vignette (0.8 Quart InOut, delay 0.1); world name (TextSize 100, UIShadow) rises 16 + 0.97 -> 1 at 0.65s; details at 0.85 (sub starting with "+" = green check icon 84494786731585 + text); loading bar + spaced label at 1.05, fill tweens to 92% over 7s; Quartz credit top right (lobby copy, placed in the DeviceSafeInsets area measured with two temp ScreenGuis so it sits exactly where the lobby has it) fades in at 0.3. play(parent) yields 1.85s; still() = final state without animation; close() = fade 0.35 + destroy.
- Lobby: joinScreen(kicker, title, sub, quiet) -> pageOut(sub page), 0.18s, travel("lobby") play (starts matching the sub page: forest + 0.62 dark), then SetTeleportGui(tr.gui), returns tr. If the join fails: joinFailed(tr) waits 1.5s, closes, pageIn(sub). Friend join same. Private-code join = quiet (still gui as TeleportGui only, no animation, since wrong codes are common). busy = true during.
- Returning: PlayerGui.HorizonTravelScreen.Return:Fire() (BindableEvent) -> preload, Lighting BlurEffect 0 -> 18, travel("world", "The Lobby", "+Your world is saved", "Returning to lobby...") fades in over the game, then other ScreenGuis are disabled, SetTeleportGui, ReturnHooks.Teleport() (TODO server; returns false now, so test mode undoes it after 2.5s). PC + Mobile settings "Leave" now fire it (handoff/Scripts/PCInGameSettings + MobileInGameSettings answer()). Test list "Return" (LayoutOrder 18).
- Travel layout fix (user video): camera ViewportSize on the iPhone is narrower than the real screen (notch), so everything sat left of centre. The builder now measures a temp ScreenInsets.None ScreenGui (real full size) + a DeviceSafeInsets one (credit area) before laying out. Never size full-screen UI from ViewportSize.
- Background picture = one setting per script (user will replace the forest later): lobby SETTINGS.BackgroundId (lobby bg + its thumb fallback + joining screen), HorizonTravelScreen BACKGROUND_ID, loading CONFIG.Background. All three must be the same id or the loading->lobby handoff shows a jump.
- Build UI select look (user: old outline everywhere -> new white effect): build tiles no longer use the yellow 2px outline or the 0.88 background; "SelectFill" = the inventory recipe-tile look (cream frame, UIGradient -90, 0.79 at bottom -> 1 at 75%, ZIndex 0, radius 10) tweened 0.12 Quad Out (tile.Stroke now holds the fill). Inventory recipe tiles + slots, stations and the lobby already used the new look; settings nav tabs are filled yellow (not outlines).
- Build UI is now published to egg too (src/client/HorizonBuildUI.client.lua in roblox-test; ShowWithoutHammer test switch is on).

## Stamina + breath (BUILT, 2026-12-07): roblox/HorizonStaminaUI.client.lua (+ txt), one LocalScript, no module, no images
- Stamina (saved for later, user: "save this for now"): design/stamina_wavy_line.html (artifact T7udxXLjhmhJ9xrzzdKDgT). The loading screen's wavy line (same WAVE points) 150 wide, centred above the hotbar, stroke 3.2 white on a black @0.38 track (3.4), soft drop shadow, flat clipped end (NO tip dot). Colour only from the value: white, blends to red rgb(196,85,63) below 25%. Smooth fill/drain (display lerps), no trail, no flash, no glow at 0. Refill waits 0.4s after you stop sprinting, 0.6s after hitting 0; at 0 you can't sprint until full. Hides 0.7s after full. Needs 2 new thicker line images (approval before upload).
- Breath: design/breath_bubbles.html (artifact GHk4RB8XTiYSA9Qq51DPvD): 10 bubbles (5+5) above the hotbar, no number, no icon, no haze. Pop = swell + ring + specks, faint dot left; at 0 the dots pulse red; refill pops back in one by one. Underwater both: design/underwater_bubbles_stamina.html (bubbles above the stamina line).
- User rejected for stamina: plain bars, lung, pills/vignette, heartline, tally rows, footprints/crosshair ring/wind lines/runner, wheel, painted brush stroke.
- Script: ScreenGui "HorizonStaminaUI" (IgnoreGuiInset, ScreenInsets None, DisplayOrder 9), root "StaminaBreath" bottom on the inventory HotbarGroup top, UIScale = hotbar height / 62 (units below are hotbar units). Wavy line = 24 rotated pill Frames from the loading WAVE points (206 x 14 box, fill 4.4 white, track 4.7 OPAQUE rgb 22,27,25: semi-transparent pills would show dark beads at the joints), fill revealed by "FillClip" (ClipsDescendants, Size X tweened linear: drain/regen are single engine tweens). Line centre 19 above the hotbar; bubbles centre 40 when the line shows, else 19 (slides 0.25 Quint). Both lift 32 while the inventory HeldItemName shows. Colour = 5 steps white -> red below 25%.
- Logic (local demo until a server exists): drains while player attribute "Sprinting" is true and the humanoid moves (not seated); Drain 10/s, regen 20/s (14/s after hitting 0), waits 0.4s / 0.6s; at 0 sets player attribute "Exhausted" true until full. Breath drains over 15s while underwater (player attribute "Underwater" if set, else terrain water voxel at the head), refills 50/s.
- API (no comments allowed): BindableEvents in PlayerGui.HorizonStaminaUI: `SetStamina:Fire(0-100)` and `SetBreath:Fire(0-100 or nil = hide)` (firing one switches that bar to server values). Hooks: `StaminaHooks.Exhausted(isOut)`, `StaminaHooks.OutOfAir(isOut)` (drowning damage = server TODO), `StaminaHooks.IsUnderwater(head)`.
- Test list: "Sprint: on/off" (LayoutOrder 19, toggles the Sprinting attribute; move to drain) and "Water: on/off" (20, fake underwater). Published to egg (src/client/HorizonStaminaUI.client.lua).
