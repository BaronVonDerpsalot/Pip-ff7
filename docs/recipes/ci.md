# Recipe: CI on GitHub Actions

What runs on GitHub by itself, where to see it, and how to change it. Why it only reports: `DECISIONS.md`, 2026-12-10.

## Run them yourself
- **Getting a cloud thread ready:** `tools/cloud_setup.sh` (add `--templates` to export builds) fetches Godot to `../godot/godot`
  and starts from the import GitHub keeps for main, so it takes about a minute in place of five. Then `export GODOT=$PWD/../godot/godot`.
- **Tests:** `python3 tools/run_tests.py`, or `python3 tools/run_tests.py screens ui` for the files with those words in their names.
  Each test file gets a Godot and a `user://` of its own, four at a time (all of them: under four minutes), so real saves are never touched. It works on the PC too.
- **Probes:** `python3 tools/run_tests.py --probes`, or name some: `--probes save guide`. `--probes --list` says what each checks
  and how long it takes. `--bot` plays Wickwater's story and the Prologue in four stretches side by side, about six minutes.
- While working, run only what your change touches. GitHub runs the rest on the push.

## What runs
- **Tests** (`tests.yml`): every push to any branch, unless it changes only `docs/` and `.md` files. About 4 minutes. The run's
  summary page lists each PASS and FAIL, failures first.
- **Builds** (`builds.yml`): pushes to main that touch the game, meaning anything except `docs/`, `tests/`, `tools/` (but `tools/build/` counts), `*.md` and the other workflows. Runs `tools/build/build.sh` and keeps two artifacts on the run's page: `pip-ff7-web-<sha>` (unzips to `index.html` and friends, as itch.io and `tools/build/web_to_artifact.py` want) and `pip-ff7-windows-<sha>` (`Pip FF7.exe`). Then it plays the Windows build and goes red if anything is missing (`tools/build/check_build.py`, `delivery.md`). Older builds' artifacts are deleted at the end of each run, and any left expire after 7 days.
- **Nightly probes** (`probes.yml`): the probes and the bot, on main at 02:23 UTC, and when the list or the workflow changes.
- **Import cache** (`import-cache.yml`): when `assets/` changes on main, puts the import on the `import-cache` release for
  `tools/cloud_setup.sh`. That release isn't a game and has nothing to do with Christine's `gift-updates`.
- **Updater on Windows** (`updater.yml`): only when the updater or its tools change. Builds a gift copy on real Windows machines, tries good and bad updates on one and plays a patched game on the other (`updates.md`). Uploads nothing.
- All can also be started by hand from the Actions tab ("Run workflow"). A build started by hand also deletes main's last build, since only the newest pair is kept.
- `.github/actions/godot` downloads Godot and only the templates the presets use from the godot-builds GitHub release, checks them against `SHA512-SUMS.txt`, and caches both. `.github/actions/import` imports the project, starting from an earlier run's.

## Rules it keeps
- **Reports, never blocks.** No branch protection, no required checks. All accounts push straight to main; a red cross is a note, not a gate. Don't add required checks without the user's yes.
- **Main gets its verdict.** On a branch a newer push cancels the older run. On main a run that has started finishes, and of those waiting only the newest runs.
- **Minutes are free** while the repo is public. If it goes private again, runs come out of the monthly minutes: drop the nightly first.
- **No LFS.** Checkout uses `lfs: false`. The repo has no LFS files today, and fetching `.ogv` loops would burn the ~1 GB/month free LFS bandwidth. If a test ever needs an LFS file, fetch only that path (`git lfs pull --include=<path>`) and say why in the workflow.
- **The phone link isn't CI's job.** CI can't publish a Claude artifact. A thread that republishes it builds with `tools/build/build.sh` and runs `tools/build/web_to_artifact.py` as in `recipes/delivery.md` (see the gotcha on downloads below). The user can download either build from the run's page on github.com (Actions, Builds, the run, Artifacts).

## Changing it
- **Every bug the user or Christine finds becomes a check** (the user, 2027-01-02): the fix brings a test or probe that fails without it, in the same PR, so it can't quietly come back. What only an eye can
  judge gets a spot in the district's photo set instead (THE-484).
- **A check has to earn its place** (the user, 2027-01-02). One that fails when nothing is wrong gets fixed the first time. If it does it again, propose dropping it, and say what it has caught so far; it goes on
  the user's yes. Never quietly switch one off to get a green run.
- New tests need nothing here: any `tests/test_*.gd` is picked up. One that takes over half a minute goes in `SLOW` in `tools/run_tests.py`, so it starts early.
- **A new probe that judges itself goes in `PROBES`** in `tools/run_tests.py`, or it goes stale unseen. It needs no window, prints `PASS` and `FAIL` lines, and quits by itself.
- When Godot is upgraded, change `GODOT_VERSION` in every workflow, and the version in `tools/cloud_setup.sh`. The caches are named by version, so each is made again once.
- If a slice change needs a new folder in the build, it's the export presets that change (`recipes/delivery.md`), not CI.

## Gotchas
- **A screen that starts Pip inside an exit hung the whole test run** (2026-12-10, CI): Pip walked straight out, `ScreenChanger` swapped the scene tree, the test runner went with it, and Godot never quit. `test_screens.gd` now fails that case and holds exits shut while the screen runs, and the run is time-limited (`timeout-minutes` in `tests.yml`, `TEST_LIMIT` per file in `tools/run_tests.py`). When a test run seems to hang, look for "data.tree is null" in its log.
- **Bulk screens could put Pip in the bottom exit strip** (2026-12-10, CI): `tools/screens/build_bulk.py` started Pip at the walk area's 75th-percentile row, which on screens walkable to the bottom edge fell inside the bottom exit (y 1024 and down). It now picks from rows above that strip. Four interiors and two side screens had their start moved onto their `bottom` entry.
- **Workflow-level `env` can't use the `runner` context** (2026-12-10, CI): `GODOT` is built from `github.workspace` instead, putting Godot next to the checkout.
- **A cloud thread can't download CI artifacts** (2026-12-10, CI): `gh api .../actions/artifacts/<id>/zip` redirects to `productionresultssa*.blob.core.windows.net`, which the cloud environment's network policy refuses (403 from the agent proxy), and `gh api .../actions/caches` is refused by the proxy too. When a thread needs a build, run `tools/build/build.sh` itself (about 3 minutes with Godot from GitHub), unless that host has been added to the environment's allowed domains.
- **Reading CI from a cloud thread** (2026-12-10): `gh api repos/.../actions/permissions` is refused by the proxy, but `commits/<sha>/check-runs`, `check-runs/<id>/annotations` and `actions/jobs/<id>/logs` read fine. CI checks out without LFS (the repo has no LFS files; the LFS quota is 1 GB a month), and exports need only the web_nothreads and Windows x86_64 templates. Edit the existing workflows rather than adding new ones.
- **A kept `.godot/` isn't the whole import** (2026-12-25): importing some models writes their pictures beside them, not in git. With only `.godot/` kept, Godot thought `mega_lolly.glb` was done and couldn't open it, so the credits failed to load. `tools/import.sh --pack` keeps those files too.
- **Probes nobody runs go stale** (2026-12-25): of 25 that judge themselves, four failed on a healthy game: one no longer parsed, three expected something that had changed since. A fifth had found a small real fault nobody had read. Hence the nightly run.
- **Left out of the nightly on purpose** (2026-12-25): the old Lantern Market test square's probes (Wickwater replaced it; several never finish), `--residency` (never finishes headless) and `debug_menu_probe` (the debug menu's first page has 22 rows and no longer fits without scrolling).
- **`test_scenes` fails on missing dev log sounds** (2026-12-23): `git checkout -- assets/devlog` after an import undoes part of it. Import again before running the tests.
- **Don't add `--fixed-fps` to the tests** (2026-12-23): the music and hit-stop ones need real time and fail. Probes are fine with it.
