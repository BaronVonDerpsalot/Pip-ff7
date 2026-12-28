# The main quest chain: the letter to the general

A proposal for the user (a story thread, 2026-12-21). Nothing here is canon or decided until he says yes and a DECISIONS line is written. Wording is brainstorm. It only reuses what exists: the spine file `lines/story.txt` (`recipes/story-spine.md`), the region gate flags in `tools/map_board/specs/game/*.game.json`, the Story Room beats B30 to B53 (`docs/story/story-all.md`), and `docs/plans/story-plants-payoffs.md`.

## The problem
Wickwater has a spine (seven chapters), but nothing joins the four regions into one story. The reason Pip walks on is "he can't not help" (B42), which is true but passive, and the general at Lowmere is the end of a road nobody has told him about. The letter already exists (the squirrel chase, `owls_letter`) and says only "wipe your feet, hum, always O".

## The spine in one line
**Owl's letter tells Pip the only way out of the marsh runs down through Lowmere. The general sits in it. He can't beat him alone, so each region leaves Pip one thing he can't do the fight without, and each region's finale opens the road to the next.**

Canon this leans on, and does not change: the smoke from every woken villager drifts the same way and collects at Lowmere (murk hint 2, B47); Pip can't win phase 1 alone (B49); the folk he helped arrive in phase 2 and each works one mechanic (B50, B51); the general escapes (B53); visions confirm and never steer (Pip chooses first, then she answers).

## 1. The letter (new: a postscript)
`owls_letter` moves from side to **main** in `wk_arrive`, so reading it is the first thing the player does after arriving. Firefly reads it aloud (Pip can't read). The letter as written stays. New, after "Always, O.":

> P.S. The post-runners say every stream in your marsh runs downhill to one place, the Lowmere, and that the only way out of the marsh is straight across it. They say something has settled there. The smoke goes that way too. I'd take your friends, little one, and I'd not go alone.

Pip chooses first: "Then that's where we're going." The first vision (laugh, at `ow_a1`) answers after he sets off. Owl knows the routes because she flew everywhere before the rot (entry `owl`, proposed line), which also gives a small answer to Q13 (the treetop post is how it reaches him). Nothing in the postscript names the woman or says she is there.

## 2. The chain
Every region ends on a finale that sets the gate flag the next region needs (these flags already exist in the game files). Each region's two main quests also hand Pip something the fight uses, so the reason to do them is on the quest card.

| Chapter | Main quests (pairs, as the spine allows) | The finale opens | Pip leaves with, for the boss |
| --- | --- | --- | --- |
| **Wickwater** | the letter; tadpoles or bunting; tune the band and tiptoe; wake the visitors; the murk push | `wickwater_done` (road to Tidesend) | The **band** in time and the frog drummer: the light keeps time at Lowmere (B50). `band_tuned` |
| **Tidesend** | the barge (float it); wake Lodgemoor and free the jammed gate | `tidesend_done` after The Clog (road to Tendwell) | The **sluice key** and the **floated barge**: the cousins arrive on it and Lodgemoor works the old lock (B50, B51). `sluice_key`, `barge_floated` |
| **Tendwell** | the vine bridge; the sunflower relay | `tendwell_done` after The Lid (road down to Lowmere) | **Fitchwell's show rules** and the gardeners' seed sacks: vines pin him (B50, B51). `vine_bridge_done`, `relay_done` |
| **Lowmere** | the general (wisps, then phases 1 to 3) | `general_escaped` (second road opens) | Nothing: it ends open on purpose (Q14) |

Why the Tidesend finale matters twice: the murk jammed the sluices, which is why Lowmere is a drained mere. Opening them in region 2 is also what lets the water, and the barge, reach the basin.

Why Pip does each quest, in one line, for the quest cards: Wickwater, because the road is dark until the Organ keeps time. Tidesend, because the water on the road is jammed and a swirl-eyed keeper re-jams it. Tendwell, because the only way down is through the garden wall and the lid is on it. Underneath all three, the letter: the way on is downhill, and he was told not to go alone.

**Added 2026-12-27:** Pip leaves Tidesend by air. Tad Fairweather, the rooster pilot, breaks his wing saving him from the Clog's wave, so Pip flies out of the far sluice himself, comes down where the mud turns to grass, and walks the rest of the road to Tendwell. Tad comes back in phase 2 at Lowmere (`pilot-mentor.md`).

**Added 2026-12-27:** Tidesend runs in days split by its main quests, each ending at Tad's. Which quests fall on which day is agreed (2026-12-28): `pilot-mentor.md`, "The seven days". The drowned huts, the stilt-lickers and one race are now main quests too, and that table wins over the Tidesend row above.

## 3. The boss blocks the road, and the world keeps showing him
The general is not met until Lowmere, but the player sees him earlier, so the end is always there:
- **Glimpse, after each region finale** (a short staged shot, not a fight): the smoke drawn out of the region in one long thread, then the same thread over the next region, thicker. After Tendwell it leads straight to the rim. These ride the existing chokepoint beats (`ow_a1`, `ow_b2`, `hub_4_the_road_down`).
- **The treetop call.** In Wickwater the post-runner says "Whenever the marsh needs a word sent, along the treetops, you say" (already written). At the rim, before phase 2, Firefly says it: she sends the call. That is how the folk Pip helped know to come, and it turns his earlier kindness into the reason the fight can be won. Plant: add a line to the plants ledger.
- **Phase 1 is Pip alone and losing** (B49, vision 3). He can win phase 1 without help; he can't win the fight. Phase 2 is the help arriving, each ally working the mechanic they taught him.

## 4. Not rigid: how side quests matter
Mains are the spine and gate the roads. Side quests stay free and order-free, and each one the player did adds a named cameo helper to phase 2 (small, funny, one move each): for example Bulratha's tadpoles hum the beat, Teeterlow's bunting lights the rim, Pellicott shows up with a counted scoop for Firefly. Missing one costs nothing but a cameo; missing a main quest is impossible, because the road stays shut. This keeps the player's choice of what to do and where, which is what the user asked for.

## 5. What this changes (if picked)
- `lines/story.txt`: move `owls_letter` to `main:` of `wk_arrive` (with a "not now" line on the runner before the chapter opens).
- `lines/wickwater.txt`: add the postscript to `wk_runner_caught`.
- `lines/story.txt` and `lines/quests.txt`: Tidesend and Tendwell chapters set up with the pairs in the table when those regions are built (`planned:` until then).
- Plants ledger: the postscript, the glimpses, the treetop call, one row each.
- Story Room: a return file for the postscript and the glimpse beats, once the user says yes. Nothing under `docs/story/` is edited.
- Not changed: gates, flags, Pip's visions, the general's escape, the murk twist (still only hints).

## Open questions
Picked by the user on 2026-12-21 (cards): the letter points at Lowmere as the only way out; the road to Lowmere stays shut until Tendwell is done (no early try); side quests add cameo helpers in phase 2. Not asked, my calls, easy to flip: the letter is the first main quest rather than after the tutorial; Tidesend's main pair is barge plus Lodgemoor (the two things the boss needs) with the huts, halfway path and stilt-lickers as side quests; Tendwell's pair is vine bridge plus relay.
