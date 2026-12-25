# The baton

The one comment every Linear issue in progress carries, so any account can pick the work up cold. Rules: `docs/planning.md`, "Handover and wind-down".

- One baton per issue, **edited in place** (`python3 tools/status/board.py baton THE-12 baton.md`, or `save_comment` with its id), never a new comment each time. Its first word is `Baton` so `/pickup` finds it.
- Update it whenever a checklist step finishes, not only at the end: quota can end a session without warning.
- When the work stops with something left, release the issue: `docs/planning.md`, "Releasing".
- Long material (a survey, a pile of answers) goes in a merged doc under `docs/` and the baton links it. Never leave knowledge only on an unmerged branch.
- Names: "the user", never the owner's names, and sign it with the agent and the account's nickname.

```
Baton — <agent>, account <nickname>, thread "<thread title>", <date time UTC>

Done
- <what, with proof: PR link or commit, what you ran and saw>

Recipes: docs/recipes/INDEX.md (find the one for this work); staged work: docs/recipes/staged-build.md
Stage: <MVP | test | polish | n/a>  Polish issue: <THE-n, label polish-due | n/a>

Left (in order)
1. <step> — next action: <exact command, file or tool call>
2. ...

Where things are
- Branch / PR: <branch>, <PR link> (<merged | open: why>)
- Outside git: <artifact links, pod paths, project files, anything that isn't in the repo>

The user decided (his words, logged in DECISIONS?)
- "<quote>" — <logged / not logged yet>

Working defaults (mine, not his)
- <setting and why>

Unverified
- <what you believe but didn't check>

Waiting on the user
- <question, and where it was asked (decision card in account <nickname>, PR comment...)>

Don't touch
- <anything a tidy-up might wrongly delete>
```
