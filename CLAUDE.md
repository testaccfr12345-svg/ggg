# Rules for every project in this repo (The Horizon, The Hit, others)

## Replies: ALWAYS SHORT (user, 2026-12-17)
- Keep every reply short and simple. Plain English, few words.
- No long explanations, no long lists, no repeating things the user already knows.
- Fix reports: "Bugs fixed" / "Things added" with numbered one-liners.
- Questions: one short line each.
- Use ‼️ for anything risky the user should decide.

## SECOND BRAIN (user, 2026-12-18)
@brain/Index.md
- `brain/` is an Obsidian vault in git: free, no limits, every session gets it.
- Before work on a project, read its note in `brain/`.
- NEVER SKIP (user, 2026-12-18 "dont skip writing"): every reply where the user decides, prefers, rejects or tells a fact, write it to the project note + a line in `brain/Log.md` in that same reply, then commit and push. No exceptions, even for small things.
- Never write tokens, keys, relay URLs or the user's email into `brain/`.

## ALWAYS USE SKILLS (user, 2026-12-18, "important")
- **ANTIALGORITHM, EVERY TIME (user, 2026-12-28, "use it for EVERY SHIF NEEEDED, new rule")**: load the `antialgorithm` skill before anything creative: ideas, thumbnails, icons, logos, UI, names, texts, slogans, videos, maps, models, game features. Name the obvious pick first, then do not use it. For visuals read its `visuals.md` too.
  - Run its scripts with `ANTIALGORITHM_HISTORY=brain/antialgorithm.jsonl`, so every chat sees which ideas were used already.
  - The user's own rules always win over it (real game models only, simple UI, no clickbait). Not for bug fixes or things the user already decided.
- Every script, animation, VFX, model or game-feel task: first load the matching skills/plugins (project skills in `.claude/skills/`, plugin skills, catalog skills) with the Skill tool and follow them. Every time, no skipping.
- Animation: roblox-animation-craft + roblox-animation + roblox-animations + scenario-roblox-animation + animation-systems + game-feel; viewmodel/camera: roblox-camera.
- Blender: blender-core + blender-animation / blender-character-rigging / blender-hardsurface-modeling / blender-game-optimization / blender-export-pipelines (+ scenario-blender-animation, rigging-animation, 3d-modeling).
- Scripts: roblox-luau / luau-core / luau-performance + the matching roblox-* skill (networking, characters, physics, vfx, ui...).
- Reviews/bug hunts: roblox-audit, ponytail-review, code-review-and-quality.
- Research (animation refs, real-world behaviour, how games do it): use agent-reach + WebSearch + yt-dlp frame-by-frame before building; never guess.
- Big plans/designs: egm (Elephant-Goldfish: draft with context, review with fresh-eyes subagents). Text for the user: unslop.
- **BEST SKILL, AUTOMATIC AND SAFE (user, 2027-01-01, "automatically makes u get best skill for what we need, always check for safety")**: use an installed skill first. Only if none fits, load `find-skills` and search once: `curl -s "https://skills.sh/api/search?q=WORDS&limit=5"` (no `npx`, it runs other people's code).
  - Take the best one from a known source (1K+ installs, real repo, free licence). Download into the scratchpad, never straight into the repo.
  - Before installing, every time: `python3 -B .claude/skill_scan.py DIR`, then read its SKILL.md and its scripts. STOP or anything strange = not installed, tell the user with ‼️. Never run its scripts, hooks or installers to find out.
  - Safe: copy only the skill folder (no hooks, no settings) into `.claude/skills/`, `skill_scan.py --ok NAME`, add a line to `SOURCES.md` with the commit, commit + push.
  - Keep it cheap: one search, one or two candidates, no agents. Installed skills are never updated by themselves. The session hook scans only new or changed skills and is silent when all is fine.
