# Her choices, district to district

Christine is asked something in one district, and what she says is standing in a later one when she gets there. The user's idea (2027-01-01);
shown everything under "Agreed", he said "Love them all!" Nothing is built. Wording, names and creatures' details are drafts by Claude.

This is the next step of what Wickwater already does: `../recipes/her-canon.md` (Nanny Thrupp) and `../recipes/canon-questions.md` (the code, and how
to read what she picked). The rules for questions in `canon-questions.md` hold here too.

## How one works
- **Asked in character,** by somebody with a reason to wonder. Never a menu, and nobody calls it a choice.
- **Then a gap,** at least a district long, so that it surprises her.
- **Then called back.** Somebody says "You SAID it'd be a lobster!" In the world it was Pip's guess, and he was right.
- **One big one per district,** plus small ones that cost nothing. Three of everything would triple the work.
- **Same scene, three casts.** The three do the same job in the same place, and only the model and the words change. Load only the one she picked.
- **Asked on the main path,** or asked again at the gate. If it was skipped, a line that needs the answer has a plain version.

## Agreed: the big ones
### 1. What guards the Archduke's gate? (first to build)
- **Asked:** Day 1, The Divide, by the Mudge children. They've heard that something guards his gate, and nobody has dared look.
- **Shows up:** Day 3, Croaksworth's Reach. It won't let Pip up the causeway until he behaves, which is what that district is about.

| Pip says | Who it is |
|---|---|
| "A dragon. Only a small one." | Retired, and always cold |
| "A LOBSTER." | He was meant to be the Archduke's dinner eleven years ago, and they got talking |
| "It's just a hedge. But it's WATCHING." | Still waiting for the gardener who clipped it |

- **Called back:** the Mudge children, afterwards. On Day 5 it could know him during the heist and look the other way (a suggestion: check `cypress-heist.md`).
- **Cost, an estimate:** 60 to 90 Meshy credits and three sets of lines. Ask before spending.
- None of them is scary (`../planning.md`, "Creature mood"). Not a goose: the heist's garden has those.

### 2. What was on the front of the barge?
- **Asked:** Day 2, the Strand, by Mr Larkin, who has looked at the back of it for years and can't bring it to mind. Whatever Pip guesses: "That's it. That's exactly it."
- **Shows up:** on the barge at the Gala (Day 5), and again when it reaches Lowmere.
- **Open:** the three figureheads. About 45 credits, an estimate; nothing has to move.

### 3. What are the frogs singing to?
- The accidental cult at Bell Tower Quay sings to something in the Sunken Quarter (`tidesend-districts.md`), and what it is was left open. Her answer settles it.
- Last to build, with its district. Beautiful, and no jokes there. **Open:** who asks, and the three answers.
- Question 82 in `canon-questions.md` ("Something is breathing under us") is nearly the same. Make them one question.

## Agreed: the small ones, no credits
- **Tad's plane.** While it is in bits on Day 2 he asks what colour to paint its tail. It is that colour from then on, and Pip flies it away on Day 7. Not
  yellow or blue (the cousins) or purple (the murk).
- **Bix** asks what to move into next, and is wearing it the next time they meet. By the Gala he is in Croaksworth's hat whatever she said.
- **The bridge sign** she already picks in The Divide (`dv_sign_*`): somebody in the Reach misquotes it.
- **The crab.** At the end of Wickwater she told Firefly what Tidesend is like (`tale_tidesend_town`, `tale_tidesend_crab`). Nothing in The Divide or the Strand
  remembers it yet. If she said a crab, somebody tells Pip to mind his step when it shifts. A town needs its own line too.

## Agreed: the lore follows her, instead of branching
The user's idea (2027-01-02): "after a day or so of playing, 5 choices came in from Christine, we could have a skill that reads them, and then rewrites
the world lore based on that. That way the writing list never gets massive, and the game stays tight to her choices." Told how it could work, he said
"Excellent. Yes please!" The steps below are Claude's, to be changed as it is tried. Nothing is built.

**The split**
- **Written ahead:** a skeleton. What has to happen, in what order, who is there, and where her answers could matter. One version of everything.
- **Written after she answers:** only what she hasn't reached yet. So five choices make one world, not thirty-two.
- **Still cast ahead:** anything she meets soon after answering, like the gate guard. She may get there the same evening, before any rewrite could reach her.
- So a choice is *quick* (every outcome ships with the game) or *slow* (the outcome is written for her). Each question says which it is.

**One round**
1. Her new answers come in, with how far she has got.
2. Each answer becomes a fixed fact, in plain words, once the user confirms it (`canon-questions.md`). A fact is never rewritten, only added to.
3. Claude lists what the facts touch in the parts she hasn't seen: lines, signs, the glossary, who stands where. Nothing she has seen, or could see before the
   next update arrives, is touched.
4. Claude rewrites those, and shows the user a short before and after.
5. It passes the world rules (THE-480, THE-481, THE-482): her save still works, nothing blocks her, nothing contradicts an answer.
6. The user says yes, and it goes out as an ordinary update (`../recipes/updates.md`). She has it from her next start but one.

**Rules**
- A story part with a slow choice in it ships with a plain version, which is what she gets if the rewrite is late or she never answered.
- New models, voices and cutscenes don't come free with a rewrite. Words do. Plan a slow choice round words, colours and who turns up.
- If she starts a new game and answers differently, the facts are the newest finished answers, or ask the user.
- It becomes a skill once one round has been done by hand and worked (`../recipes/build-a-part.md`, "When something new turns up").

## Proposed: getting her answers to us, and to all her devices
**Waiting on the user's yes.** It changes a decision of 2026-12-23: "Her picks stay in her save and in a text file on her own computer; nothing is sent."

**Recommended: a private Google Sheet with a small script on it as the post box** (Google Apps Script, no cost expected).
- Each copy of the game sends an answer when it is picked, and asks for the others when it starts. With no internet it keeps them and tries again later.
- The user sees them in the sheet, and Claude can read the sheet through Drive.
- It sends the question, the answer, the time, which device, and how far she has got. No name, and nothing else.
- The repo and the update files are public, so the address and its password never go in them. They are typed in once on each device and kept there.

| Other ways | Why not first |
|---|---|
| A small server (Cloudflare) | Quicker to answer, but one more account to look after, and Claude can't read it as easily |
| A cloud folder on her PC | No use on the phone |
| The repo or its releases | Public |
| She or the user sends the file by hand | Works today, but only from a PC, and nothing syncs |

**Her answers sync, her save doesn't.** Each answer counts on every device, but where she has got to stays on each. Carrying on the same game on another device
means sending the save too: the same post box could hold it, but two devices played offline would need a "which one?" question. A later step.

**First steps, after a yes:** the sheet and script, then one test answer from a PC and one from an Android phone, then the in-game side.

## Before building
- **Tidesend keeps saves of its own for now** (`_try_out` in `tidesend.gd`; `../recipes/district-joins.md`, "Saving"), so nothing she answered in Wickwater reaches it until
  the story gets there and that is dropped.
- On a phone her written answers can't easily be read from outside the game (`../recipes/canon-questions.md`). The post box would solve that; without it, show
  them in the game somewhere only the user looks.

Board: THE-471 (the gate guard).
