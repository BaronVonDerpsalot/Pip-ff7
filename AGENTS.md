# AGENTS.md — Pip FF7

This is a pointer, not a rulebook. The rules live in `CLAUDE.md`; read it first and obey it. Then `docs/BRIEF.md` and the recipe in `docs/recipes/` for your job. Plan: `docs/plans/antigravity-offload.md`.

Where you differ from a Claude agent:
- Work only on a branch named `antigravity/<issue>`. Open a draft PR. Never push to main and never merge.
- Take only jobs that have a written recipe and a "Done when" you can run. No recipe: stop and say so.
- Don't touch `DECISIONS.md`, `CLAUDE.md`, the Linear board, Pip's Blender rig or LFS assets. Don't delete files or branches. Don't start paid jobs (RunPod, Meshy, Flow).
- Never edit `project.godot` by hand. Stage files by name, never `git add -A` or `git add .`.
- In the PR, say what you ran and saw (probe, screenshot, log) and any gotcha you hit. A Claude agent folds gotchas into the recipes.
