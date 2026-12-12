# Branch picker (Windows PC)

Double-click `tools/branch-picker/pick-branch.bat` in the PC clone. It fetches, lists remote branches (main first, then newest activity, with last commit date and subject), and loads the one you pick. Enter alone picks main; `a` shows all, `q` quits.

What it does, in order: sets `pull.rebase=true` and `rebase.autoStash=true` in the clone's local config; stashes uncommitted changes (including new files) under a `branch-picker <time>` label; checks out the branch (creating a tracking branch if needed); rebases it onto its remote tip; pops the stash; prints the branch and commit; offers to open the Godot editor (same lookup as `tools/build/build.bat`, but the non-console exe).

Safety: nothing is ever discarded. If the stash pop conflicts, the script stops, says so, and the changes stay in `git stash list`. A half-done rebase or merge makes it stop before touching anything.

Gotchas:
- Written in Windows PowerShell 5.1 and ASCII only; keep it that way.
- First written from a cloud thread with no Windows machine to hand, so first run on the PC is the real test. Fix and record here what that shows.
