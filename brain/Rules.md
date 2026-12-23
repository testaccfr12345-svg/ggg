# User rules (standing)

- Replies always short and plain. Fix reports: "Bugs fixed" / "Things added" numbered one-liners.
- ‼️ on anything risky so the user can decide.
- NEVER upload blood, gore, wounds, pain/scream/death voices or anything violent. Never upload anything the user hasn't approved.
- API keys never in chat; they live in GitHub secrets. Keep the user's email private.
- Never use ElevenLabs.
- Test hooks / debug objects never stay saved or deployed.
- Icons: 512 px, white, alpha-only, preview before upload.
- No long Rustudio or agent runs unless asked.
- Always load the matching skills first (CLAUDE.md list). Research real references before animation work.
- Ask short questions before big changes when the user asks for it.
- Design requests: just show style options (simple mockups). Don't open Rustudio or run the game for a design (user, 2026-12-18).
- Animation previews: send an interactive HTML page (tap to play), not a GIF (user, 2026-12-19).
- Sounds: never generate them myself, never ElevenLabs. Real recorded free sounds only, user listens first (2026-12-19).
- Sound previews: send single MP3 files with SendUserFile (one per option). HTML/artifact audio does not play on the user's phone (2026-12-19).
- Gun shot sounds: user prefers LOUD, punchy shots. Keep the old shot 92548218332516 (user 2026-12-19: "just keep our shi"). Tails: real, long (~3s).
- Never change a look (arms, style, colors) the user didn't ask for. Ask first (2026-12-19).
- Tuners: never stop the user's Play without first reading the live tuner values and baking them into the script (they reset on stop) (2026-12-19).
- 2026-12-19 user: "short pls" again. Keep replies VERY short (few lines).
- 2026-12-20 user: do it MYSELF, not the agent (agent stopped). Rule: for quick visual fixes the user wants me directly, no agents.
- 2026-12-20 user advice: use agents for scripts ONLY when it speeds things up (script bug fixes). NOT for viewmodel setup, muzzle flash or other important look work.
- 2026-12-20 user: ALWAYS put every script change into the saved place file (install in edit + save_place). A live swap in Play alone is not enough.
- 2026-12-20 user: prompts for the other Claude must NOT name the game or its place id.
- 2026-12-20 user: apply prompts for the other Claude: no 'Play once, check errors, save, report' step.
- 2026-12-21 USER RULE: never ask 'should I stop/play' - just stop and start Play in Rustudio myself when needed. Compass bar must not collide with the FPS counter / players pill on any phone, but not get tiny.
- 2026-12-22 - UI designs: user hates the 'AI look' (rounded cards, chips, dots, progress bars). Start from real game HUD references and our own HUD (clock, health, compass) instead.
- 2026-12-22 user: do not waste tokens, but still make it as good as possible. So: no big agent swarms, reuse research that exists, few and small tool outputs.
- 2026-12-22 user: his phone battery is low, Rustudio is NOT always open. Do everything offline first, then tell him (or send a push notification) when it is needed, and do all installs and live tests in one go.
- 2026-12-22 user again: reports must be SHORTER (a few lines, not lists of everything).

- ‼️ Roblox: never show or name tobacco or drugs, no alcohol / bars (18+ only), no blood that stays, no wounds. (2026-12-22)

- **Always show progress with videos and pictures**, by myself, not only when asked (user, 2026-12-22: "show me vids and pics update me always bruh, im curious").
- User has no Robux (2026-12-22): only free solutions, in every project.
- 2026-12-22: User switched this chat to the strongest (most expensive) model himself, after I advised against it because of his usage. Respect it. Costs about twice the usage, the teams run on it too: use fewer teams at once, and offer to put the teams back on the cheaper model if he hits his limit.
- 2026-12-22: User: speed matters more than usage ("u can burn 10X time usage just make it faster"). Use many teams in parallel, do not save usage, but the machine has only 4 cores: parallel only where it really makes things faster.
- Prompts for another Claude (2026-12-23): only what is new and what it applies to. No script locations, no scripting advice, nothing about server side. Prompt as text in chat, parts in one zip, never full scripts.
