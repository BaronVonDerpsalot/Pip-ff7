# Story weaving: making the quests add up to one story

How to plan the story of a region so every quest, talk and cinematic pulls the same way. The order itself lives in
`lines/story.txt` (`story-spine.md`); canon lives in the Story Room (`docs/story/`, changed only by return file,
`docs/story/RETURN.md`). This recipe is the method. Its two working sheets are `docs/plans/story-plants-payoffs.md`
(what is planted where, and where it pays off) and `docs/plans/voice-sheet.md` (how each character talks).
Everything written with this recipe is brainstorm until the user marks it canon.

## 1. Premise and theme, one line each
Write them before any quest. Every scene is checked against them.
- **Premise:** who wants what, and what's in the way, in one sentence.
- **Theme:** the one idea the game keeps testing, as a pair of opposites.

Pip 2 (theme agreed by the user, DECISIONS 2026-12-20; the premise wording is still a proposal, Q25 `le_pip_2_premise`):
- Premise: Pip walks into a marsh where the music and the lights are one thing, and keeps stopping to wake its
  folk back into time, while something from the Hollow follows him.
- Theme: **shared, not counted.** Joy kept in time together (music, light, ice cream handed out) against joy counted
  and held back (the first counted tub, the swirl that makes folk drum alone). It is the shipped game's own thread
  (`story_threads`: hoarding vs sharing, music as defiance, light as love, counting as captivity) carried one step on.
- **Pip never carries the theme in words.** He doesn't preach or aim at being good: he shares as if everyone already
  does, is slow to notice hoarding, and leads by example (the user, 2026-12-20). Others can say the theme out loud;
  Pip only acts it.

Each region turns the theme a little darker, as the tone does: Wickwater, a village that has to play together;
Tidesend, cousins who won't share the water; Tendwell, a show where everything is judged and ranked; Lowmere, all
three paid back at once when help comes back.

## 2. Five or six spine beats per region
A spine beat is a moment the player can't miss. Each is a chapter in `lines/story.txt` and gets its own cinematic
slot. Shape: **arrive, learn, prepare, turn, cost, finale.**

| Shape | What it does | Wickwater (`lines/story.txt`) |
| --- | --- | --- |
| Arrive | The place's wonder and its one rule | `wk_arrive`: the lanterns, Mistle, "everyone tiptoes" |
| Learn | The region's mechanic, taught by a pair of quests | `wk_tutorial`: tadpoles (follow the music) and bunting (feed Firefly) |
| Prepare | Folk won over; the stakes shown | `wk_festival_prep`: tune the band, tiptoe past the Organ |
| Turn | Something goes wrong in public | `wk_festival`: swirl-eyed visitors arrive at dusk |
| Cost | Pip spends what he learned on others | `wk_visitors`: Mistle points them out, Pip wakes them |
| Finale | Every mechanic at once, everyone he helped helps back | `wk_murk` (cutscene `murk_push`): the hypnotised Organ, the toad's stomp |

The Prologue is the same shape in miniature: fakeout (arrive), first land, puddle and tub (wonder), the fairy and
the frog (learn: the fart wakes), Firefly arrives and spread the light (the cost: she needs feeding), squirrels and
the overworld (turn and on). Later regions get theirs when they become active; their canon beats are already in
`docs/story/story-all.md` (B43 to B53).

## 3. Each quest carries one job
A quest that does three things does none of them well. Give each quest exactly one of these, and write it on the
quest's card and as a comment in `lines/quests.txt`:
- **Teach a move** the finale needs (tadpoles teach following the music; bunting teaches feeding Firefly; tiptoe
  teaches that waking the Organ ends the lights).
- **Plant a payoff** (Pellicott's single counted scoop plants rationing; Mistle's flicker near swirly visitors plants
  the visitors quest).
- **Deepen a character** (the Treaty: three squirrels who never agree, and Twitch who minutes it; Teeterlow, who
  never looks up).

Main quests teach moves or carry the spine. Side quests mostly deepen characters or plant payoffs for later regions.
If a quest has no job, cut it or make it a bark.

## 4. Plant and pay off, and keep the ledger
Every plant gets a row in `docs/plans/story-plants-payoffs.md` the day it is written, with the payoff it is meant
for. Rules:
- A plant shows something the player can see or hear (a flicker, a footprint, a line in a margin), never a hint
  that only makes sense afterwards.
- Pay off in the same region where you can. A plant whose payoff is in a later game says so and names the game.
- At least three plants per region pay off in its finale, so the finale feels earned (Wickwater: the toad's no, the
  frog drummer, the Organ's sleep).
- Canon secrets stay secrets: the murk's three hints are hints only (`the_murk_as_infection_with_three_hints_in_pip_2`),
  and nothing confirms the later-series twist.
- Running gags are plants too: give each one a cadence (sheet, "Running gags") so it lands rather than wears.

## 5. Which medium carries which weight
Use the heaviest medium only where the weight is. The cheaper ones carry far more of the story than they cost.

| Weight | Medium | Use it for | Made with |
| --- | --- | --- | --- |
| Heaviest | **Cinematic** (one per district, plus spine turns) | Arrivals, the turn, the finale | Flow video (`recipes/screens-flow.md`); with Pip in shot, a tracked cinematic (`recipes/cinematics-tracked.md`) |
| Heavy | **Key still** | An interior, a vista, a lore painting, the reveal frame | FLUX painting (`recipes/painting-from-blockout.md`; interiors unconstrained, DECISIONS 2026-12-19) |
| Middle | **In-game talk and staged scenes** | Character moments, quest givers, jokes that need timing | `lines/*.txt`, `Cutscene` (`recipes/cutscenes.md`, `recipes/story-3d.md`) |
| Light | **Barks and overheard lines** | Claims, sayings, gossip about what Pip did, the world reacting to chapters | district crowd pools, `lines/routines.txt` |
| Lightest | **Bin grumbles, signs, examine text** | Pip's character in passing, the lore underfoot | `lines/bins.txt`, signs in `lines/wickwater.txt` |

Rules of thumb:
- Pip is never generated. In a cinematic he comes from the rig, or the shot avoids him (CLAUDE.md, "Never").
- A spine beat gets a cinematic or a staged scene, never only a bark.
- Every chapter change should be heard in the barks: the crowd talks about the band once it's tuned, about the
  visitors once they arrive. That's the cheapest way to make the world feel like it noticed.
- Pip can't read: signs and books are read aloud by Firefly once she's joined; before that, Pip looks and pulls a face
  (DECISIONS 2026-12-20).
- Optional story (lore reads, keepsakes, extra talks) can be rich, because it is never required: it's where claims
  and the mock-heroic lore live.

## 6. Writing a line
Before writing for a character, read their entry in `docs/plans/voice-sheet.md`, and what the user likes in that kind of
writing in `docs/recipes/writing-taste.md`. Check each new scene:
1. Does it do its one job (section 3)?
2. Does it sound like the speaker and nobody else? Cover the names; you should still know who's talking.
3. Does Pip react, and is his reaction earnest, never cynical or mean (hard rules 1 and 2)?
4. Is it short? Three lines beat six. A box holds about two lines.
5. Does it plant or pay off something? If so, add the row to the ledger.

## Gotchas
- `docs/story/` is a snapshot of the Story Room: don't edit it. New beats, names and lines go back by return file.
- A quest giver's line before their chapter opens is a "not now" line that sets no flag (`story-spine.md`).
- Several files still say "hub" for region; read them as regions (`docs/story/README.md`).
