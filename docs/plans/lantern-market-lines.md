# Lantern Market: villager talks and five tiny side quests (brainstorm wording)

Written 2026-12-20 under THE-217, with `docs/recipes/story-weaving.md` and the voices in `docs/plans/voice-sheet.md`.
Everything here is brainstorm until the user marks it canon. Nothing is built or wired: the talks are in the
`lines/*.txt` format so a build thread can paste them into `lines/lantern_market.txt` and add the `== npc` blocks in
`lines/story_3d.txt` (`docs/recipes/quests.md`, "Clone a quest"). The stallholders stay generic, as the Story Room says;
their voices come from its stall barks (`bark_stall_*`, read in `data/lantern_market/barks.json`), so each talk
extends a bark the player has already heard.

Rules kept: one job per quest (weaving, section 3); Pip never preaches and never aims at being good; he is earnest,
never cynical; short boxes (two lines); no real-world references; Pip can't read.

## Where each quest sits

Tiny first (one talk, one thing carried), so a build thread can ship them in this order.

| # | Quest | Giver | One job | Plant or payoff |
| --- | --- | --- | --- | --- |
| 1 | A taste for ripe | Berry stall | Deepen a character (Pip's face is the test) | Plant: the market likes Pip before the counting starts |
| 2 | Not a towel | Cloth stall | Plant a payoff | Mistle's wet wings; pays at `wk_mistle_again` |
| 3 | Hold the other end | Rope stall | Teach a move (carry a thing to a far spot, don't drop it) | Plant: the causeway, for Tidesend |
| 4 | What Mothrag looks like | Carving stall | Plant a payoff | Fennick's symphony; pays at the finale's after-talk |
| 5 | The pot that rings | Pot stall | Deepen a character | Pays in the finale: hour two's first note |

## The stallholders: plain hello and again

Each says its stall's bark first (already in the game), then this on Talk. Names are role names, not people.

```
== lm_berries_hello
Berry seller: Bogberries! Sour as you like! Sourer than that!
Pip [happy]: Hoiiiiiii! Can I have one?
Berry seller: Taste one. Go on. That face means it's ripe.
(Pip hasn't made a face yet. He makes one in advance, to be safe.)
Berry seller: ...That's not a ripe face. That's a hopeful one. Close.

== lm_berries_again
Berry seller: Cloudberry's the round one. The other cloudberry is a fib. Don't ask which.

== lm_carver_hello
Carver: Carved frogs! Every one a minor royal, so mind how you hold them.
Pip [happy]: They're brilliant! I carved one once. It looked like a spoon.
Carver: That's a very good frog, then. Spoons are the hardest.

== lm_carver_again
Carver: Saint Ondril. You can tell, because he looks surprised. Everyone in the Church looks surprised. It's the draught.

== lm_cloth_hello
Cloth seller: Bunting, flannels, festival sashes. No towels. I don't do towels.
Pip [surprised]: Why not?
Cloth seller: One towel, and the Church split in two. Imagine what a set would do.
Pip [happy]: I've got a set! Of fingers!
Cloth seller: ...Nobody asked. But yes.

== lm_cloth_again
Cloth seller: The committee ordered bunting in every colour. The wind took half. I'm very busy and I have never been busier.

== lm_pots_hello
Pot seller: Quiet pots! Fired soft, so they don't clang. On purpose.
(Pip taps one. It goes thup. Pip is delighted, which is loud, but the pot isn't.)
Pot seller: Every pot I make, I tap it once. If it rings, I smash it. Quietly.
Pip [worried]: ...All of them?
Pot seller: Nearly all. Don't look under the table.

== lm_pots_again
Pot seller: Lid's extra. Everyone wants a lid since the tubs. Don't know what they think's getting in.

== lm_rope_hello
Rope seller: Reed rope, best in the marsh. Never dries. Never snaps. Never smells nice.
Pip [happy]: I'll take a whole one! What's it for?
Rope seller: Boats, mostly. The stilt folk tie them to their windows. Odd lot. Damp robes.

== lm_rope_again
Rope seller: You want to measure the causeway? Everyone does. They argue over my rope. The rope's never the problem.
```

## Crowd lines: a second talk each

Three crowd voices already bark. These give each one a reply when Pip walks up, still one box.

```
== lm_haggler_talk
Haggler: Don't buy the first thing you see. Buy the third. I don't know why. It's a rule.
Pip [happy]: I've seen three things!
Haggler: And?
Pip [happy]: I'm buying the fourth. To be safe.
Haggler: ...That's against the rule. I like you.

== lm_froglets_talk
Froglet: Are you the one who did the smell?
Pip [worried]: Sorry in advance.
Froglet: Do it again!
Froglet: Do it AGAIN!

== lm_sweethearts_talk
Sweetheart: Shh. We're having a moment.
Pip [happy]: I'll have it with you! Quietly!
Sweetheart: ...That isn't how a moment works.
Pip [worried]: ...I've never had one. Is it nice?
Sweetheart: Ask us after the festival.
```

## Quest 1: A taste for ripe (the berry stall)

Job: deepen a character. Pip is asked to decide whether a basket is ripe, and the market's trust is built on his
face, since he can't read the labels. One talk, no walking. Reward: one berry, which Pip hands to Firefly without
being asked (a plant for sharing as a reflex).

```
== lm_berries_ripe_ask
Berry seller: You've got an honest face. I can't tell if my berries are ripe. I've tasted too many.
Berry seller: Have one. Tell me with your face.
(Pip eats a berry. His face goes sour, then very sour, then somewhere past that.)
Pip [surprised]: ...Is that what ripe is?
Berry seller: That's what ripe is. Thank you. I was worried they'd gone sweet.

== lm_berries_ripe_done
(The seller presses a berry into Pip's hand.)
Berry seller: Keep that. Don't say I gave it. They'll all want one.
Pip [happy]: Firefly! You have to try the sour face!
Firefly: ...Thank you, Pip. No.
```

## Quest 2: Not a towel (the cloth stall)

Job: plant a payoff. Mistle's wings never dry (canon). The cloth seller won't sell a towel, so he sells Pip "a
small flannel" for a fairy, and swears it is not a towel. Pip carries it to Mistle. Pays at `wk_mistle_again`, where
she's dry for one line and cries.

```
== lm_cloth_flannel_ask
Cloth seller: There's a fairy by the lamp post whose wings never dry. It breaks my heart. I'd help her. If I did towels.
Pip [worried]: You said no towels.
Cloth seller: I did. This is a small flannel for a small person. It is not a towel. It has never been near a towel.
Pip [happy]: I won't tell anyone! What's a flannel?
Cloth seller: A towel that's lying about it.

== lm_cloth_flannel_mistle
(Pip holds the flannel out. Mistle's glow goes on, off, on.)
Mistle [worried, scared]: Is that... is that a towel?
Pip [happy]: It's a flannel! It's lying about it!
Mistle [happy, happy]: Oh. Oh, I can't. My wings. They've never been... Pip, they're DRY.
(Her glow holds steady for one whole breath. Then she wipes her feet on it, three times, out of habit.)
Mistle [worried, scared]: ...Sorry. That's the flannel's job. I'll go and wring it.

== lm_cloth_flannel_done
Cloth seller: Did she like it?
Pip [happy]: She wiped her feet on it!
Cloth seller: ...That's the Church's own rule, that is. I'll not say a word. I never sold you anything.
```

Ledger row to add if the user says yes: plant `lm_cloth_flannel_ask`, payoff `wk_mistle_again` after-talk (Mistle's
wings, dry for a breath). Source: proposed.

## Quest 3: Hold the other end (the rope stall)

Job: teach a move: carry something to a far spot without dropping it (the carrying move the Tiptoe quest needs).
Pip holds one end of a measured rope while the seller walks to the Committee Hall steps. No fetching: a rope that
can't be dropped. Plants the causeway for Tidesend (Straight Line Company, B47). The rope is a line Pip walks
along, so a build can put a visible tether and fail on a long stop.

```
== lm_rope_measure_ask
Rope seller: Everyone wants the causeway measured. Nobody says to where. I'll measure to the steps. Hold the end.
Pip [happy]: I'll hold it! I hold things brilliantly!
Rope seller: Don't let go. Don't walk fast. Don't let it dip in the puddle, it'll never come out.
Pip [worried]: ...You said it never dries.
Rope seller: It never DRIES. It's also never been washed.

== lm_rope_measure_done
Rope seller: Forty-one Pips. The steps are forty-one Pips from the stall.
Pip [happy]: That's a number! I did a number!
Rope seller: It's a very small causeway, in the end. Everyone's a little disappointed. Don't tell them.
```

The "forty-one" is the same number the ice cream counter uses (`lm_stallholder_again`): a running quiet gag that the
market counts the same number every time, planted for the ice cream rain.

## Quest 4: What Mothrag looks like (the carving stall)

Job: plant a payoff. The carver has never carved Mothrag, because nobody knows what he looks like (canon: the Third
Unspooling is Fennick's symphony). Pip describes him. The carver, who never gets a different shape than a frog,
carves a frog. Pip is delighted. The frog goes to the band as a lucky charm (`wk_fennick_again`).

```
== lm_carver_mothrag_ask
Carver: People ask for Mothrag. Nobody knows what he looks like. I did one once. It was a frog. Got complaints.
Pip [happy]: I know what he looks like!
Carver: Do you.
Pip [happy]: He's big. And he's a moth. And all the lights go out when he flies past.
Carver: ...That's not what he LOOKS like. That's what he DOES.
Pip [worried]: ...It's the only thing I know.
Carver: Hold still. I'll try.

== lm_carver_mothrag_done
(The carver puts a small carved shape in Pip's hand. It has wings. It also has, unmistakably, a frog's face.)
Carver: Mothrag. I've done my best. It's a frog.
Pip [happy]: It's PERFECT. It's the best Mothrag I've ever seen!
Carver: You've seen one?
Pip [happy]: Now I have!
```

Ledger row: plant `lm_carver_mothrag_ask`, payoff `wk_fennick_again` after-talk: Fennick sets it on the music stand
for hour two. Source: proposed.

## Quest 5: The pot that rings (the pot stall)

Job: deepen a character. The pot seller secretly keeps one pot that rings, because he can't bring himself to smash
it. He asks Pip to find it somewhere to be loud where it won't count: Pip carries it to Fennick, who accepts it
without a word (a bell for the overture's first note). Pays in the finale's after-talk: hour two opens on its note.

```
== lm_pots_ring_ask
Pot seller: Don't look under the table. ...You looked.
(Under the table, in a nest of straw, there's one pot that is exactly as plain as the rest.)
Pot seller: Tap it.
(Pip taps it. A clear, round note fills the market. A few heads turn. Then they look away on purpose.)
Pot seller: I've never been able to smash that one. I've tried. Take it where it can be loud.
Pip [happy]: Where's that?
Pot seller: Not here.

== lm_pots_ring_fennick
(Pip holds out the pot. Fennick stares at it as if it were a note.)
Fennick: And... no. Don't tell me. Tap it.
(Pip taps it. The whole bandstand goes quiet.)
Fennick: ...Hour two, bar one. Thank you. Put it on the stand.

== lm_pots_ring_done
Pot seller: Did it find a home?
Pip [happy]: It's going to be the first note of hour two!
Pot seller: ...I knew that one would be loud. I just didn't want to hear it alone.
```

Ledger row: plant `lm_pots_ring_ask`, payoff the finale's after-talk (band plays on into hour two, first note the pot).
This extends the existing row ("the band can't get through the overture"), so it counts toward the three plants the
finale needs. Source: proposed.

## What a build thread needs to know

- Each quest above is one `== <id>` in `lines/quests.txt` with `starts:` on its `_ask` flag and one step per beat,
  and an `== npc` block per giver in `lines/story_3d.txt` (`sets:` the `_ask` flag; `case:` lines for done).
- The stallholders are generic: place one creature per stall in `tools/district3d/lantern_market_hand.json` with a
  `"story"` id, and keep the bark as their first line.
- Quests 2, 3 and 5 need carrying: that needs an item or a tether, so they come after the pickup mechanic is
  proven (the tadpole quest, THE-199) and the carry move in the tiptoe quest.
- Nothing here sets a chapter or touches `lines/story.txt`: all five are free side quests.
