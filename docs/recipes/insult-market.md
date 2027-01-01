# Recipe: the Floating Market's insult game (a grey test)

What it's for and the lines: `docs/plans/floating-market-insults.md`. How a line is written and judged: the `market-insults` skill. The card is THE-428.
Open it from Review (289 the lesson, 330 building your own, 290 Mortlake) or F1, Minigames and fights. The pause menu is the way out.

**Why it is like this.** The first go had Pip collect insults by standing at boats, and the user found it a slog: "I think we need a faster way for
pip to tap into his inner sass. One decent 3 parter lesson from the first keeper, and then pip's making up his own. That way there's no need to wait to
be gifted an insult". Asked whether the player builds them from bits: "ooh nice! Interesting concept! Let's try :)" (both 2027-01-01). So nothing is
ever collected, and a bad insult is the player's own doing.

- `scenes/grey/insult_market.tscn` is a `MinigameArena` running `scripts/minigames/insult_market.gd` (a `StageGame3D`). It stands alone: nothing in
  the story or the map leads to it, and nothing is kept when you leave.
- **An insult is three bits,** and so is the lesson: look (the opening: "You walk like"), like (the picture: "someone's told you there's a step"), land
  (the ending: "and won't say where"). Each bit that is right is a laugh. Six laughs beat a stall, ten beat Mortlake. One laugh or none is a dud:
  three duds lose a stall, two lose Mortlake. The rules are in `insult_round.gd` and know nothing of the scene.
- **The bits** are in `data/minigames/insult_bank.json`. Most are kept lines cut in three. A picture is a whole clause that can follow "like", an ending
  starts with "and" or "by", so any three make a sentence. Keep to that and the bad ones stay funny.
  - `suits`: the openings a picture goes with. Leave one out and a fair pick is marked wrong, so be generous.
  - `also` on an ending: other pictures it ends well, which count too.
  - `tail: "stop"`: the picture is finished, and the right ending is "(leave it there)".
  - `thing`: what a baffled stallholder asks about. "Where does the GOOSE come into it?"
- **Whole kept lines** that don't cut up are each stall's `run`: when a stall gives in Pip goes off on one and answers by himself, one line when he's
  cautious, two when he's warm, three by the end. That, where he stands and what he says is the ramp (`stage()`, by stalls beaten).
- **Most talk is said over heads** (`_aloud`), goes by itself, and Talk hurries it. A box that waits for a press between insults is what made it slow.
- **`insult_picker.gd` must not join the group `dialogue_box`**: Firefly and others cast everything in it to `DialogueBox`.
- **Check it:** `tests/test_insult_market.gd` (`only=insult`) has a bot beat everybody, and prints how often blind guessing wins (about 27 in 100).
  For pictures, run the scene with `-- --shot=<folder>`.

## Left out until there is a model or a move for it
Mr Quillon's huge nose (three lines) and moustache, and his sneeze. Dolores's shawl, and her sitting down. Florian's wink, smile and tight trousers.
Clement eating. Mortlake's beak line, which is the nose line turned round. All the maybes. The sore spots.
