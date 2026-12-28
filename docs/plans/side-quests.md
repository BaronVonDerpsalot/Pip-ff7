# Side quests: a reason to do them

Proposed 2026-12-28 for the user to mark up (THE-379). **Nothing here is agreed, and nothing is built from it before his yes.** He reads and edits it as a Claude Doc, which wins where the two differ: https://claude.ai/artifact/LA6qN6VQbkzHpkahQMUnNJ

What he asked for: DECISIONS, 2026-12-28. How quests work today: `../recipes/quests.md`.

## Why Pip would bother

- **Pebbles**, and a shop to spend them in.
- **Something you can't buy.** Every side quest also gives him one thing of its own: a cap, a rubber ring, a kite for the kart.
- **People remember.** Whoever he helps greets him differently afterwards, and turns up in the crowd at the big moments.

## The shop

**One travelling cart, run by Posy Pockett, a hedgehog.** She parks in every district Pip gets to, so it's one shop to build, with a new shelf each time. Everything is laid out on the cart. Pip looks along it, tries things on, and only then pays.

| On the cart | For example | Pebbles |
| --- | --- | --- |
| Silly and cheap | A pinch of something that turns Pip's farts pink, green or orange for the day (never purple, that's the murk's) | 10 |
| Things to wear | A tea cosy, a colander, an enormous bow tie | 30 to 60 |
| For his corner at Tad's | A rug, a jar lamp, a very bad painting of a boat | 40 to 80 |
| The one to save up for | A magnificent hat, on the top shelf from the first day | 200 |

Finishing everything in Wickwater pays about 600 pebbles, and the only thing to buy there is a sash for 20. Nothing in The Divide pays any yet, so its quests and washing game would start to.

## Spotting somebody in trouble

1. **You hear them first.** They shout in their own babble as Pip gets near, with the words in a small bubble at the edge of the screen on their side.
2. **Then you see them.** They're waving a big red spotted handkerchief, and you can see what's wrong: stuck, sunk, or up something they can't get down from.
3. **The mark comes last, close up.** It's a green handkerchief instead of the gold "!", which stays for the main story.

If Pip walks past, they give up after a couple of shouts, and they're still there next time. Once he's helped, they wear the handkerchief round their neck, so you can look round a town and see who he's helped.

## Keeping track of several

The pause menu's Quests page already lists every quest Pip has taken on, and you can pick one to follow. During play you only ever see that one. The Divide has less than Wickwater: one line of text at the top, and no minimap, marks or trail. So:

- **Three show under the minimap:** the one you're following, with its trail, and one line each for two more.
- **The Quests page splits into Main story, Helping out and Done,** and says who asked and where they are. The Jammed Gate goes in too, as it's missing today.
- **Take on as many as you like.** Nothing runs out or fails.
- **Tiny ones never reach the list.** If it's over in a minute, it just happens.

## Six to try it on, all in The Divide

| Who's in trouble | What Pip does | What he gets, besides pebbles |
| --- | --- | --- |
| **Posy Pockett**, whose cart has sunk in the mud. She's the first one he meets | Farts it out | The shop opens, and he picks one cheap thing for free |
| **A small mouse**, whose kite is stuck on the roof of the Leaning Fifteen | Climbs up. Pell, who won't come down, has decided the kite is a visitor | The kite, to fly behind the kart |
| **A snail postman**, with three letters and the wrong month | Takes them to three doors *(goes on the list)* | A postman's cap |
| **A goat on a post** in the middle of the harbour, who says he's fine | Drains the harbour, once the Jammed Gate is done *(goes on the list)* | The goat's rubber ring |
| **A very large badger** at a dark boardwalk at dusk, offering to see Pip home in case Pip is scared | Walks him home, slowly | A jar lamp for his corner at Tad's |
| **A goose** who isn't in trouble at all, and borrows ten pebbles | Lends them, or doesn't | Nothing. In the next district the same goose is properly stuck, wearing a very nice hat. Then he gets the hat |

## Where I'd push back

1. **Don't sell kart parts.** On the racing page we agreed most of them come from people Pip has helped. If they're on a shelf, helping is worth less.
2. **Nothing on the cart makes Pip better at anything.** Otherwise Christine buys the useful one and not the funny one.
3. **Six first, then lots.** Once these feel right, new ones are mostly words and a place to stand.
4. **Never two people shouting at once.** Red Dead has miles between strangers, and The Divide has streets.

## The order I'd build it in

1. Posy's cart, her quest and the shop, with pebbles paid in The Divide.
2. The shouting, the handkerchiefs and the list. The Divide gets a minimap, marks and a trail here too.
3. The other five quests, after you've read their lines.

It starts once The Divide is joined to the next district, because that work is changing how quests are saved. The models would be made without spending credits.

## What I need from you

- [ ] **Is this the right stuff to sell?** What would Christine save up for?
- [ ] **One travelling cart, or a different shop in each town?** I'd go for the cart.
- [ ] **Which of the six stay?**
- [ ] **Should the cart visit Wickwater as well?** I'd say yes, once it works in The Divide, because that's where Christine's pebbles are.
- [ ] **Can this skip the polish limit?** There are 13 unfinished polish jobs and the limit is 5. Your OK for The Divide doesn't cover a shop and a list that every district uses.

## For whoever builds it
Not in the doc.
- **Wait for THE-378**, which moves The Divide's quest and race memory into the save. It owns the quest log until it merges; this work starts from its version.
- **Clothes:** `scripts/pip_hat.gd` rides his head bone and is put on every 3D Pip, but knows one hat. Make it take any hat, then add the neck. Pip's master rig is never touched.
- **Paying:** `pebbles:-20` and the check `pebbles:20` already work in `lines/story_3d.txt`. No talk or script in The Divide pays any yet.
- **The 600** is quests 230, minigames 165, rooms about 180, the well 30 and the first bin 25, added up from the code on 28 Dec, not from a playthrough.
- **Marks** come from `WorldMapData.quest_markers()` and `scripts/quest_guide.gd`, which The Divide doesn't use. It has only `DivideQuest._build_strip`'s line of text, so the map, marks and trail have to be brought in.
- **Tried already:** farting, knocking on doors, the tide levers and climbing are all in The Divide. The walk home is `scripts/quest_followers.gd`'s idea, in Wickwater only.
