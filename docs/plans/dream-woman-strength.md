# The woman gives Pip strength (design note, brainstorm)

Status: **proposal, nothing built, nothing decided beyond the idea itself.** The user's idea of 2026-12-20: the woman from
Pip's dreams and visions helps him through hard times. Her help comes from the strengths she is loved for, and the hard
times Pip meets echo, as small life analogies, things she herself finds hard. When she can help him through one of those
analogies with a strength she has, the moment lands twice. (Quoted from the user's message; the real-life basis stays out
of the repo, see "Privacy" below.)

Builds on, and must not contradict:
- `docs/DECISIONS.md` 2026-12-12 "Her thread through Pip 2": three visions (`ow_a1`, `ow_b2`, `hub_4_alone_and_losing`),
  four keepsakes, Firefly's "Who's her?" question. Source: `docs/story/returns/story-return-ho-20261208-1352-d3bcf0-her-thread.json`.
- ~~The woman makes no sound.~~ Changed 2026-12-22 (DECISIONS): she has an ethereal babble voice (preverb, echo, shimmer; tools/voice/). Still no real words, still never named.
- Visions never steer. Pip chooses first, then she answers (`visions_confirm_they_never_steer`).
- Nobody in the lands knows her. She has no name in the story. Pip's own name for her is "sky pilot" (DECISIONS 2026-12-16).
- `lines/story.txt` (chapter order), `docs/plans/voice-sheet.md`, `docs/plans/story-plants-payoffs.md`.

## The shape of one "strength moment"

Every moment has the same four beats, so they feel like one thread:

1. **Hard moment (Pip's).** A story beat where Pip is stuck, small, wrong or alone. It is already in the spine; we don't
   invent new trouble for her sake.
2. **Pip chooses first.** He keeps going, as the rules already say. The vision never replaces his choice.
3. **The vision.** A short, silent, soft-glowing picture of her doing something small and ordinary that shows one of her
   strengths *in a situation shaped like Pip's*. Narration says what Pip sees and feels. No lines from her.
4. **What Pip takes back.** One true, small thing he now carries (a keepsake, a changed action, a new way to try the
   same thing). The game rewards it mechanically only where a recipe already exists (e.g. a retry, a buff), never as a
   lecture.

The analogy is carried by the *picture*, not by explanation. The player should feel "oh" before anyone says why.

## Analogy slots (to fill in, privately)

The abstract structure. The real content goes in the slots **in chat or on the user's own device, never into the repo**.
Only the in-fiction version (right-hand column) is ever committed, and it must read as pure fiction.

| Slot | Her strength (private) | Her struggle it answers (private) | Pip's hard moment (spine) | The vision, in fiction (committed) |
| --- | --- | --- | --- | --- |
| S1 | _filled in chat_ | _filled in chat_ | Prologue: alone, first mistake (the fart wakes the creature) | TBD |
| S2 | _filled in chat_ | _filled in chat_ | Wickwater: nobody listens to him (the treaty, the minutes) | TBD |
| S3 | _filled in chat_ | _filled in chat_ | Wickwater finale: the murk push, the wrong tune | TBD |
| S4 | _filled in chat_ | _filled in chat_ | `hub_4_alone_and_losing` (existing vision 3) | TBD |
| S5 | _filled in chat_ | _filled in chat_ | Pip 2 later hubs, as needed | TBD |

Rule for filling a slot: the committed picture must work for a player who has never met her. It must not name a trait, a
person, a place, an illness or an event from the real life. If a picture could only be understood by someone who knows
her, it is a keepsake or private joke at most, and still goes through the user first.

Rule for the strength: show it as something she *does* (steadies, notices, makes room, keeps going, makes it warm), never
as a label. Show her struggle only as Pip's mirrored version of it, never as hers.

## Where it can sit (proposal)

| Slot | Existing hook | Before Christmas? |
| --- | --- | --- |
| S1 | A first short vision after the Prologue rework (THE-214), before Firefly asks "Who's her?" | Candidate: smallest piece, one picture and two narration lines |
| S2 | `wk_tutorial` / festival, when Pip's greeting goes unheard | Probably after Christmas |
| S3 | `wk_murk` finale, the moment the wrong tune is heard | Candidate if the finale ships; it is the strongest fit |
| S4 | Existing vision 3, `hub_4_alone_and_losing` | After Christmas (Pip 2 hub 4) |

Pre-Christmas minimum (the user said "possibly some aspects"): one vision (S1 or S3) as a silent picture plus narration,
and the first keepsake (the spoon, hub 1). That is all; the rest waits.

## Gag beat: the finger (proposal, the user's idea of 2026-12-20)

At some point the woman teaches Pip to fart without ice cream: the old "pull my finger" routine, played by the one
character who is all soft glow and ethereal, which is the joke. In fiction only:
- It is silent on her side (she makes no sound): she holds out one finger, Pip looks at it, narration does the rest. Pip's
  own fart is the only noise, as always.
- It pays off the gas economy: today Pip's gas comes from ice cream (`docs/plans/battle-design.md`, Feed command). The lesson
  would be a free, weaker or slower source. Whether it changes the economy is a design call for the user, not decided.
- Placement is open. Best as a late, warm beat after a heavy strength moment, so the gag releases it. Not before Christmas
  unless the user asks.

## Open questions for the user (ask in chat)

1. Her traits and the matching struggles, for the slots above. Answer in chat only; they will not be committed.
2. **Silence.** The canon rule is that she never makes a sound. This note keeps it: her help is shown, not said. Fine, or
   does the user want a single exception?
3. Pre-Christmas: one vision (S1 or S3), or none until after Christmas?
4. The finger gag: where, and does it change the gas economy or stay a pure joke?
5. Should Pip ever *act* on a vision with a game effect (a retry, a buff), or is it feeling only?

## Privacy

This note and the handover hold no real name, trait, struggle or event. If a later session writes a slot, check that the
committed text reads as invented fiction. Real details stay in chat only.
