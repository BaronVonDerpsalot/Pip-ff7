# The Divide, played through on 30 Dec 2026

Three runs with button presses only (`docs/recipes/playthrough-bot.md`, "Playing The Divide"): in order, handles first, and with a save and
load after every step. All three reached Tad's bed and the morning after. The game's own checks pass too (`quest`, `folk`, `trouble`, `shop`,
and the way through to the Strand road). Mr Tolliver's counter no longer blocks the way in. Not judged: looks, sound, speed on the PC.

## Gets in the way
1. **The trail to the handle in the mud runs into a ledge.** A ditch crosses the harbour bottom at z 188. Tad's landing leaves Pip north of it at
   about (105, 170), and the trail crosses it at x 103 to 105, where he can't climb out. He can only get over west of about x 96, by the
   quay's foot (`scratch/divide_round2/mudway.tscn` measures it).
2. **A game saved up on the Leaning Fifteen loads at the start of the causeway.** `GreyTown.place_pip` says no to its stairs. Nettle's prop is
   got up there, so an autosave can land there too. Quest progress is kept.
3. **The trail takes no notice of rails** (`TownPaths`), which every town shares. It shows at both ends of the Winch Walk, about (93, 196) and (93, 199).
4. **Two of Tad's staging cues no longer match their reworded lines** (`tad_day.gd`, "It's a GOOD" and "Is it a GOOD"). In the second, Pip stays lying
   down while Tad talks to him on the bridge.
5. Minnow stands so near the Duchess's ferry landing that Talk goes to her instead of the ferry.

## Lines that don't add up
1. The gate comes down: "It's the closest they've stood in years." The cousins had soup together until the gate stuck, and the Sopwells' line is a week old.
2. After the harbour fills but before the gate comes down, the Archduke can still say his harbour has no water in it, and Captain Oakes that her boat is waiting in
   the mud. The Duchess's side can still say it's under water once it is drained. These lines only change when the bridge is down.
3. On the evening the bridge comes down, Pobble can already say somebody walked over it "this morning", and Captain Oakes that she went down to her boat "this morning".
4. Handles first: Dilly says "You're looking for one more handle" and tells him where it is before he has seen the levers. At the winch house he then asks where the handles went.

## Fixed the same day
All of the above, on the user's yes. The mud by the winch house now joins the harbour's; the trail keeps off rails and fences (`TownGuide.barred`); a save up on a
tenement holds (`GreyTown._on_a_climb`); Tad's cues match his lines; the Duchess and Minnow wait north of the ferry. What people say about the water goes by the
quest (`DivideFolk.stale`), with new lines for the cousins while the harbour is empty and once it is full. Played through again three ways, all to the end.
**The mud was changed in `data/town_maps/divide.json` and `maps/divide_try.json`, not in the user's own drawing**: a fresh bake from his map needs "Mud by the winch house" drawn up to z 178 again.
