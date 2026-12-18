# START HERE: Pip Story Room handover

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

Snapshot refreshed 17 Dec 2026 (THE-89) from the live Story Room database. It builds on handover `ho-20261208-0136-010b11` (8 Dec 2026, fingerprint `010b11a4`) and is not itself a handover pack, so it has no fingerprint of its own. Latest change in it: 11 Dec 2026. It covers every game.

> **Public copy.** This pack sits in a public repo, so it was trimmed before committing: real place names are replaced with "(real place)", eight real-place in-joke records are left out, and the full story and app copy aren't included. Counts below are the Story Room's. Ask Mike for the original pack if you need it.

## Before you touch anything

Reply to Mike with the three house rules below in your own words, and say which file you'll read next. Then wait for him. Every time, yes. It's quicker than untangling a canon mix-up afterwards.

1. Only Mike makes anything canon. You can suggest it; you never set it, and you never write as if something is canon when it isn't.
2. Ids are permanent. Never rename, reuse or delete one. A new record gets a new snake_case id of two to four words.
3. Changes go back to the Story Room as a return file (RETURN.md says how). Don't hand back edited copies of these files as the new truth: they're a snapshot, and the Story Room is the original.

## What this is

Pip is a planned series of about 12 short, chronological top-down games starring Pip, a small chibi creature. Pip 1 shipped (a birthday game) and is canon, though Mike may tweak it slightly. Each game follows on from the one before. The Story Room is Mike's writers' room and story bible: a web app with its own database. This pack is a snapshot of it, made on his phone.

## House rules

- Status: [canon] is settled by Mike and binding, [maybe] is leaning, [brainstorm] is a loose idea and binds nothing. Say which when you quote a record.
- Records link to each other as [[id]] inside their text.
- Shipped canon (from a released game) is what the player saw. It isn't rewritten; anything later reinterprets it on top.
- A record with reveal_from is a secret until that game. Before then it can only be foreshadowed the way its own text allows.
- Claims are what people in the world say happened, not facts. They contradict each other on purpose, and NPCs can be confidently wrong.
- Parked questions belong to a later game: leave them alone unless Mike raises them. Unset opening or ending beats and a missing ending are often deliberate, because Mike finds them as he goes. Don't fill a gap he hasn't asked you to fill.
- In-jokes (kind joke) are real jokes between Mike and Christine. Never invent one, or its origin.
- Wider lore is written grand, absurd and mock-solemn. Match it if you write any.

## Where things stand

- Pip 1 `pip_1`: released
- Pip 2 `pip_2`: not released yet, the one being written now
- Pip 3 `pip_3`: not released yet

In this pack (the Story Room's counts): entries 240 (136 canon), beats 54 (41 canon), scenes 418 (1 canon), loose ends 59 (0 canon), flags 22.
Open questions: 32 live, 1 parked.

What changed since the 8 Dec 01:36 pack: eight beats (Hub 3's finale "The Lid" and seven Lowmere beats), 55 new entries (27 characters, 11 lore, 6 places, 6 events, 4 factions, 1 item), 416 more scenes (barks, crowd talk, signs, lore books and the rest), 22 story flags, one closed question, and a few edited records. The full list is in `README.md`. B-numbers shift from B45 on.

## What's in the pack

| File | What it is | Size | Read it |
|---|---|---|---|
| START-HERE.md | This file: the oath, house rules, where things stand, the data model. | this one | Now. |
| story-all.md | The story laid out for reading: rules and lore first, beats in order with their scenes, open questions, then cast and places. Every record shows its id. | 37k tokens | Next, after this file. |
| data.json | The same records as data, every field, plus renamed ids and the visual specs. | 125k tokens | For exact values, and before writing a return file. |
| RETURN.md | How to send changes back, with a template. | 564 tokens | Before you change anything. |

Sizes are rough (about four characters to a token). Read START-HERE and RETURN in full; dip into the rest by searching for ids.

## If you're a coding agent

The story is Mike's. If you're building the game and spot a story problem, don't fix it quietly in code: write it up as a note in a return file. The ids here are the ones the game code should use for characters, places, items, beats and flags.

## Data model

Each record has a stable id plus the fields below (taken from the live data, most common first). status is canon, maybe or brainstorm; game is a game id or series; created and updated are timestamps. Renamed ids still work: data.json lists old → new under aliases.

- **games** (4 in the room): One per game, plus series for series-wide records. order is story order; released marks a shipped game; spine holds each game's backbone in Mike's words. Fields: created, name, note, order, art_direction, released.
- **entries** (240 in the room, 232 here): The bible: characters, places, items, factions, lore and rules, events and in-jokes (kind says which). Places nest with within. Characters can have place, minor, hook and claims. Fields: body, created, game, images, kind, name, status, updated, source, tags, edited_by, canon_at, canon_by, disguise, hook, place, minor, claims, truth, within, gloss, seed, whose.
- **beats** (54 in the room): Story moments. order is story order within the game (in tens); role marks opening, climax and so on; place is where it happens; requires and leads_to are beat ids; needs and sets are story flags, written like a scene line's cond and sets. Fields: body, created, game, leads_to, order, requires, status, title, updated, source, tags, edited_by, canon_at, canon_by, place, seed, gloss, role.
- **scenes** (418 in the room): The script for a beat. lines is an ordered list of {k, speaker, text, cond, sets}: speaker is an entry id or empty for narration. cond lists story flag ids that must all be set for the line to show (a leading ! means must not be set); sets lists flags the line sets (a leading ! clears one). Line k keys are stable. Fields: beat, body, created, edited_by, game, lines, order, source, status, tags, title, updated, place.
- **loose_ends** (59 in the room): Open questions, threads, setups without payoff, contradictions. open false means settled, with resolution. links are record ids. needed_by is the game that has to settle it; a later game means it's parked. Fields: body, created, game, kind, links, open, source, status, title, updated, closed, resolution, closed_by, needed_by, edited_by, tags, vetted.
- **flags** (22 in the room): Story flag meanings (`means`, `note`, `game`). The flag ids are the ones beats and scene lines use in needs, sets and cond.
- **specs** (244 in the room): Visual specs for generated art: screens, characters, items, cinematics. Only in data.json when visual specs are switched on. Fields: created, game, kind, note, order, source, status, tag, updated, written, beats, time, place, shot, contents, hidden, route, stand, padding, state, record, show, change, state_of, diversion, text, mystery, happens, in_shot, tag_note, refreshed, video, close, pip_ok, sources, edited_by, exits, mood, visible.
