# Plan: offloading grunt work to Antigravity

Status: proposal for the user. Nothing is set up. Written 2026-12-11 because the Claude weekly quota was half spent after about 16 hours. Not a decision until the user says yes and a `DECISIONS.md` line goes in.

## What Antigravity is now (researched 2026-12-11)
Mostly third-party write-ups, dated Sept to Nov 2026, plus Google's own docs page on customization. Google doesn't publish absolute quota numbers, so check the model picker and the quota readout in your own account before relying on any of this.

- **What it is:** Google's agent-first IDE (a VS Code fork), a desktop App, and a CLI called `agy`. One Google account covers all three.
- **Windows:** the App needs Windows 10 64-bit or later and the CLI runs in PowerShell. The terminal sandbox needs Windows 11 24H2 with the August 2026 update, so on most PCs commands run unsandboxed and ask for approval. Treat approvals seriously.
- **Models:**
  - Free: the Gemini Flash line plus the new Gemini 4 Hydrogen (may reach paid users first). The Claude and GPT-OSS models that used to be on free were due to go on 18 Nov 2026.
  - AI Pro ($19.99/month): adds Gemini 4 Argon and, on paid non-trial plans, Claude Opus 5.5 and Sonnet 5.5.
  - Ultra ($99.99 or $199.99/month): adds Gemini 4 Carbon.
- **Quota:** free is "a meaningful quota, refreshed weekly" and has been cut several times. Pro refreshes every 5 hours inside a weekly cap. Both count agent work, not prompts, so a long agentic run costs far more than a chat. Pro and Ultra can buy overage credits, so set that switch off.
- **Rules files:** reads `AGENTS.md` and `GEMINI.md` from the repo root, and `.agents/rules/*.md` and `.agents/skills/<name>/SKILL.md`. If the two conflict, GEMINI.md wins. **It doesn't read `CLAUDE.md`.** Nested AGENTS.md files only load if "Load nested AGENTS.md files" is on in Settings.
- **MCP:** supported in App, CLI and IDE. Config is `.agents/mcp_config.json` in the repo or `~/.gemini/config/mcp_config.json` for the user. Remote servers must use Streamable HTTP. Whether Ziva's server works with it is untested.
- **Browser agent:** the App can open a local web app, click through it and read console errors. The CLI and IDE drive your own Chrome (144 or later).
- **Git:** it's a terminal agent, so it uses plain `git` and `gh` like any shell. Nothing special, and nothing stops it pushing to main.
- **Godot headless:** also just a shell command (`Godot_v4.7.2-stable_win64_console.exe --headless --import`, then a probe scene). Nothing in Antigravity blocks it, but it hasn't been tried here.

## Scope
Antigravity runs as the user's Google account on his PC. It doesn't touch the board (no Linear connector in phase 1) and never merges anything.

## What goes to Antigravity
Anything with a written recipe, a clear pass/fail check, and a cheap undo. Always on a branch, always a draft PR.

| Job | Why it's safe |
|---|---|
| Screen wiring from `screens-bulk-wiring.md` / `screens-flow.md` | Fixed recipe, the probe scene says if it worked |
| Rerolls and repeat runs of an existing pipeline (ComfyUI, RunPod) | Recipe exists, cost capped by the killswitch |
| Contact sheets and side-by-sides for the user's reviews | Output is a picture, nothing to break |
| File copies into `assets/` or `kept-assets` | Mechanical |
| Docs and recipe tidy-ups (not `DECISIONS.md`, not `CLAUDE.md`) | Reviewable diff |
| Simple GDScript: one scene or one script, typed, with a probe | Small diff, importing clean is the test |
| Running `--import`, tests and probes and reporting the result | Read-only |

## What stays with Claude
- High-stakes work as already defined: Pip's Blender rig, LFS assets, `DECISIONS.md`, `CLAUDE.md`, the board, deleting files or branches, anything touching main outside a probed merge.
- First time through any tool, service or pipeline (no recipe yet). Writing the recipe is Claude's job, running it is Antigravity's.
- Tricky debugging and design calls.
- Judging by eye: Antigravity can make the sheet, but "does it look right" goes to the user, not to either agent.
- Meshy credits and anything else billed: Claude plans the spend, and Antigravity doesn't start paid jobs.

## One source of truth
Keep `CLAUDE.md` as the single rulebook and don't copy it.

1. Add a thin root `AGENTS.md` (about 15 lines): "You are not Claude. Read `CLAUDE.md` first and obey it, then `docs/BRIEF.md` and the recipe for your job. Differences for you: ..." Then list the few things that change (below). No facts are duplicated, so nothing can drift.
2. Add `GEMINI.md` only if needed (it wins over AGENTS.md, so leave it out).
3. Rule differences in the AGENTS.md pointer: work only on a branch named `antigravity/<card>`; open a draft PR and never merge it; never touch `project.godot` by hand; don't touch `DECISIONS.md`, the board, rig, LFS; stage files by name; stop and say so if the job has no recipe.
4. Recipes stay the same files. If Antigravity hits a gotcha, it writes it in the PR description and Claude folds it into the recipe.
5. `CLAUDE.md` reads "Claude agents" in places, so one line in it ("agents of other makes follow `AGENTS.md`") is needed. That's a `CLAUDE.md` edit and needs the user's yes.

## Handoff
1. An issue gets the Antigravity Owner label on the Linear board (the label exists since the 2026-12-11 move to Linear).
2. Claude (Planning or Code) is the one who writes the card: recipe link, exact inputs, "Done when", and the model/tier note. Antigravity doesn't read the board in phase 1, so the user pastes the card text into Antigravity as the prompt, or Claude writes a ready-to-paste `docs/plans/jobs/<card>.md`.
3. Antigravity works on `antigravity/<card>`, runs the probe, and opens a draft PR with what it saw (screenshot or log) and anything odd.
4. Review: the same path as the other account's drafts. Themed batches on a preview branch, checklist for the user, merge only what he passes. Claude can do a first pass for the cheap checks (diff stays inside the card's files, imports clean, probe clean), then the user plays.
5. Claude sets the issue Done and comments `— Code`, because Antigravity doesn't own the board.

## Risks
- **Two agents on main.** Never allow Antigravity to push to main. Branch plus draft PR only, and its permission mode shouldn't be Turbo on Windows (no sandbox). On GitHub, the cheap guard is branch protection on main requiring a PR, but that's a repo setting and the user's call.
- **Drift from recipes.** The AGENTS.md pointer carries no facts. A cheaper model can still ignore a recipe, so reviews check for it, and any job that goes wrong twice goes back to Claude.
- **Lower-tier quality on free.** Free is Flash-class models. Fine for copies and wiring, poor for design calls. The user is on Pro for one month, so the trial is that month: judge at the end whether renewing ($19.99) earned it.
- **Quota is opaque.** Free can run out mid-job and reset weekly. Jobs are small, one per branch, so a stop mid-way leaves a clean branch.
- **Windows approvals.** No sandbox means a wrong "always allow" on `command(*)` runs anything on the PC. Allow-list `git`, `gh`, `godot`, `python tools/...` only.
- **Secrets and money.** The RunPod and ComfyUI credentials live in Claude's network proxy and aren't in the repo, so Antigravity can't run RunPod jobs unless the user gives it keys. Keep RunPod, Meshy and Flow jobs with Claude until he decides.
- **MCP gap.** Ziva (the Godot editor MCP) may not connect, so Antigravity falls back to headless Godot with probe scenes. That's what cloud Claude threads do already (`recipes/godot.md`).
- **Two accounts already.** A third agent makes the "decision counts only in `DECISIONS.md`" rule more important, not less.

## Phased rollout (each step needs the user's yes)
1. **Trial, no repo changes.** the user installs the App or `agy` on the PC, signs in on the free tier, opens the repo, and gives it one throwaway job (a contact sheet, or a file copy). We learn what the quota readout and model picker show.
2. **Pointer.** Merge `AGENTS.md` plus the one `CLAUDE.md` line and a `DECISIONS.md` line. Run one real recipe job on a branch (one screen wiring) and compare the diff with how Claude would have done it.
3. **Board tag.** Add `[Antigravity]` to the board, and move the first batch of grunt cards across.
4. **Review.** After a week, look at how many PRs the user passed first time against how many went back to Claude. If it's under half, shrink the list.

## Questions for the user
- The user is on AI Pro for one month (said 2026-12-11), so skip the free trial and use Pro's 5-hour refresh and Gemini or Claude models. Treat the month as the trial, and set AI Credit Overages off so it can't bill extra.
- OK to add a root `AGENTS.md` pointer and one line in `CLAUDE.md`?
- Is `[Antigravity]` the right board prefix, or should these be [Code] cards with a tag?
