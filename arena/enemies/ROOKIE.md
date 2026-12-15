# ROOKIE (enemy)

**Status: fist fighting removed from the game (pistol first). Look is still in ServerStorage.Enemies.Rookie. AI + anim files here are the last fist version, not installed.**

Mission 1 enemy. Fist fighter, pistol in his waistband (taken later in the guns step).

## Files
- `rookie_build.lua`: builds the look → ServerStorage.Enemies.Rookie (R6, hoodie, jeans, backward cap, white shoes)
- `EnemyAI.server.lua` → ServerScriptService "EnemyAI": brain (all enemies, settings in CFG)
- `EnemyAnim.client.lua` → StarterPlayerScripts "EnemyAnim": stance, punches, block, hit, walk/run
- `enemies_build.py`: installs all of it (run_luau edit)

## Stats (CFG.Rookie)
80 HP, walk 8, run 15, sees 45 studs, hears sprint 14 studs, punch 8 dmg (wind-up 0.38 s), 30% block (takes 30% dmg)

## Brain
calm → sees/hears you → notice (0.6 s) → fight: chase (pathfinding if no line of sight), guard, strafe, 1–2 punch combos, gets staggered by hits, sometimes blocks → loses you for 8 s → back home.
Dies: ragdoll (no blood).

## Spawns
workspace.EnemySpawns parts with attribute Enemy = "Rookie".
‼️ Baseplate test spawn "RookieSpawn" has Respawn = 6 (respawns forever). Remove before release. ‼️
