# Colab from a cloud thread

Google's official command line tool, `google-colab-cli` (Linux and macOS only, so not the user's Windows PC). THE-410.

## Once per Claude account: the sign-in
1. The user opens https://colab.research.google.com/github/BaronVonDerpsalot/Pip-ff7/blob/main/tools/colab/sign_in.ipynb, runs the cell, signs in and pastes the code back **into the notebook**.
2. He saves the printed `COLAB_TOKEN_B64=...` line as an environment variable in the project's cloud environment settings. A new session picks it up.

The token reaches Colab, his name and email. Not Drive, not other Google Cloud services. Never put it in the repo, chat, project files or memory. Revoke: https://myaccount.google.com/permissions.

## Each session
```
tools/colab/setup.sh          # installs the tool, writes the token
colab sessions                # anything left running?
colab usage                   # credits and burn rate
colab new -s pip --gpu T4     # or L4
colab exec / upload / download / install   (see `colab help <command>`)
colab stop -s pip             # ALWAYS: a running session burns credits
```
- About 80 credits a month. Cost a job before starting it and keep trials short (CLAUDE.md, "Money").
- The "no keyring" warning on every command is harmless: the token is read from `~/.config/colab-cli/token.json`.
- `colab drivemount` and `colab auth` wait for typed input, and Drive is left out of the token anyway. Move files with `upload`/`download`, or download models on the machine.
- A Colab machine is wiped when it stops: ComfyUI and its models are set up again each time.
- Not yet tried with a real sign-in (30 Dec 2026): the narrow token against Colab, the runtime hosts through the cloud proxy, ComfyUI. Update this when tried.
