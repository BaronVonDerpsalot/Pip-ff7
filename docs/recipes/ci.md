# Recipe: CI on GitHub Actions

What runs on GitHub by itself, where to see it, and how to change it. Why it only reports: `DECISIONS.md`, 2026-12-10.

## What runs
- **Tests** (`.github/workflows/tests.yml`): every push to any branch. Gets Godot 4.7.2, imports the project twice, runs `tests/run_tests.tscn` (the same smoke tests as `recipes/godot.md`). The run's summary page lists each PASS and FAIL. About 5 minutes, most of it the first import.
- **Builds** (`.github/workflows/builds.yml`): pushes to main that touch the game, meaning anything except `docs/`, `tests/`, `tools/` (but `tools/build/` counts), `*.md` and `tests.yml`. Runs `tools/build/build.sh` and keeps two artifacts on the run's page: `pip-ff7-web-<sha>` (unzips to `index.html` and friends, as itch.io and `tools/build/web_to_artifact.py` want) and `pip-ff7-windows-<sha>` (`Pip FF7.exe`). Then it plays the Windows build and goes red if anything is missing (`tools/build/check_build.py`, `delivery.md`). Older builds' artifacts are deleted at the end of each run, and any left expire after 7 days.
- **Updater on Windows** (`.github/workflows/updater.yml`): only when the updater or its tools change. Builds a gift copy on a real Windows machine and tries good and bad updates on it (`updates.md`). Uploads nothing.
- Both can also be started by hand from the Actions tab ("Run workflow"), on any branch. A build started by hand also deletes main's last build, since only the newest pair is kept.
- `.github/actions/godot/action.yml` downloads Godot and only the templates the presets use from the godot-builds GitHub release, checks them against `SHA512-SUMS.txt`, and caches both.

## Rules it keeps
- **Reports, never blocks.** No branch protection, no required checks. Every account pushes straight to main; a red cross is a note, not a gate. Don't add required checks without the user's yes.
- **Cheap on minutes.** The repo is public, so GitHub's own runners cost nothing, but they still queue and take time. Tests run everywhere; builds only on main, path-filtered. A newer push to the same branch cancels the older run.
- **No LFS.** Checkout uses `lfs: false`. The repo has no LFS files today, and fetching `.ogv` loops would burn the ~1 GB/month free LFS bandwidth. If a test ever needs an LFS file, fetch only that path (`git lfs pull --include=<path>`) and say why in the workflow.
- **The phone link isn't CI's job.** CI can't publish a Claude artifact. A thread that republishes it builds with `tools/build/build.sh` and runs `tools/build/web_to_artifact.py` as in `recipes/delivery.md` (see the gotcha on downloads below). The user can download either build from the run's page on github.com (Actions, Builds, the run, Artifacts).

## Changing it
- New tests need nothing here: any `tests/test_*.gd` is picked up.
- When Godot is upgraded, change `GODOT_VERSION` in both workflows. The cache keys include the version, so the new one downloads once.
- If a slice change needs a new folder in the build, it's the export presets that change (`recipes/delivery.md`), not CI.

## Gotchas
- **A screen that starts Pip inside an exit hung the whole test run** (2026-12-10, CI): Pip walked straight out, `ScreenChanger` swapped the scene tree, the test runner went with it, and Godot never quit. `test_screens.gd` now fails that case and holds exits shut while the screen runs, and the workflow wraps the run in `timeout 15m`. When a test run seems to hang, look for "data.tree is null" in its log.
- **Bulk screens could put Pip in the bottom exit strip** (2026-12-10, CI): `tools/screens/build_bulk.py` started Pip at the walk area's 75th-percentile row, which on screens walkable to the bottom edge fell inside the bottom exit (y 1024 and down). It now picks from rows above that strip. Four interiors and two side screens had their start moved onto their `bottom` entry.
- **Workflow-level `env` can't use the `runner` context** (2026-12-10, CI): `GODOT` is built from `github.workspace` instead, putting Godot next to the checkout.
- **A cloud thread can't download CI artifacts** (2026-12-10, CI): `gh api .../actions/artifacts/<id>/zip` redirects to `productionresultssa*.blob.core.windows.net`, which the cloud environment's network policy refuses (403 from the agent proxy), and `gh api .../actions/caches` is refused by the proxy too. When a thread needs a build, run `tools/build/build.sh` itself (about 3 minutes with Godot from GitHub), unless that host has been added to the environment's allowed domains.
- **Reading CI from a cloud thread** (2026-12-10): `gh api repos/.../actions/permissions` is refused by the proxy, but `commits/<sha>/check-runs`, `check-runs/<id>/annotations` and `actions/jobs/<id>/logs` read fine. CI checks out without LFS (the repo has no LFS files; the LFS quota is 1 GB a month), and exports need only the web_nothreads and Windows x86_64 templates. Edit the existing workflows rather than adding new ones.
