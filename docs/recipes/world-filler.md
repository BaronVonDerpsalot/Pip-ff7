# World filler: barks, lore books, signs and examine text

How to write the world's background copy (NPC small talk, lootable lore books, signs, notices, examine and pickup text) so that it lands in the Story Room ready to place in the game. It doesn't cover main scriptwork, which is the user's.

## Where it goes

- Everything goes back as a Story Room return file in `docs/story/returns/`, following `docs/story/RETURN.md`. Each batch gets its own file, `story-return-<handover id>-<batch>.json`, so parallel work doesn't collide. The user imports each one and accepts or rejects every change.
- Everything is `status: brainstorm`, tagged `world-filler`. Nothing is canon until the user says so.
- **Lore** (who, what, history) is an `entries` record: `kind` lore, event, faction, place or item, with claims where people disagree.
- **Text the game shows** is a `scenes` record. One scene is one piece of text in one place: one NPC's set of barks, one sign, one book, one examine text. Placement is flat fields on the scene:
  - `screen`: a screen or cinematic spec id from `data.json` (e.g. `r12_d_shipwreck_hold_day_01`). Leave it out if no spec exists yet.
  - `trigger`: `enter`, `talk`, `examine`, `read`, `pickup` or `cinematic`.
  - `at`: who or what it belongs to: an entry id, or a few plain words.
  - `spot`: where on the screen, in words.
  - `copy`: `dialogue`, `bark`, `sign`, `book`, `item`, `narration` or `ui`.
  - `repeat`: `once`, `always` or `cycle` (one line per go, in turn: barks).
  - Conditions go on each line's `cond`, in the scene-line flag syntax.
  - Give every line a short `k` that is unique across your whole batch file (e.g. `bk03p2`), so lines never collide on import.
- Typical shapes: a bark set is `talk` / `bark` / `cycle`, speaker the NPC's entry id. A book is `read` / `book` / `always`, one line per page, speaker empty. A sign is `read` / `sign`. Examine text is `examine` / `narration`. A pickup is `pickup` / `item`.
- A speaking NPC who isn't in the bible yet gets a new `entries` character with `minor: true`, a `place`, and a `hook` (`affiliation`, `belief`, `obsession`, `hobby` or `grudge`), like Fennick Glissade or Mr Teeterlow.

## Rules that bite

Read `docs/story/START-HERE.md` and the rules section of `docs/story/story-all.md` first. The ones filler most often breaks:

- Never change a canon record or set anything canon. To add a rumour about a canon thing, give it to an NPC as a hook or a bark, or write a new lore record that links to it.
- Claims are what people say, not facts. NPCs can be confidently wrong and contradict each other. Never settle an open question or explain a screen spec marked `mystery`: rumours about it are fine, answers aren't.
- No new in-jokes, and no real-world references.
- The murk: say nothing that confirms or adds to the murk being in charge. Only the three canon hints exist in Pip 2.
- Pip 2's ice cream: the marsh folk are wary of the tubs. Nobody counts them or calls them "ours" yet, except the canon first counted scoop.
- Mystery screens (spec `mystery: true`): examine text describes and hints, never explains. Rumours about a mystery are bark sets placed on nearby screens, from generic speakers (a faction id such as `marsh_folk_of_monarchs_wallow` or `court_of_bubble_readers`), contradicting each other. No NPC stands on the mystery screen itself.
- Squirrels are never dangerous. Bessie is never played for laughs. Shrooms never explain themselves.
- Who reads lore books to Pip is not settled, so book lines are narration with an empty speaker.
- Lore tone: grand, mock-solemn, played straight, with a hint of the ridiculous. Dated "before the Third Unspooling".

## Lines that react to the story

The user wants deep pools of filler, not one or two lines per NPC (10 Dec 2026), and wants them to react to story events. A named minor character's bark set holds 30 to 50 lines, and most of them carry a `cond`.

- Use the shared world-event flags, created in `story-return-ho-20261208-0136-010b11-barks-marsh-hub1.json` with their meanings: `firefly_joined`; region 1's `tadpoles_found`, `bunting_back`, `pots_carried`, `band_tuned`, `festival_on`, `organ_hypnotised`, `organ_back_in_time`; region 2's `reached_stilt_village`, `barge_floated`, `huts_saved`, `halfway_met`, `stilt_lickers_gone`, `lodgemoor_woken`, `clog_burst`; region 3's `reached_garden_village`, `vine_bridge_grown`, `greenhouse_cleared`, `marrow_won`, `shade_garden_lit`, `sunflowers_relayed`, `fungus_beaten`. Reuse them; add a new one only with a meaning, in your own batch file.
- Flags only ever turn on, so a period is a pair: `festival_on !organ_hypnotised` is the festival, `organ_hypnotised !organ_back_in_time` is the murk push.
- Shape of a pool: about a third timeless (no `cond`); the rest split across the periods the NPC lives through, plus a line or two reacting to each nearby side quest, and a few that react to news from other regions. Lines that are only true before something happens must say `!that_flag`.
- How the game plays it (a suggestion for the game side, not built yet): `cycle` walks the lines whose `cond` holds, in order, and doesn't repeat one until it has played them all. When a flag turns on, lines that need it go to the front, so the reaction is heard first.
- Crowd voices (the user, 10 Dec 2026: district centres hold 50 or more unnamed villagers; said as "hub centres", before hubs became regions). Don't write a scene per body. Each region gets about 12 crowd voices, each one bark scene shared by every crowd body of that kind: id `crowd_h<n>_<voice>`, speaker the region's generic faction id, `at` "crowd voice: <role>", `screen` the voice's main centre screen, with every screen it plays on listed in the body, 35 to 40 lines on the same flags. The game gives each crowd body a voice; bodies sharing a voice share one cycle, so two of them never repeat each other.
- A line about a later region is fine in an earlier one's pool, as gossip: Pip may never come back to hear it.

## The lore foundation

`story-return-ho-20261208-0136-010b11-lore-foundation.json` holds the shared lore every batch builds on: the Tubfall, the Wallow Reckoning (marsh time in Breaths, Tides and Long Exhales), the War of the Wet and the Dry and the surviving Clauses of Wetfoot, the Straight Line Causeway and the Dry Tower on route A, the Court of Bubble-Readers and the breathing marsh in hub 2, the Keepers of the Sluice, the Garden Show, marsh sayings and the Lamplighters' Rota. Link to those ids rather than re-inventing them. Until the user imports the file they aren't in `data.json`, so check new ids against both.

Before handing a file in, check that it parses, that every new id is unused, and that every `[[link]]`, `screen` and `place` points at a real id.
