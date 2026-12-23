LEVEL UI (GAME place, StarterPlayerScripts)

1. HorizonLevelUI = new LocalScript
   Want to look at it first? Use HorizonLevelUI_TEST instead: it collects XP by itself.
   Only one of the two at a time, and never the TEST one live.

2. Turn off your old LEVEL box, or both sit in the same place.

3. HorizonStaminaUI = yours from Dec 20, only the white line sits a little higher.
   If you changed yours after Dec 20, do not paste over it. Change these two numbers in yours:
   LineY = 24
   HeldLift = 27


HOW IT GETS THE REAL LEVEL
In a server script, whenever the level or XP changes:

   player:SetAttribute("XPNeeded", 100)
   player:SetAttribute("XP", 60)
   player:SetAttribute("Level", 7)

The line, the number and the level up fade follow by themselves.
Until something sets them, it shows level 1 with an empty line.
