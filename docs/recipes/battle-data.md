# Battle data: foes, groups, farts, items, Firefly's moves

How the battle's content is stored (THE-148). Adding a foe, a group, a fart or a move is a data file and never touches code, unless it needs an effect the code doesn't know yet (see "Effects", and write those down for Code to build). The loader is `scripts/combat/battle_data.gd` (`BattleData`); `tests/test_battle.gd` checks every file against this page, so run the tests after editing. Design: `docs/plans/battle-design.md`.

All files are JSON under `data/battle/`. Numbers like `[20, 26]` are a damage range, low then high. Anything marked "optional" can be left out.

## Foes: `data/battle/foes/<id>.json`
The file name is the id (`murk_blob`). Fields:

| Field | Meaning |
|---|---|
| `name` | Shown in the battle. |
| `tags` | Optional list. `murk`: Firefly's Glow and Flash hurt it much more. |
| `look` | `{"model": "res://….glb"}` for a static model drawn as the murk blob is, or `{"kit": "<creature>"}` for a rigged kit creature (it then plays shared clips); a kit one may add `"swirl": true` for spiral eyes. |
| `size` | `height` (in Pip-heights), `scale` (how big it is drawn in the battle; about 1.5), `frame` (viewport pixels: 400, or 640 for a tall foe). |
| `hp` | Health. |
| `atb`, `atb_angry` | Seconds for its time gauge to fill, normal and once angry. Smaller is faster. |
| `angry_at` | It gets angry (quicker, its `angry_weight`s apply) below this fraction of its health. 0 means never. |
| `sleep_resist` | 0 to 1, the chance a Snoozer misses. |
| `hypnotised` | Optional `true`: a villager under the murk's spell. A strong smell or a Flash can free it, which ends the fight without a knockout. |
| `moves` | List of moves, below. |
| `rewards` | `exp`, `pebbles`, `drops` (a list of `[item id or keepsake name, chance]`). An item id from `items.json` goes in the bag; any other name is a keepsake. A hypnotised foe may add `freed` and `beaten` blocks (`exp_scale`, `items`, `note`). |
| `intro` | The line when it appears (a group can override it). |
| `freed_line` | Optional, what a freed foe says. |
| `blurb` | One line for the battle lab's list. |

A move: `name`, `dmg` (range; `[0, 0]` for none), `hit` (chance 0 to 1), `weight` (how often it's picked, among the foe's moves; 0 means only ever used as a follow-up), optional `angry_weight` (the weight once it's angry), `kind`, and optionally `effect`, `chance` (of the effect), `clip` (a kit clip: `punch`, `slash`, `stomp`, `knock_down` and so on), `reach` (how far it lunges, pixels) and `big` (a heavy hit: the screen shakes).
- `kind`: `lunge` runs at its target; `cast` stays put and puffs; `spit` is a short lunge with a puff; `swell` readies its `next` move (named, another move in the list) for its following turn, and a Squeaker pops it.
- Foe `effect` (on Pip): `sleepy` (his gauge stops), `hypno` (his turns play themselves), `stinky` (loses health over time), `fp` (takes FP), `murky` (his Bonk misses more).
- A foe may pick Firefly as its target (she loses Light, not health); effects only land on Pip.

## Groups: `data/battle/groups/<id>.json`
One to three foes fought together (`MAX_FOES`). Fields: `name`, `foes` (foe ids; repeat an id for two of a kind), `can_run` (`false` for set pieces), optional `intro` (replaces the foes' own line), optional `backdrop` (an area folder name from `assets/combat/backdrops/`; otherwise the screen's area). A single foe is a group of one. Overworld zones and screens refer to groups by id.

## Pip's farts: `data/battle/farts.json`
A list, shown in order. Fields: `id`, `name`, `cost` (FP, fart points), `target` (`one`, `all` foes, or `self`), `effect`, `dmg`, `help` (the line at the top of the screen), `learned`, `combo` (required: presses from `left`, `right`, `up`, `down`, `talk`, `fart`, `cancel`, separated by spaces, the last one `talk`).
- `learned`: `start` is known from the first fight; anything else (a story beat, say `wickwater`) is known once the game flag `fart_<id>` is set (`GameState.set_flag`). The battle lab knows them all.

## Items (frozen treats): `data/battle/items.json`
`id`, `name`, `count` (how many the battle lab starts with), `help`, optional `target` (`foe` for thrown ones), and one or more effects: `heal` (HP), `fp` (FP), `light` (Light), `relight` (raise a dim or low Firefly to this fraction of her Light, which brings her back), `cure` (list of `stinky`, `sleepy`, `hypno`, `murky`), `revive` (Pip comes back with this fraction of his health; Firefly uses it from her list while he is down), `everything` (full HP, FP and Light), `buff` (`haste`, `protect`, `regen` in seconds, `power` true for a harder next fart), `throw` (`slow` or `stop` in seconds, on a foe). `BattleData.problems()` checks the keys.

## Firefly's moves: `data/battle/firefly_moves.json`
`id`, `name`, `cost` (Light), `target` (`one` foe, `all` foes or `pip`), `effect`, `help`, `learned` (as for farts, with the flag `glow_<id>`), and `dmg` (range; `dmg_murk` is the range against `murk`-tagged foes) or `heal` (range).

## Statuses: `data/battle/statuses.json`
**Names are the ones most games use** (Blind, Poison, Slow, Haste), so nobody has to learn a new word; the jokes go in the sentences (DECISIONS, 2026-12-28). The ids are older (`murky` is Blind, `stinky` Poison, `sleepy` Stun, `hypno` Confuse, `swelling` Charging, `stopped` Stop, `bubble` Shield) and never shown: the fight takes every name from this file (`TurnFight._called`). Pip gets Stun where a foe gets Sleep, since he never sleeps.

Every word a player might not know (Blind, Charging, FP, the TIME bar), for the card that explains it and for the fight notes on Y. `id`, `name`, `kind` (`pip`, `foe`, `good` or `basics`), `what` (what it does), `out` (how it ends or what to do; `{turns}` becomes its length in Pip's turns) and `short` (one line). A status that lands on Pip needs a `short`; `BattleData.problems()` checks.
- The first time one ever lands it stops the fight for a card. After that its `short` shows at the top of the screen (`TurnFight._explain`).
- Those told are kept with the options (`GameSettings.fight_cards`), so losing, loading or a review jump doesn't bring a card back; New game does. The older flag `battle_told` still counts.
- **To see one without waiting for luck:** while reviewing (or with the debug things unlocked), A on its row in the fight notes makes it happen, card and all (`TurnFight._make_happen`). A review item can also set the flag `battle_opens_with` to a move's name (`"Murk spit"`): the first foe to move does it, and it lands on Pip.

## Whether foes wait
`GameSettings.battle_pace`: 0 foes wait while any fight window is open (the default), 1 only once a list is open (farts, items, a target), 2 never. In Options, and the first row of the fight notes.

## How hard a fight is
The ten steps are in `../plans/battle-design.md`, section 8. Measure a group with
```
godot --headless --fixed-fps 30 --path . res://scratch/battle/balance.tscn -- --groups=road_blob_and_pups,road_lone_blob --runs=30 --level=1
```
A fight's own scales go in `encounters.json`, then `tools/battle_roster_build.py`. Pictures and checks of the cards and notes: `scratch/battle/shots.tscn`.

## Effects the code knows
Farts: `damage` (hurts), `stink` (hurts and leaves Stinky), `squeak` (hurts, knocks the gauge back, pops a swell), `bubble` (halves damage to Pip for a while), `snooze` (may put it to sleep). Firefly: `light` (hurts, murk much more), `flash` (hurts a little, knocks the gauge back, may break a spell, clears Pip's sleep and swirls), `heal` (mends Pip). A new effect needs code in `scripts/combat/turn_fight.gd` (`_pip_fart` or `_firefly_move`): describe what it should do in the file's `help` and tell Code.

## Gotchas
- (2026-12-28) Two foes of a kind at the same par and `hp_scale` share one generated file whatever their `dmg_scale`, so give them different `hp_scale`s.
- (2026-12-28) Pip's Bonk alone does 14 to 19, so anything under about 20 health dies before it acts. The roster's par 1 numbers leave Firefly out, and she is there from Wickwater on.
- JSON has no comments and no trailing commas; a typo makes the loader warn and skip the file, and the test names it.
