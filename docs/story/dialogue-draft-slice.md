# Draft dialogue: the slice and the opening marsh

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

**Status: brainstorm, a proposal for Mike.** Part 1 is in `lines/slice.txt` since 10 Dec 2026, with the tags stripped, after Mike answered the questions at the end. Nothing here is canon. Only Mike makes canon (`START-HERE.md`, house rule 1). Lines copied word for word from a canon Story Room record are marked **[canon]**, and everything else is new. Pick, cut or rewrite freely. Once you've chosen, the slice lines go into `lines/slice.txt`, and the opening-marsh scenes go back to the Story Room as a return file (`RETURN.md`).

Drafted 9 Dec 2026 from `story-all.md` (handover `ho-20261208-0136-010b11`), `shots-pip-ff7.md` and the current `lines/slice.txt`.

## How to read the lines

The format is the one `scripts/dialogue_box.gd` reads, plus one new tag:

```
== conversation_id
Speaker [expression, mood]: The line.
(Narration, with no speaker.)
```

- **expression** picks the dialogue portrait. There are five, matching the set being painted on RunPod: `neutral`, `happy`, `worried`, `angry` and `surprised`. Files are `<name>_<expression>.png`.
- **mood** picks the babble bank. There are five, matching the phrase bank in `tools/voice/recorder.html`: `neutral`, `happy`, `grumpy`, `scared` and `sly`. Pip's lines carry no mood, because Pip has no babble voice: Mike voices him (Story Room, `pip`).
- **{braces}** mark a word that plays unmangled from the speaker's kept-word recording. Only words already in the recorder's kept list are braced: `{Hoiiiiii}`, `{HELLO}`, `{Pip}`, `{Firefly}`, `{peach}` and `{Mind the geese}`. Braces in Pip's own lines would do nothing, so they're left off.

**The tag needs a small code change before these lines go in.** Today the parser would treat `Mole [worried, grumpy]` as the speaker's whole name, and `DialogueBox` never passes a mood to `Babble.say()` (which already accepts one). It's about six lines in `load_conversation()` and `_show()`. The other account's PR 80 (typing text, Options menu) also edits `dialogue_box.gd`, so it's best done after that's merged or binned.

**Two snags spotted while checking the code:**
1. The kept word matches letter for letter. The recorder has `Hoiiiiii` with six i's, but canon spells it `Hoiiiiiii!` with seven. A line typed with seven won't find the recording. Either match "hoi plus any number of i's", or always type six.
2. A hypnotised face isn't one of the five expressions. Hypnotised lines below use `neutral`, but the mole, the frog drummer and later the sluice-keeper would read better with a sixth swirl-eyed portrait, or the swirl drawn over `neutral` in Godot.

## Part 1: the slice

The slice per `BRIEF.md`: Pip arrives, walks three marsh screens, meets a hypnotised villager who blocks the way, and his fart wakes him. The villager is the mole tinker at the marsh-to-boardwalk exit. This set replaces the current `lines/slice.txt`, and the conversation ids `villager.gd` asks for stay the same.

### slice_arrival (new, on the marsh, as Pip appears)

The canon opening scene (`mid_step_into_the_marsh`), cut down for the slice. The sign, the frog and the little light are on screens the slice doesn't have, so their lines are left out, and nothing is reworded.

```
== slice_arrival
(Pip is mid-step. The step lands with a squelch.)
Pip [surprised]: …That's not grass.
(Mist to the knees. Reeds taller than him. Pools as still as glass. And somewhere, a tune nobody is playing.)
Pip [happy]: Ooh. Ooooh. It's WET. Everything's a bit wet. Even the air is wet!
Pip [worried]: Is any of it ice cream? …It's not ice cream. That's fine. That's FINE.
(The reeds sway. They sound like someone humming under their breath.)
Pip [happy]: Humming! In the Mouldworks you'd get a clonk on the head for that. Here the whole place is at it!
Pip [happy]: Hoiiiiiii!
Pip [surprised]: HELLO!?!
```

All lines **[canon]**, from `mid_step_into_the_marsh`.

### mole_hypnotised (talking to him before the fart)

He's a tinker, so the hypnosis shows as him "fixing" the marsh's tune: tapping a pipe with a spanner, always off the beat. He doesn't explain anything. The swirl is in his eyes behind the goggles (`the_murk_as_infection_with_three_hints_in_pip_2`, hint 1).

```
== mole_hypnotised
(A mole in brass goggles stands square in the path, tapping a bent pipe with a spanner. Tink. Tink. ...Tink. Always just off the beat.)
Pip [happy]: Hoiiiiiii!
(Tink. ...Tink.)
Pip [surprised]: HELLO!?!
Mole [neutral, neutral]: Wrong. It's wrong. It goes like this.
(Tink. ...Tink. It doesn't go like that.)
(Pip waves a paw in front of the goggles. Behind the glass, something purple turns slowly round and round.)
Pip [worried]: You've got a swirl in your eyes. Did you know you've got a swirl in your eyes?
Mole [neutral, neutral]: Nobody past. Not till it's fixed.
Pip [happy]: You look just like a friend of mine! Old Mole. He chips frost off the pipes and makes lollies out of it.
Mole [neutral, neutral]: Wrong. Wrong. It goes like this.
Pip [worried]: ...He was better at listening, though.
(Whatever has hold of him, talking won't break it.)
Pip [worried]: Last time something was this stuck, I farted on a king.
Pip [worried]: That was a king, though. This is a nice mole. Probably nice. Under the swirl.
```

- "Nobody past" lightly echoes the Mouldworks worker line "Nobody gets past the gate". That's meant as a faint foreshadow, and it commits to nothing. Cut it if it points too hard at the twist (`plot_twist_later_series...`).
- The last two Pip lines are the hint to fart. They also carry the canon point that waking a friend this way feels rude (`the_swirl_eyed_frog_drummer`).

### mole_hypnotised_again (optional, for a second talk)

`villager.gd` replays the same conversation each time. If a second, shorter one is wanted, it needs one more export on the villager.

```
== mole_hypnotised_again
(Tink. ...Tink.)
Mole [neutral, neutral]: Nobody past.
Pip [worried]: I'm going to have to, aren't I. I'm really sorry in advance.
```

### mole_wakes (plays as he wakes, Pip held still)

The purple smoke leaving and drifting toward the horizon is canon hint 2. Pip apologises loudly, as canon has him do for the frog.

```
== mole_wakes
(The smell arrives. The mole's goggles fog over from the inside.)
(Something purple leaves him in a little puff, like a sneeze going the wrong way, and drifts off toward the horizon.)
Mole [surprised, grumpy]: Hrrk. What. Who's boiling cabbages in my— oh.
Pip [worried]: SORRY! Sorry. I'm so sorry. You were swirly and you wouldn't move and it's the only trick I've got.
Mole [angry, grumpy]: Oh, that's dreadful. That's genuinely dreadful.
Mole [worried, scared]: ...The tapping's stopped. Why was I tapping? How long was I standing here?
Pip [happy]: Ages! You said it was wrong. It wasn't wrong. It was a nice tune.
Mole [neutral, grumpy]: Never mind. Go on, get past. I'm going to stand somewhere with wind.
```

The mole's first, second and last lines are from the current `slice.txt`, kept because they've been played and work.

### mole_awake (talking to him afterwards)

```
== mole_awake
Mole [neutral, grumpy]: I'm still upwind of you. I'd like to keep it that way.
Pip [happy]: My friend Old Mole would like you. He's grumpy too, but nicely.
Mole [happy, sly]: Old Mole? Never heard of him. Sounds like a sensible sort.
Mole [neutral, grumpy]: Mind how you go, {peach}. And mind the wind.
```

- "Peach" is canon for what locals call Pip, and `{peach}` is a kept word.
- The mole's name isn't canon. "Gogglemole the Tinker" is only Meshy's file name, so he stays "Mole" until Mike names him.

### slice_end (optional, on the stream, the slice's last screen)

```
== slice_end
Pip [happy]: Right, feet. We're going in. You'll dry. Probably.
Pip [neutral]: She's out there somewhere. Further on. Always further on.
```

Both lines **[canon]**, from `mid_step_into_the_marsh`, moved to the end of the slice. Skip this if the canon opening should stay whole.

## Part 2: the opening marsh (the `m1_` screens on main)

These are the speaking beats on the 19 walkable opening-marsh screens, in story order. They're beyond the slice, so they're for reading, not wiring. The puddle toad and the generic marsh folk are left out, because the other account's PR 83 (barks for the opening marsh and hub 1) already covers them.

### puddle_first (m1_first_puddle, beat B28)

```
== puddle_first
(Pip steps in the puddle. He stops. He looks down. A long silence.)
(He lifts his foot. The footprint stays, glistening. He steps again, just to check. Still there.)
Pip [surprised]: ...look at that. Look at the definition.
Pip [happy]: I made that. That's mine. That's going to be there FOREVER.
(He does not give the controls back for a while.)
```

```
== puddle_another
Pip [happy]: ...oh, another one.
```

```
== puddle_first_return
Pip [happy]: Still there. Told you. Forever.
```

The first line and "...oh, another one" are **[canon]** wording from `the_first_puddle`.

### first_tub (m1_first_tub, beat B29)

The ice cream is blast leftovers (`pip_2_ice_cream...`). Nobody is here to count it, so it's just joy.

```
== first_tub
(A tub sits on a hummock, a little dented, lid on. Frost on the side, in a marsh, in the sun.)
Pip [surprised]: Is that... it is. It IS. Ice cream!
Pip [happy]: I said "is any of it ice cream" and it LISTENED.
Pip [worried]: Is it anyone's? ...Hello? Is this your ice cream?
(The marsh hums. Nobody claims it.)
Pip [happy]: Finders keepers. That's the law. I wrote that law.
```

### frog_log_mistle_asks (m1_frog_log, beat B30, on arrival)

Mistle is panicky, half dimmed and shaken rather than raising an alarm (`the_worried_fairy`).

```
== frog_log_mistle_asks
(Thump-thump... thump. Thump-thump-thump... thump. A frog drums on a hollow log. It isn't quite the marsh's tune.)
(In the reeds, a tiny light stutters on and off like a dodgy bulb.)
Mistle [worried, scared]: Oh. Oh, hello. Sorry. Don't mind me. I'm fine. I'm flickering. I'm fine.
Pip [happy]: You're glowing! Sort of. In bits.
Mistle [worried, scared]: It's him. The drummer. He's always on the beat, always, and today he's... not.
Mistle [worried, scared]: My glow runs on the music. When the beat goes wrong, so do I.
(Her light goes out. Comes back. Goes out.)
Mistle [worried, scared]: His eyes have gone all swirly. I've never seen eyes do that. I don't like eyes doing that.
Pip [happy]: I'll talk to him!
Mistle [worried, neutral]: I tried talking. He just drummed louder.
```

### frog_hypnotised (talking to the drummer before the fart)

```
== frog_hypnotised
Pip [happy]: Hoiiiiiii!
(Thump-thump... thump.)
Pip [surprised]: HELLO!?!
Frog [neutral, neutral]: ...thump... thump... thump-thump...
(Purple turns slowly in his eyes. He doesn't miss a beat, because he's missing all of them.)
Pip [worried]: Oh no. His eyes are swirly.
Pip [worried]: Mistle, I'm going to do something rude. It's for his own good. Look away.
Mistle [surprised, scared]: What sort of rude?
```

The frog stays the first hypnotised creature in the story, and the slice's mole is a stand-in (Mike, 10 Dec), so Pip doesn't say "again" here.

### frog_wakes (plays as he wakes)

```
== frog_wakes
(The smell rolls over the log. The frog's throat swells. Something purple puffs out of him and drifts off toward the horizon.)
Pip [worried]: SORRY! SORRY! I'm really, really sorry! You're a lovely frog and that was a horrible thing to do!
Frog [surprised, grumpy]: Hrrbk. Who — what — which of you was THAT?
Frog [angry, grumpy]: I'll have you know I'm minor royalty. Very minor. But it's on a card.
(He taps the log. Thump-thump-thump. Right on the beat. Mistle's light steadies, all at once.)
Mistle [happy, happy]: Oh! Oh, I'm on. I'm ON.
Frog [neutral, neutral]: ...Why was I drumming it like that? That's not how it goes. Everyone knows how it goes.
```

The frog is a card-carrying Frogmatist (his Story Room hook), and the canon shape is that Pip apologises loudly (`the_swirl_eyed_frog_drummer`).

### frog_log_after (Mistle and the frog, afterwards)

```
== frog_log_after
Mistle [happy, happy]: Thank you. Truly. Sorry. Thank you.
Mistle [worried, scared]: Is there a mat? There's always a mat somewhere. I like to wipe my feet when I'm thankful.
Pip [happy]: You haven't got feet! You fly!
Mistle [surprised, neutral]: ...I'd never thought of that. I'm going to wipe them anyway.
Mistle [happy, happy]: I'm off to the festival. Everyone is. There'll be music that's ON the beat. You should come.
Pip [happy]: A festival! Will there be ice cream?
Mistle [worried, neutral]: There might be. People are... careful about it. You'll see.
```

```
== frog_awake
Frog [happy, happy]: Thump-thump-thump. That's the one. That's how it goes.
Frog [neutral, sly]: Between you and me, I've drummed for royalty. Me, mostly.
```

- Mistle's mat panic is her Story Room hook (the Reformed Church of the Damp).
- "Careful about it" plants the wary folk without anyone rationing yet (`pip_2_ice_cream...`). Whether the festival has anything to do with the ice cream is open (Q5), and this doesn't answer it.

### firefly_comes_down_the_hill (m1_camp_dawn and m1_hill_path, beat B31)

The canon shape: she tracks him by his farts, arrives a day behind, bruised from the whip, one torn wing still showing, with one flicker left. She says she isn't here to take him back, he doesn't quite believe her, and he promises to her face to go back. It's warm and small-scale. Her shipped lines set her voice.

```
== firefly_arrives
(Dawn. Pip wakes in the hollow. Something small is coming down the hill, very slowly, landing every few steps.)
(It's an amber light. It goes out. It comes on again, smaller.)
Pip [surprised]: ...Firefly?
Firefly [happy, happy]: Told you. I can smell you from miles away.
Pip [happy]: FIREFLY!
(He runs. He stops. One of her wings is still torn.)
Pip [worried]: Your wing.
Firefly [neutral, neutral]: It's mending. It just doesn't know it yet.
Pip [worried]: Have they sent you? To bring me back?
Firefly [angry, grumpy]: Nobody sends me anywhere. Not any more.
Firefly [neutral, neutral]: I'm not here to take you back, Pip.
Pip [worried]: ...You're sure?
Firefly [happy, sly]: You're doing the face. The face that doesn't believe me.
Pip [worried]: It's my normal face.
Firefly [happy, happy]: It's a bit your normal face.
(Her light gutters. She sits down on the flat rock with the dent, harder than she meant to.)
Firefly [worried, scared]: I spent it all getting here. There was something in the dark on the way. It drank the light right out of me.
Firefly [worried, neutral]: I've got one flicker left. That's it.
Pip [worried]: Then don't use it. Save it. For something good.
Firefly [happy, happy]: You remember that.
Pip [happy]: I remember everything you say. Mostly.
```

```
== firefly_feeding
Firefly [neutral, sly]: There is one thing that tops me up.
Firefly [neutral, sly]: You're not going to like how.
Pip [surprised]: Ice cream?
Firefly [neutral, sly]: After the ice cream.
Pip [surprised]: ...Oh.
Firefly [happy, sly]: Mm-hm.
Pip [happy]: OH. I'm USEFUL!
(Prompt: Fart, then Feed.)
(Firefly flies straight through it. She comes out the other side glowing, and coughing.)
Firefly [happy, happy]: That's horrible. That's wonderful. Do it again in a bit.
```

```
== firefly_promise
Pip [worried]: Are they all right? Badger and Owl and Old Mole and Snail?
Firefly [happy, happy]: They stayed to help the others. They're fine. They're better than fine.
Pip [worried]: I'm going to go back for them. When I've found her. I promised.
Pip [neutral]: I'm promising you too, now. To your face. So it counts double.
Firefly [happy, neutral]: I know you will. That's why I came. Somebody's got to keep you lit till then.
```

- "I can smell you from miles away" echoes her shipped summit line. "Save it. For something good" calls back her shipped "I'm saving mine today. For something good."
- She only says "something in the dark". She doesn't name or explain the murk (`how_does_firefly_follow_pip...` has her meet the murk, and nothing more is said about it).
- She asks about the friends without spending the promise, which is kept mid-series (`the_friends_promise_and_the_skip_offer`).
- Feeding is fart plus a second Feed action, so the prompt names actions, never buttons (CLAUDE.md, input rule).

### squirrels_run (m1_reed_bridge, beat B33)

```
== squirrels_run
(Something rustles fast along the reed tops, coming their way.)
Firefly [surprised, scared]: Squirrels! Run!
Pip [surprised]: RUN!
```

"Squirrels! Run!" is **[canon]** (`squirrels_run`). After they've outrun her, the squirrel calls after them:

```
== squirrel_gives_up
Squirrel [angry, grumpy]: Fine! FINE! I'll just keep it, shall I? Letter for a {peach} on legs! Last chance!
Pip [surprised]: ...A letter? For me? I'm a peach on legs!
Firefly [surprised, neutral]: Pip, she's getting away!
Pip [happy]: I'm chasing HER now!
```

### squirrel_cornered (m1_cornered_stump, beat B34, which is brainstorm itself)

The squirrel reads Owl's letter aloud, because Pip can't read. The letter's contents come from the squirrel's Story Room record: the works are going back up, the song is being taught, everyone's fine, eat the lollies slowly. How the letter got from the Hollow to the marsh is open (Q13), so she doesn't say.

```
== squirrel_cornered
Squirrel [angry, grumpy]: All right! All RIGHT. You've got me. Nobody's ever got me. I've been got.
Squirrel [neutral, neutral]: Treetop post. One letter, one {peach}. Sign here. ...You can't sign, can you.
Pip [worried]: I can't read either. Could you... read it to me?
Squirrel [neutral, sly]: Reading's extra. ...Oh, go on.
Squirrel [neutral, neutral]: "Pip. The works are going back up. We've got the big vat warm again, and Old Mole says the first batch is nearly proper."
Squirrel [neutral, neutral]: "I'm teaching the old song to the little ones. They get the middle wrong, the same as you did. I don't correct them."
Squirrel [worried, neutral]: "Everyone's fine. Badger is carrying too much, but he's happy, so we let him."
Squirrel [worried, neutral]: "Eat the lollies slowly. We'll be here. Owl."
(The squirrel sniffs. She sniffs again, more crossly.)
Squirrel [angry, grumpy]: There's something in my eye. Treetop post gets things in your eye. It's the speed.
Pip [happy]: They're all right. They're ALL right.
Firefly [happy, happy]: Told you.
Squirrel [neutral, neutral]: Look. If you ever need word carried, along the tops, I'm your squirrel. Free. Once.
Squirrel [happy, sly]: And between us, there were three Mothrags. The middle one was the handsome one. Don't let anyone tell you different.
```

- Owl's lines draw on her shipped voice and on the canon Hollow-rebuilding details (`le_hollow_rebuilding`). The letter is the beat's payoff, but the beat is only brainstorm, so the whole scene is Mike's to keep or bin.
- "Carry word along the tops later" is the beat's own setup. The Mothrag line is her Story Room hook, a wrong belief stated as a claim.
- Owl's letter keeps the promise warm without spending it.

### toad_house_refuses (m1_toad_house, beat B35)

He's not hypnotised and not a villain, just a neighbour who hates the music and says no to everything. He comes round later, at a finale, not here. His sign reads "NO MUSIC. NO VISITORS. NO." **[canon text]**.

```
== toad_house_refuses
Pip [happy]: Hoiiiiiii!
(The door opens one toad-width.)
Toad [angry, grumpy]: No.
Pip [surprised]: I haven't asked anything yet!
Toad [angry, grumpy]: No to that as well.
Pip [happy]: I could hum you something! To cheer you up!
Toad [angry, grumpy]: Can you read? Course not. It says no music. It also says no visitors. And then, so there's no confusion, no.
Firefly [happy, sly]: I could give you a bit of light? It's dark in there.
Toad [neutral, grumpy]: It's dark in here on purpose.
Pip [worried]: Do you want a mat? Everyone here has a mat.
Toad [angry, grumpy]: I don't wipe my feet. I've never wiped my feet. That sign at the start of this marsh is a personal attack.
(The door closes. From inside, faintly, the festival tune. Then a cushion being put over something.)
```

```
== toad_interior
(The toad sits in an armchair facing the wall.)
Toad [neutral, grumpy]: Still no.
```

Never wiping his feet and taking the village sign as a personal attack is his Story Room hook (the Unwrung).

## Who speaks, and their portraits and voices

| Speaker label | Who | Portrait set | Babble preset | Default mood |
|---|---|---|---|---|
| Pip | Pip | from the rig (not in the RunPod set) | none: Mike voices him | none |
| Mole | the slice's mole tinker | being added to the RunPod set | `mole` | grumpy |
| Mistle | the worried fairy | `mistle_steady` ref | `fairy` | happy |
| Frog | the swirl-eyed frog drummer | `frog_drummer` ref | `frog` | happy |
| Firefly | Firefly | `firefly_bright` ref | none yet | needs a preset |
| Squirrel | the post-runner | not in the ref list yet | `squirrel` | happy |
| Toad | the toad who won't | `the_toad_who_wont` ref | `toad` | neutral |

The speaker label is what the text box shows and what `Babble` looks up, in lower case, in `presets.json`. "Mistle" and "Firefly" have no preset yet. Either add `mistle` and `firefly` entries, or let a label point at a preset (Mistle → fairy).

## Answered (Mike, 10 Dec 2026)
1. Pip speaks in the slice as silent text, until his real recordings exist.
2. The canon opening is split: `slice_arrival` plays on the marsh the first time Pip arrives, and `slice_end` plays on the stream the first time he gets there.
3. The mole stays plain "Mole".
4. "Nobody past" stays, as a faint foreshadow.
5. The frog stays the first hypnotised creature in the story. The slice's mole is a stand-in.
