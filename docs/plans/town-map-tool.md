# The town map tool: designing towns from above

A design for the user to correct, 2026-12-26 (THE-347). The tool is built: `../recipes/town-map.md` (THE-348). So is the grey test (THE-349), as a scene of its own rather than inside the town builder: same recipe. It replaces the map board for laying out towns,
because the board only knows a centre with tails, and `tools/district3d/layout.py` turns every place into a disc with its
streets spread evenly round it. That is why Wickwater's districts look alike. Wickwater stays as it is, and the old board
stays untouched as the story notebook.

First use: The Divide, as the Broken Horseshoe (DECISIONS, 2026-12-26). The three drafts are `tools/district3d/drafts/divide.py`.

## What you do with it
1. Open it on the PC or the phone and see the draft from above, with the tide switch.
2. Push it about: drag a bend in a street, pull a corner of a square, move the shoreline. Houses line up again by themselves.
3. Tap "Walk it" and pick two places. It draws the way and says how many seconds, at each tide.
4. When it feels right, an agent builds that map in plain grey and you walk round it in the game.

A new district starts from a rough draft by an agent, never from an empty page.

## What a map is made of
In metres, in this order, because each one has to work round the one before:

| Layer | Shape | Notes |
|---|---|---|
| Land | filled shapes for water, mud and islands; high ground with a height | mud carries the tides it can be walked at |
| Ways | a curvy line with a width, and a kind: street, bridge, planks, high walk, steps | forks, loops and dead ends allowed; may be open at some tides only, or after a story flag |
| Open spaces | any shape, never a circle by default | takes the place of the square |
| Houses | none drawn: a density on each side of a way, plus a few named buildings placed by hand | the tool draws the same guess the game makes |
| Places | a pin with the old board's name, purpose and notes | read once from `tools/map_board/specs/tidesend.json` |
| Sight | a point and a direction: what Pip sees on arriving | checks a landmark is in it |

## What it warns about
Written as notes beside the map, never as a block. The numbers are starting guesses.
- The spacing of the roads out of an open space is nearly even, or two districts share a skeleton: the Wickwater problem.
- A way that is dead straight for over 40 m, or a stretch of over 15 seconds with nothing to choose or meet.
- Two places that can't be reached from each other at some tide.
- A main quest stop over 60 seconds from the one before it.
- For the kart district only: the lap's length, width and side mouths (`kart-racing.md`).

## How it is kept
A fresh artifact with its own database, one document per district, plus undo and named versions. An agent copies a finished map into
`tools/town_map/maps/<district>.json`, which is what the game is built from. The page never writes to the repo.

## What the town builder needs
Checked by reading the code, not by trying it.
- **Walking mostly works already.** With `open_walk` on, as in Wickwater, Pip walks anywhere inside the town's boundary circle except steep
  banks, deep water and solid things. Free shapes don't need a new walking system there.
- **Water is discs only** (`ponds` in `scripts/district_terrain.gd`). A river or harbour needs filled shapes. This is the biggest piece.
- **Squares are discs** in `scripts/district_3d.gd` and a dozen scripts that read a square's `r`: paving, houses round the edge, stalls,
  crowds, sounds, minimap. A free space gets a real outline for paving, houses and walking, and also carries a middle and an `r` (the largest
  circle that fits inside) so the scripts that only want "about here, about this big" go on working.
- **Streets are straight and all 10 m wide.** Curves can use the short pieces that winding gate roads already use. Width per way is new.
- **Tide:** a water level that can move, and ways that open with it. The grey test needs only the three fixed levels.
- **A path over a path** (the Stilt Tangle's High Walk) is not supported: there is one ground height at each spot. Leave it out unless he picks that draft.
- Wickwater must come out unchanged, checked with the fingerprint test in `docs/recipes/town-builder.md`.

## Order of work
1. The user picks a draft. **Gate:** his pick, and what he'd change.
2. The tool, with only that district in it: drag points, tide, houses, "Walk it", undo, saving. **Gate:** he has pushed it about and likes it.
3. The grey test: water shapes, free spaces, curved ways, plain houses, three tide levels, reached from the debug menu.
   **Gate:** he has walked round it and says it feels different from Wickwater.
4. Then the other seven districts, each with its own skeleton. Steps 3 to 6 of `../recipes/build-a-part.md` match this since 2026-12-28.

Steps 2 and 3 have his waiver of the polish cap (DECISIONS, 2026-12-26). Step 4 doesn't.

## Skeletons for the other districts, as a first thought
What each district is for is agreed: `tidesend-districts.md`.
Two or three drafts of each of the last six are drawn and waiting for the user's pick (THE-427): `../recipes/town-map.md`, "Rough drafts to pick from".

| District | Skeleton |
|---|---|
| Croaksworth's Reach | One stiff formal axis from gate to manor, with the drowned lanes gone crooked beside it |
| Spawnbury's Strand | A long open beach with one row of houses behind; the barge breaks it in two |
| Sluice Works | A straight canal with steps down its sides, crossed by catwalks |
| Bell Tower Quay and Floating Market | The kart lap first, then the town round it |
| Cypress Banks | Switchbacks up a slope, round the trunks |
| Sunken Quarter | An old street grid with pieces missing |

## Physics for part 2 (2026-12-27, decided)
The user asked whether physics would future-proof us, if it isn't too costly. Tried in the grey Divide: it isn't (`recipes/town-map.md`, "Solid ground"),
and it gives bridges, tunnels and stacked paths. So Tidesend's towns use `TownWalker`; Wickwater keeps its own walking. Villagers still follow the plan.
He walked it on the phone the same night: "works beautifully".
