# The Horizon - mobile bug hunt context

Roblox survival game, R6, first person locked, played a lot on phones (iPhone 11 = 896x414 pt landscape with notch, iPhone 14, iPhone 8+). Scripts here are the LIVE client scripts (LocalScripts in StarterPlayerScripts, file names = Roblox path with `__`). Shared modules from ReplicatedStorage are in `/tmp/claude-0/s/616169558719/scratchpad/audit/shared/`. Other client scripts are in `/tmp/claude-0/s/616169558719/scratchpad/audit/client/`.

## How touch works in this game (important)
- InteractionPrompt.lua owns phone taps. TAP_ZONE = Left 0.50 Right 1.00 Top 0.14 Bottom 1.00 (screen fractions, y includes GuiInset). Only touches that START in that right-side zone, not on UI, do actions:
  - quick tap (moved <= 14 px, < 0.4 s) = trigger the looked-at ProximityPrompt if one is shown, else a tool tap (Tool:Activate + Deactivate).
  - hold still 0.2 s = tool hold (Activate, release = Deactivate), e.g. bow draw.
  - drag > 14 px before that = camera only.
  - Left half never triggers actions (it is the thumbstick side).
  - Equipped tools are ALWAYS ManualActivationOnly on touch, so Tool.Activated only fires through that code (or a script calling tool:Activate()).
  - A "TouchCatcher" ScreenGui (DisplayOrder -50, right half) sinks a second finger while the first pans the camera.
  - Prompts only show when looked at (screen-centre ray); others get muted key codes.
- Aiming on phones must use the SCREEN CENTRE (crosshair), not the touch point / mouse location (GetMouseLocation returns the last touch on phones).
- HorizonMobileButtons draws Jump / Sprint / Crouch, Spear Thrust/Throw toggle, grapple Lower, genetic trait buttons. Native TouchGui jump is hidden/replaced.
- HorizonBuildUI draws Build / Rotate / HoeRotate buttons and the place prompt ("TAP"), Bridge = ReplicatedStorage.Building.ClientBridge.
- Settings: MobileInGameSettings (touch) and PCInGameSettings (keyboard). The HUD editor lets players move buttons (layout attrs on HorizonMobileButtons).

## What to look for (mobile only)
1. Features that only work with keyboard/mouse: KeyCode checks, MouseButton1/2, mouse.Button1Down, right click, hover (MouseEnter) needed to use something, ContextActionService binds without a touch button, Q/E/R/F/G/Z/X/C/V/T keys, scroll wheel, Shift, Ctrl. Only report when a phone player has NO other way to do it.
2. Aim/placement using GetMouseLocation / mouse.Hit / touch position instead of the screen centre on touch.
3. Things that conflict with the right-side tap zone: e.g. a tool that listens to Tool.Activated but needs ManualActivationOnly off; scripts that use InputBegan MouseButton1 or TouchTap themselves and double fire; prompts that can't be tapped; UI buttons inside the right half that also fire a tool tap; hold actions that break.
4. UI that is off-screen, under the notch, covered by Roblox's topbar/chat, too small to tap, or overlapping other phone buttons (Jump bottom-right, Sprint/Crouch near it, hotbar bottom centre, health bottom-left, clock top-right).
5. Real runtime errors (nil index, wrong type) that would break a feature on phones.

## Already known - do NOT report
- Test switches left on (SHOW_TEST, SHOW_TEST_BUTTONS, DrainWhenWalking, fake genetics), HorizonCombatUI has no trigger, the account ban, the item feed / settings gear / player list topbar fixes, the hoe hint (fixed: hoe now uses the build place prompt + HoeRotate on touch), bow zoom (removed on purpose), grappling Lower (has a button), hoe rotate (has a button), Performance mode removed.

## Output
A ranked list, most serious first. For each: file:line, what breaks on a phone (concrete: "on a phone you cannot X because Y"), and a one-line fix idea. Verify each claim by reading the code paths (including InteractionPrompt.lua for how taps reach tools) before reporting; drop anything you are not sure about, or mark it "unsure". No style nits. Keep it short.
