THE HORIZON - ALL GAME UIs (PC + Mobile)
Exported 2026-12-20 from the live map place "The Horizon Game" (97634015028581).
Read-only export: nothing in your Studio place was changed.

HOW THE UIs WORK IN THIS GAME
Almost every UI in The Horizon is built by its own LocalScript when the player joins
(inventory, hotbar, health/hunger/thirst HUD, settings, mobile buttons, station menus,
death screen, etc.). Only BuildingUI and FarmUI are ready-made ScreenGuis in StarterGui.
So "the UIs" = those 2 ScreenGuis + the 42 UI scripts below.

FILES
1) StarterGui_BuildingUI_FarmUI.rbxm
   The 2 ready-made ScreenGuis. Drag the file into Studio, put both into StarterGui.

2) Horizon_UI_Scripts.rbxmx
   All 42 UI scripts in one file. Drag it into Studio, then:
   - everything in "PUT IN StarterPlayerScripts" -> StarterPlayer > StarterPlayerScripts
   - "Notification" (ModuleScript) -> ReplicatedStorage
   (InventoryModule stays inside HorizonInventoryUI.)

3) Scripts\  (same 42 scripts as plain .lua text, to read or copy)
   PC only        : PCKeyHints, PCInGameSettings
   Mobile only    : HorizonMobileButtons, MobileInGameSettings
   PC and Mobile  : everything else (they adapt to phone/PC themselves)
   ReplicatedStorage : Notification

NOTE
The UI scripts talk to the game's server scripts and remotes (inventory, stations,
settings, vitals...). In another place they will build the UI but the buttons and
numbers only work with those server systems present.
Not included (they are gameplay scripts that only draw a crosshair/effect, not UIs):
BowClient, CrossbowFx, ToolViewModelClient, UnderwaterFx, Freecam, CombatTimerClient (disabled).
