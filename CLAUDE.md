# Rules for every project in this repo (The Horizon, The Hit, others)

## Replies: ALWAYS SHORT (user, 2026-12-17)
- Keep every reply short and simple. Plain English, few words.
- No long explanations, no long lists, no repeating things the user already knows.
- Fix reports: "Bugs fixed" / "Things added" with numbered one-liners.
- Questions: one short line each.
- Use ‼️ for anything risky the user should decide.

## ALWAYS USE SKILLS (user, 2026-12-18, "important")
- Every script, animation, VFX, model or game-feel task: first load the matching skills/plugins (project skills in `.claude/skills/`, plugin skills, catalog skills) with the Skill tool and follow them. Every time, no skipping.
- Animation: roblox-animation-craft + roblox-animation + roblox-animations + scenario-roblox-animation + animation-systems + game-feel; viewmodel/camera: roblox-camera.
- Blender: blender-core + blender-animation / blender-character-rigging / blender-hardsurface-modeling / blender-game-optimization / blender-export-pipelines (+ scenario-blender-animation, rigging-animation, 3d-modeling).
- Scripts: roblox-luau / luau-core / luau-performance + the matching roblox-* skill (networking, characters, physics, vfx, ui...).
- Reviews/bug hunts: roblox-audit, ponytail-review, code-review-and-quality.
- Research (animation refs, real-world behaviour, how games do it): use agent-reach + WebSearch + yt-dlp frame-by-frame before building; never guess.
- Big plans/designs: egm (Elephant-Goldfish: draft with context, review with fresh-eyes subagents). Text for the user: unslop.
- If no skill covers the task, search GitHub/catalog for one, check it is safe, install it into `.claude/skills/`, then use it.
