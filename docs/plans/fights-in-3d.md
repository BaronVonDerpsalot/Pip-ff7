# Fights in full 3D (2026-12-28)

Stage 1 has the user's yes ("Yes, start with the road", 2026-12-28) and was judged good the same day (THE-151). Stage 2 followed; it is item 236 on the review list. The Strand road's fights and 236 are all the fights the new game has so far, and the old game's stay as they are. It came from review items 236 and 241: "Hard to judge the fight with the pre-rendered backgrounds, don't want to feel stuck in an old setup. Expects animations and effects once it's in full 3D."

**The idea:** the fight happens where Pip is standing. The town stops, the camera swings low to the side, and the same Pip and the same foes face each other on the road. No painting, no second set of models. The menus, numbers, waiting and notes stay as they are.

**What already exists:** Pip and the foes in a fight are live 3D models, but each is filmed on its own and pasted flat over a painting (`TurnFight._build`). The road's Pip and foes are already standing in the clearing when the fight opens. `scratch/road_fights/in3d.tscn` makes a still of them from a battle camera with today's menus on top. The swirl already keeps the town in memory, so there is nothing extra to load.

**What it doesn't fix:** the Strand road is still plain blocked-out ground. Fights there will look as good as the road does, so the road's look (THE-390) matters more than it did.

## Stages
1. **The road fights move into the world.** Battle camera, fighters on real ground with real shadows, and every move, number and effect placed from 3D. The help line moves so it stops covering the foes. The biggest job, because the fight's movement is all written in flat screen positions. Ends with: the three Strand road fights played start to end in 3D.
2. **Proper movement.** The camera pushes in on a hit and round on a win. Foes wind up before a blow. Murk blobs squash, burst and splat. Pip gets a hit, a dodge and a victory dance, from the clips he has.
3. **Farts as a show.** The timed tap, the living cloud and foes going green, as `battle-design.md` section 7 has it (THE-152, THE-153). Toot came first and was judged "love it! yes to shows for all"; now every fart has one, and Trouser thunder and feeding Firefly too (item 276 on the review list).
4. **Everywhere else.** Fights off the road (THE-151) and in the regions use the same set-up, and the painted backdrops go. THE-39, repainting them, would be dropped.

## What it changes if picked
- `battle-design.md` section 6 says regions keep painted backdrops (picked 2026-12-17, before the game went 3D first). Stage 4 replaces that.
- No money: no new models are needed for stages 1 to 3.
- To check at stage 1: the frame rate on a phone, since the town is drawn during a fight, which it isn't now.
