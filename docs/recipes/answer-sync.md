# Recipe: her answers, synced

Every answer Canon keeps (`canon-questions.md`, and Nanny Thrupp's in `her-canon.md`) can go to a private Google Sheet of the user's, and each of her devices learns
what was picked on the others. The user's yes: 2027-01-02. Why, and what the answers are for: `../plans/her-choices.md`. Code: `scripts/answer_post.gd`; the sheet's
script: `tools/answer_post/post_box.gs`.

**A copy that hasn't been set up sends nothing.** The repo and the update files are public, so the address and the password are never in them, in an issue or in a chat that others
see. They are pasted in once on each device and kept in its `user://post_box.cfg`, not in a save.

## Make the post box (once, the user, on a computer)
1. Make a new Google Sheet and call it "Pip's post box".
2. In it: Extensions, then Apps Script. Delete what is there, paste in all of `tools/answer_post/post_box.gs`, and save.
3. Pick `setUp` beside Run, and press Run. Google asks for permission, and may say that it hasn't checked the app: it is your own, so Advanced, then go on.
   The log at the bottom shows the password.
4. Deploy, New deployment, type Web app. Execute as: Me. Who has access: Anyone. Deploy, and copy the address (it ends in `/exec`).
5. The setup line is `pip-post <address> <password>`, with a space between each. Keep it somewhere private.

"Anyone" means that the game can call it without signing in to Google. Without the password it says no, and the sheet itself stays private.

## Set up a device (once each)
Copy the setup line on that device, open the game, and tap or click Pip's name on the title seven times, quickly. "Post box set up." shows in the top right corner.
On a computer that has been played on before, everything in `the_minutes.txt` is posted too.

## What is in the sheet
- **Answers:** when, which device, who asked, the question, her answer, its tag and the chapter. Nothing else is sent, and no name.
- **Where she is:** the place and chapter each device last saved in. A rewrite leaves alone whatever she has seen.
- Delete a row and the other devices forget that answer the next time they start. That is how to take out the user's own test picks.
- Claude reads it through the Drive connector. The sheet itself (times, devices, where she is) never goes into the repo or onto the board. Only an answer the user has
  confirmed does, as a fact on `../plans/her-answers.md`.

## How the answers count
- `canon:crate=all` and `{canon:crate}` go by this save's answer, else the newest from any of her devices.
- `canon:crate` and `!canon:crate` go by this save only. They decide whether to ask, so a new game still asks her everything.
- A cutscene's answer: `canon:tale_tidesend_crab` looks on the other devices too. `flag:tale_tidesend_crab` is this save only.
- It fetches when the game starts. Her save is not synced, only her answers.

## Checks
- `python3 tools/run_tests.py answer_post canon`: against a pretend post box that answers as Google does, with a redirect.
- `xvfb-run -a godot --path . res://scratch/answer_post/taps.tscn`: the seven taps.

## Gotchas
- (2027-01-02) After changing the script, use Deploy, Manage deployments, edit, New version. A new deployment has a new address, and every device would need the new line.
- (2027-01-02) **Not yet tried against the real Google or on a real phone.** Delete this line once both have worked.
- (2027-01-02) A static function can't be called `_get` or `_set`: Object has those, and every script that leans on the class stops compiling.
