# Recipe: the Floating Market's insult game (a grey test)

What it's for and the lines: `docs/plans/floating-market-insults.md`. How a line is written and judged: the `market-insults` skill. The card is THE-428.
Open it from Review (289 from the start, 290 straight to Mortlake) or F1, Minigames and fights. The pause menu is the way out.

- `scenes/grey/insult_market.tscn` is a `MinigameArena` running `scripts/minigames/insult_market.gd` (a `StageGame3D`). It stands alone: nothing in
  the story or the map leads to it, and nothing is kept when you leave.
- **Lines he has kept** live in `data/minigames/insult_bank.json`: each comeback, who it's about (`by`) and which stall shouts it (`at`), then each stall's
  boasts with the one that wins (`win`), others that fit too (`also`) and ones never to offer beside it (`never`: they'd be a fair answer as well).
  Put a line in only when it is marked ✓ in the plan. Everything said round them is in `lines/insult_market.txt`.
- **The rules** are in `insult_round.gd` and know nothing of the scene: three wins beat a stall, three misses lose it; Mortlake is seven and two.
  `offer()` always gives four real insults with exactly one that fits: up to two are about the same person but not what they just said.
- **Nobody gets stuck.** If Pip has no answer to a boast, the stallholder teaches him it, for no miss.
- **A new line has to be ruled out everywhere else.** Read each boast against every comeback about that stall; where a second one would be a fair
  answer, list it in that boast's `never`, or a good answer is marked wrong.
- **The ramp** is `stage()`, by stalls beaten: 0 to 1 cautious, 2 to 4 warm, 5 up brilliant. It sets where he stands, which way he's turned, his
  size, and which lines he says before and after.
- **`insult_picker.gd` must not join the group `dialogue_box`**: Firefly and others cast everything in it to `DialogueBox`.
- **Check it:** `tests/test_insult_market.gd` (`only=insult`) has a bot beat everybody, and prints how often blind guessing wins (about 17 in 100).
  For pictures, run the scene with `-- --shot=<folder>`.

## Left out until there is a model or a move for it
Mr Quillon's huge nose (three lines) and moustache, and his sneeze. Dolores's shawl, and her sitting down. Florian's wink, smile and tight trousers.
Clement eating. Mortlake's beak line, which is the nose line turned round. All the maybes. Sore spots, except the Haddows' ("both or neither").
