# Recipe: The Divide's two ways to live (THE-468)

The makeover's people: on the Archduke's bank Anatole (goose, food critic), Odile (cat, the cafe) and Bastien (donkey, paints ducks); on the Duchess's
Mr Anand (peacock, teaches humility), Mrs Pillai (hedgehog, counts good deeds) and Kamala (tortoise, tea). The story: `plans/divide-story.md`, "The makeover".

| What | Where |
|---|---|
| Every word | `lines/divide.txt`, "Two ways to live"; the ones marked "hasn't judged" are drafts |
| Who, where, their stalls, what they do as they talk | `scripts/towns/divide_ways.gd` (`DivideWays`, `folk.ways`) |
| The friends' talk on the moving ferry, and its cameras | `divide_quest.gd`: `with_friends`, `_ride_along` |
| Napkin and smock | `critic` and `painter` in `scripts/kit_outfit.gd` |
| The mimes, on the Archduke's bank now | `divide_folk.gd`: `_dress_stranger` |

- How far it has got is only which talks have been heard, so a review item can start anywhere by setting `heard`.
- **The words in brackets are acted out.** `DivideWays._act` goes by how the line starts, so changing the first words of one of those lines means changing it there too.
- **The toast:** once `dv_anatole` is heard and his table is out of sight, he goes home; a lit window and a crunch every few seconds mark the house by the Landing.
  Hearing it out sends him back. Nobody vanishes in view (`_unseen`).
- **The friends ride** once Pip has met both and Dilly has had her say about Susan: every ride until their talks are heard, then every other one. They stay on the ferry until nobody is looking.
- **Solid things** go in `plot` (before the houses are made solid), bare ground in `keep`, and short grass in `ground.mown`. `_bake` joins a stall into one piece a colour.
- Finding room: `scratch/divide_makeover/patch.tscn` lists every level, dry, empty patch by a path, and `find.py` drops the ones on the kart lap.

## Gotchas
- 2027-01-01: the goose has no bones, so no clips and no `KitOutfit` pieces: his clothes are set on by hand in `_critic_on`, and his neck is well in front of his middle.
- 2027-01-01: `next_talk` moves the small talk on each time it is asked. Ask once and pass the id along, or every other line is never heard.
- 2027-01-01: a mime given the town's only job of a kind left its talks unheard, so nobody with a job is a mime (`hiring`).

## Check it
`-- --check=folk` on `the_divide.tscn`. To see every line played: `bash scratch/divide_makeover/play.sh <out> dv_pillai toast ferry ferry2 mimes`, a few at a time side by side.
