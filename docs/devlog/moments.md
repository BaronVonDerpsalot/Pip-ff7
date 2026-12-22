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
