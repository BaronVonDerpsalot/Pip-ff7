# Pip on the Xbox

Card: Linear, "Get Pip running on the Xbox". Not part of the active milestone. From m35's work of 31 Dec 2026, written down 1 Jan 2027.

## Plan
1. Web build in Edge on the console. Done: it ran out of memory.
2. A much smaller web build. Done: same.
3. A test app in dev mode (draft PR 1062), to see whether an app set as a **Game** gets more memory than Edge. Built, never run. **Next.**
4. If it does, wrap Pip up as a proper dev mode app. If not, wait for Godot's own Xbox support (expected some time in 2027, for developers Microsoft approves).

## What is known
- Both web builds (471 MB, and 113 MB with The Divide only) died in Edge with a memory error. On a desktop they peaked at about 1.7 GB and 0.8 GB, so shrinking further is not the answer.
- Microsoft lists 1 GB for an app and 5 GB for a game. Whether the browser part inside an app shares the 5 GB is what the test app is for. No Xbox memory or speed figures exist yet.
- Two attempts by others to run Godot directly as a dev mode app did not get a game to start. A Unity port was advised against: it means rewriting all the code.
- The user's console already has dev mode. The web builds and the server script are only on the user's PC, in `builds\xbox`.

## Running the test
The package is the `pip-probe` artifact of [this run](https://github.com/BaronVonDerpsalot/Pip-ff7/actions/runs/53003377393) (GitHub drops it on 14 Jan 2027; a re-run of the "Xbox probe" workflow makes another).

1. On the PC, download and unzip it.
2. Put the Xbox in Dev Mode, turn on Remote Access in Dev Home, and open the `:11443` address it shows in the PC's browser.
3. Under **My games & apps > Add**, give it the `.msix`, the `.cer` if asked, and everything in `Dependencies\x64`.
4. In Dev Home, highlight **Pip probe**, press View, **View details**, and set **App type** to **Game**.
5. Run **Memory test**, then **Speed test**.
6. On the PC, open `builds\xbox\Play on Xbox.bat` and leave it running. Type the PC's address into the app, then try **Small Pip** and **Whole Divide**.
7. Photograph the text after each one.
