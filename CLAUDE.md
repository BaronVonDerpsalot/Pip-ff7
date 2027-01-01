# CLAUDE.md — Pip FF7

Rules for every agent working in this repo. Keep this file short.

The engine is Godot 4.7, scripted in GDScript. It is newer than most examples online, so check the 4.7 documentation before using a feature rather than trusting memory (Ziva's `search_docs` reads the running editor's own API). No Ziva, as in the cloud: look it up in Context7 (`query-docs`, library `/godotengine/godot-docs`, version `4.7`; the `godotengine_en_stable` library isn't pinned to 4.7). No Context7 either: `https://raw.githubusercontent.com/godotengine/godot-docs/4.7/classes/class_<name>.rst`, as the docs site is blocked in the cloud.

## Engine rules
- Layout: `scenes/` (screens in `scenes/screens/`), `scripts/`, `assets/` (art by subject, e.g. `assets/screens/marsh/`, `assets/pip/`), `tools/` (scripts we run by hand, not used by the game). Builds go to `../builds/`, outside git (`docs/recipes/delivery.md`).
- Next to the repo, outside git: `../kept-assets/`, `../builds/`, `../preprocessing/` and `../segment-env/`. What each holds and how it's used is in the recipe that names it. Bring into `assets/` only what the game needs.
- Change project settings and input actions only in the Godot editor or with Ziva's `update_project_setting`. Never edit `project.godot` by hand.
- Game code reads the input actions (`move_left`, `move_right`, `move_up`, `move_down`), never raw keys or buttons, so the pad and keyboard stay equal.
- Typed GDScript: declare types (`var speed := 1.5`, `func f(x: int) -> void`).
- How a screen is built: `docs/recipes/screens-flow.md`. Godot and Ziva gotchas: `docs/recipes/godot.md`.

## Who works here
Agents that aren't Claude (Antigravity) follow `AGENTS.md`, which points back here, and only open draft PRs (`docs/plans/antigravity-offload.md`).

The user works on this from three Claude accounts (DECISIONS, 2026-11-20 and 2026-12-16). Each account has its own Claude Project and agents, and their chats and memories are not shared. A yes from any account is the user's yes. The accounts are identical: no split of tasks, access or knowledge between them (DECISIONS, 2026-12-13). Older comments and log lines that name the owner (the user or the user) mean the user. The repo and the board are the only things both accounts see, so a decision counts only once it is in `docs/DECISIONS.md`, and work counts only once it is on the board. Anything that matters goes there, never only into a chat or a memory.

The owner's personal names are fine in content: the board, docs, in-jokes and in-game text. Never put them in anything GitHub acts on (commits and their author or sign-off lines, comment sign-offs, PR titles and bodies, branch names): say "the user" there, because the names caused GitHub permission refusals (DECISIONS, 2026-12-16). The Linear Owner label stays `User`.

Whoever plans or coordinates (each account's claude.ai Project, coordinator or Cowork) also follows `docs/planning.md`, which holds the rules for models, where work runs, grouping, reporting and `/reflect`, and the exact instructions every account carries.

## Read first
0. Run `/pickup` (`.claude/skills/pickup/SKILL.md`; in a claude.ai Project, follow it by hand): what's in flight, this account's Handoff inbox and whether its instructions are current. Again whenever the user hops accounts.
1. `docs/BRIEF.md`: what the game is and what the slice is.
2. The board (link in the README): what is active and who owns what.
3. The recipe for whatever you are about to touch: find it in `docs/recipes/INDEX.md` ("when you are about to..."). Work over one session follows `docs/recipes/staged-build.md`: MVP, the user tests, then a polish issue labelled `polish-due`, which the MVP thread must create.
4. `docs/ONBOARDING.md`: PC and cloud setup, money rules, model policy, access to set up. Skim it if you are new here.

## One home per fact
- Scope: `docs/BRIEF.md`. Changes only when the user has said yes.
- Decisions: `docs/DECISIONS.md`. Append one dated line; never rewrite.
- How-to and gotchas: `docs/recipes/`. At the end of a session, run `/reflect` to turn the session's snags and wins into gotchas there.
- Status: the board, and nowhere else. Don't write status into any file.
If you are about to write a fact that already lives somewhere, link to it instead.

## The board
- Linear: workspace ThePipster, team THE (https://linear.app/thepipster/team/THE/all), through the Linear connector. The Asana "Pip FF7" project is a read-only archive of M0 to M7 (DECISIONS, 2026-12-11). How-to and gotchas: `docs/recipes/board-and-tools.md`.
- One board: every open issue lives in the Linear project "Pip FF7", whose board is grouped by milestone (DECISIONS, 2026-12-11). Milestones M8 to M15 and the side track are that project's milestones, in order. A milestone's description holds its "Done when", which the user can check by looking or playing, and the milestones it needs. Its last issue is a ◆ sign-off owned by User. The Later sections and the Parking lot are Area labels on issues with no milestone.
- One milestone is active at a time: the first unfinished one. Only its issues and the side track's are Todo; work only on those. Future milestones hold Backlog issues as a plan, not to be developed; when a milestone becomes active, its issues are split and set Todo.
- An issue is one outcome. Its owner is its Owner label: User, Planning, Code, Cowork or Antigravity. Say what it's blocked by in its description.
- Before starting an issue, check nobody has claimed it, then set it In Progress and comment `Claimed — <agent> (account <nickname>, thread "<title>")`, so the user knows which app holds the chat. Never start without the claim: the other accounts' agents can't see your chat. While it's in progress, keep one baton comment on it (`docs/handover/TEMPLATE.md`), edited in place as each step finishes. A claim with no baton or comment for 12 hours has lapsed: any account may pick the issue up after reading what's there. When done, comment what you did and what you saw, then set it Done.
- Name the issue in the work: put its id (e.g. `THE-12`) in the branch name or PR title. Linear's GitHub link then shows the PR on the issue, and merging moves it to In Review, not Done. If the user has nothing to judge, set it Done yourself after the merge.
- Blocked on a person: comment the question and swap the Owner label to User.
- Need something from another account: a Handoff issue with that account's `For …` label (`docs/planning.md`, "Asking another account"). The user pastes at most one line across, never prompts.
- Work outside the active milestone: one Backlog issue in the Pip FF7 project, on the future milestone it belongs to, or with no milestone and the nearest Area label if it fits none. Don't develop it. Unsorted ideas and small things the active milestone might want: Area label Parking lot. Then carry on.
- One side track may run beside the active milestone: a named piece of work the user pulls from a Later area, as a milestone named "Side track: …" with a "Done when". It never gates a milestone. Pulling work in needs the user's yes and a `DECISIONS.md` line. When it closes, its open issues go back to no milestone, in Backlog, with their Area label.
- A milestone is finished only when the user has closed its ◆ sign-off issue, after seeing its "Done when". Before that, run `/housekeeping`. Then the next milestone becomes active and its issues are set Todo.
- Sign every comment with the agent and the account's nickname, e.g. `— Code, hsm`. How a session knows its nickname, and what the letters A, B and C in older comments mean: `docs/planning.md`, "Which account am I". No owner name or email: commits carry a `Claude-Session:` link, which opens only from the account that made them.

## Staying on course
- Asked for something outside the active milestone and the side track: say so once and ask whether to file it in a Later section, pull it into the side track, or swap the milestone. Then do what the user chooses.
- Changing direction (engine, art style, scope, the slice) is its own step that needs the user's yes: say what it invalidates, update the brief, log the decision and re-plan the board before any other work.

## Done means
You ran it, looked at the result, and said on the issue what you saw. For game work that means running the scene (Ziva's `run_scene`, with inputs if it needs walking) and looking at the screenshot, not just checking the code parses. For anything a person has to judge by eye or by feel, the issue goes to them (Owner label the user) instead of being set Done. When asking the user to check or pick visual things, show pictures (contact sheets, side-by-sides), not file names or ids.

## Commits
- Pull before you start. Commit and push when an issue's work is done, before setting it Done.
- Work goes straight to main, with no waiting for review, from every Claude account alike. A session working on its own branch, as cloud threads do, merges it into main itself (one squashed commit, or squash-merge its PR) once the game imports clean and a probe of what changed runs clean; in the cloud, see "cloud threads can get Godot from GitHub" in `recipes/godot.md`. The user pulls main and plays, and anything he doesn't like is reverted on his say-so. Merging isn't Done: an issue he has to judge by eye or feel is merged first, then still goes to him.
- A game change adds its review-list item in the same PR, or says `Review: none (why)` in the commit message (`docs/recipes/review-list.md`).
- A merge that changes the game also updates a recipe in `docs/recipes/` (a new one gets its row in `INDEX.md`), or says `Recipe: none (why)` in the commit message.
- Merge at once, with no Godot probe: changes only under `docs/` (plans, recipes, backups, handover notes). Merge when its own test or check passes: changes only to tools the game doesn't load (`tools/`, `.claude/`). Any session may merge another account's PR under these same rules; only Antigravity's drafts wait for the user (`docs/plans/antigravity-offload.md`).
- Build from main. If a job must build on unmerged work, its PR says "supersedes #n" and closes #n when it merges. Never leave a stack across sessions.
- If the import or the probe fails and you can't fix it, open a draft PR instead, say why in the issue's baton, and tell the user in one line. Never leave a draft without telling him.
- Artifacts follow main: after a merge that touches an artifact's source, its home account republishes it (`recipes/board-and-tools.md`, "Artifacts").
- Pip's Blender rig is never edited in place: work on a copy (save as a new .blend, or duplicate the armature), add clips and changes there, and leave the master untouched. On a copy it is no longer high-stakes (the user, 2026-12-20); bringing a result into `assets/` still follows the LFS rule below.
- High-stakes changes wait for the user's explicit yes before they reach main: editing Pip's master rig in place, LFS assets, rewriting `docs/DECISIONS.md` or the board, and deleting branches or files (beyond files the change itself replaces).
- One outcome per commit, and the message says the outcome. A DECISIONS line goes in with the doc it changes, never with unrelated work.
- Stage files by name after checking `git status`. Never `git add -A` or `git add .`.
- Nothing is left uncommitted at the end of a session: commit it, or say in the issue's baton what's left and why. Scratch scripts live in the repo (a `scratch/` folder beside the tool), never only in `/home/user` or `/tmp`.

## Money
- Cost out any paid job (RunPod time, Meshy credits, anything billed) before spending, and pause and ask if it heads past the agreed cap. RunPod pods always run under the watchdog and kill switch (`recipes/runpod-killswitch.md`). Meshy: only the new account, through the official connector (`ONBOARDING.md`, "Meshy").

## Save quota
- Screenshots you read: about 1,000 px on the long edge, cropped or tiled into one sheet. Logs from Godot runs go to a file; read only errors, warnings or the tail. Detail: `docs/recipes/godot.md`, "Save quota".

## Never
- Write or show Pip asleep. He rests his eyes and keeps a leaf in the air (`docs/recipes/pip-loops.md`).
- Commit `.blend` files, raw Flow output or secrets.
- Generate Pip. He comes from the Blender rig. The one exception is a cinematic too complex to stage in-engine, which Flow, or ComfyUI with a Pip LoRA, may make (DECISIONS, 2026-11-21 and 2026-11-24).
- Build ahead of the active milestone, or build tooling for later games.
