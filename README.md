# Pip FF7

A short game for Christine starring Pip, on FF7-style painted screens. Built in Godot 4.7.

- What the game is and what the slice is: [docs/BRIEF.md](docs/BRIEF.md)
- Decisions: [docs/DECISIONS.md](docs/DECISIONS.md)
- How each pipeline works, and gotchas: [docs/recipes/](docs/recipes/). Making builds and the itch.io link: [docs/recipes/delivery.md](docs/recipes/delivery.md)
- Switching branches on the PC: double-click `tools/branch-picker/pick-branch.bat` ([docs/recipes/branch-picker.md](docs/recipes/branch-picker.md))
- Rules for agents: [CLAUDE.md](CLAUDE.md)
- Status and what's next: the Linear board (workspace ThePipster, team THE), https://linear.app/thepipster/team/THE/all. The old Asana board is a read-only archive of M0 to M7.

Status lives only on the board.

## Setup
1. Install **Godot 4.7.2** (the standard build, not .NET): https://godotengine.org/download/archive/ (4.7.2-stable).
2. Install **Git LFS** (https://git-lfs.com) and run `git lfs install` once, before cloning. Video loops (`.ogv`) go through LFS. No screen uses one at the moment (they move by shaders), but once one does, without LFS it comes down as a small pointer file and that screen shows black.
3. Clone this repo and open `project.godot` in Godot. The first open imports the art, which takes a minute.
4. Press **F5**. Pip starts on the marsh screen. Move with the left stick, d-pad, arrows or WASD. L3 or Shift toggles running; a gentle push of the stick, or holding C, creeps. Pad A, E, Space or Enter talks to a villager nearby. Pad X or Q farts. F shows the walk area. F3 (pad Back) cycles Pip's look between live 3D and his old sprites, for checking.

For AI agents (optional): install **Ziva** in Godot from https://ziva.sh, sign in to Ziva in its dock (the free plan is enough), then connect it to Claude Code from Ziva's settings ("Ziva as an MCP server"). Its addon folder stays out of git, so each person installs it themselves. Open Claude Code sessions in this repo folder so `CLAUDE.md` and the project's skills load: `/reflect` at the end of a session, `/housekeeping` when a milestone closes, `/occlusion` to hide Pip behind things on a new screen (`/layering` in Affinity only for the odd shape it misses). The GitHub CLI is optional, since the GitHub connectors cover PRs and issues: `winget install GitHub.cli`, then `gh auth login` as the account that owns the repo.
