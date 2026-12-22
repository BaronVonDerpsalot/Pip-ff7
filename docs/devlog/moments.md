# Dev-log moments

A running list of the notable fails, absurd moments and hard-won fixes from making Pip FF7. It feeds the credits "dev log" gag (THE-179), where the creator beats his head against a wall in time to the music and each mistake lands harder.

How it's kept (all accounts, A, B and C): the rule is `docs/planning.md`, "Dev-log moments". One line per moment, appended at the bottom, deadpan, no blame, no owner names (say "the user").

Format: `- YYYY-MM-DD [m35|wgv|hsm] <one flat sentence> (<cost or fix, optional>) — <THE-n or PR #n, or —>`

Then post the same line as a comment on THE-179: `Moment: <line without the date>` and sign `— <agent>, <nickname>`.

## 2026-12-18
- 2026-12-18 [A] The painting pipeline produced a day of stretched mush. Everything was stretched to the wrong aspect ratio, and it was confidently reviewed as "style". — THE-179
- 2026-12-18 [A] A pod ran 20 minutes without painting anything, because the address was never set in the second shell. (The watchdog stopped it, which is its entire job.) — THE-179
- 2026-12-18 [A] The people and sign masks were swapped, and the RunPod bill ended 38 cents over the 50 cent cap. — THE-179
- 2026-12-18 [A] Someone confidently said the goose's ink lines came from the shader. They were baked into the Meshy texture from the flat concept the whole time. — THE-179
- 2026-12-18 [A] "The mushy fruit is down to my texture compression." It was the generator. — THE-179
- 2026-12-18 [A] The first variant kit produced mirror-house freaks: villagers and houses mirrored down the middle into something nobody ordered. Fewer variants, better seeds. — THE-179
- 2026-12-18 [A] Fourteen versions of a roof, and the fix was a different seed. — THE-179
- 2026-12-18 [A] A pod idled overnight, billing quietly and painting nothing. This is why there is a kill switch. — THE-179
- 2026-12-18 [A] 3D arrived and ended the painting run. The ten painted Wickwater scenes stay on main as the fallback, in case anyone needs reminding what it cost. — THE-179
- 2026-12-19 [A] The probe walked Pip a full kilometre round the Bog Organ's pond without ever being "stuck", because he never stopped moving. The goal was 276 m away. — THE-179

## 2026-12-22, caught up from the history and the board
- 2026-12-09 [m35] The babble voices were stunted, so they were made to run longer, at which point everybody was audibly speaking English. (New scripts in gibberish; on 21 Dec, free packs replaced the lot.) — THE-246
- 2026-12-13 [m35] GitHub kept refusing permission, and the cause was the owner's own name. (It took four rulings to settle where the name may go.) — DECISIONS 2026-11-24 to 12-16
- 2026-12-18 [m35] The fifth way of hiding Pip behind things was merged at 14:24, with ten scenes rebuilt. At 22:24 the game went 3D, which hides him for free. — #256, #269
- 2026-12-21 [m35] The Windows build left out 27 creature and prop files, and every probe said PASS. (It is now checked by playing it.) — #387
- 2026-12-21 [m35] Nothing could be saved in the 3D world, which by then was the game. — #398
- 2026-12-21 [m35] One evening's game log held the same error 130,628 times. — THE-239
- 2026-12-21 [m35] A strip of Wickwater 52 m wide counted as 12 m high with nothing drawn there, so the trees floated. — #401
- 2026-12-21 [m35] The big lake was built on the wrong map, and taken out again. (The user: "The lake needs to be in wickwater....") — THE-234
- 2026-12-21 [m35] A frame cap also capped the probes, so every speed test read 33.3 ms whatever was done. — THE-227
- 2026-12-22 [m35] The automatic checks were failing on runs that had passed. — #408

## 2026-12-22, from wgv's own chats
- 2026-12-22 [wgv] The quota ran out in the middle of the night, so every job downed tools with the work half done. (About three and a half hours lost; one fix sat written and never run.) — THE-247
- 2026-12-21 [wgv] A layer of "grass jam" the user had switched off was still being built, and froze the game about 30 times in 42 seconds of running. (Found by timing every frame.) — THE-227
- 2026-12-19 [wgv] The user pulled the latest game, got a wall of merge conflicts, and then Godot kept crashing on boot. (59 files were put back and reimported; the cause was never reproduced.) — PR #296
- 2026-12-20 [wgv] Claude mistook the user's own drawing of Firefly for one of its results, and painted 20 expressions of a different firefly. (All 20 were redone from the real one.) — PR #349
- 2026-12-20 [wgv] The voxel Pip was hollow, was fixed, and was still hollow. (The second fix stopped his cubes tearing apart as he moved.) — PR #341
- 2026-12-21 [wgv] A minigame frog filled the whole path round the lily pad pool, so the user got past by walking through walls. (The frog now leaves room.) — PR #398
- 2026-12-20 [wgv] Auto mode blocked the merge of the game's new opening, then blocked it again. (It waited for the user to say yes.) — PR #338
- 2026-12-21 [wgv] This account signed its work as a different account, from an old memory. (The user had to say who it was.) — —
- 2026-12-21 [wgv] Each district had its own music, and the 3D world had never played any of it. (The tracks were only wired to the old painted screens.) — PR #410
- 2026-12-22 [wgv] The to-do board filled up and refused new to-dos. (Copies saved, then 50 finished cards deleted.) — —

## 2026-12-22, the other two accounts' share, dug out of their PRs by m35
- 2026-12-09 [wgv] The marsh was given a beautiful glow. Nothing glowed, so the glow was taken out. (The renderer in use didn't show it.) — PR #70
- 2026-12-20 [wgv] Pip was rebuilt out of cubes, and came apart when he moved. (The faces of each cube followed different bones.) — THE-108, PR #341
- 2026-12-20 [wgv] The new houses had holes in the roof, which the user noticed. — THE-218, PR #334
- 2026-12-20 [wgv] The atmosphere was so atmospheric that it hid the doors' names. — PR #335
- 2026-12-21 [hsm] The opening pretends the game is broken. Quitting it early could then hang the game. (Fixed 29 minutes after it was merged.) — THE-241, PR #388, PR #393
- 2026-12-22 [hsm] Filling the whole board in the snake game, which is to say playing it perfectly, crashed it. — THE-258, PR #422
- 2026-12-22 [hsm] Holding the fart button as a scene began left Pip charging for good, able only to creep. — THE-241, PR #418
- 2026-12-22 [hsm] The Organ in Organ Courtyard was found to have its back to the courtyard. — THE-242, PR #425
- 2026-12-22 [hsm] Five of the platformer's eleven levels couldn't be finished by anyone. — THE-261, PR #429
