# Handover: battle system planning thread (2026-12-17)

The plan is `docs/plans/battle-design.md` on main. Every pick below has a DECISIONS line dated 2026-12-17. All plan PRs are merged: 208, 210, 211, 213, 214, 215, 216, 217, 218, 219, 220, 221, 222.

## Picked by the user
- Party: Pip plus Firefly, from Wickwater on. Firefly has her own time gauge and runs on Light. At zero Light she dims, which counts as knocked out. Pip relights her with Feed (costs FP) or a relight treat.
- Growth: light levels plus new farts from the story. The level cap is about 30, and par reaches about 14 at the general.
- Losing: classic game over, back to the last save, but only when the whole party is out (Pip down and Firefly dim). Firefly can revive Pip with Pong salts.
- Overworld fights happen on a 3D clearing of the current biome. Region fights use painted backdrops.
- Fart moves (section 7): Mixamo clips retargeted onto Pip's own rig (never replace the rig), paused at their peak, with an Expedition 33-style timed tap. Perfect gives the biggest, trippiest fluid-sim cloud. The tap applies to farts only for now.
- Toxic foes (section 7): foes get greener and bulgier with each fart. A fart kill makes them go green, bulge their eyes and vomit (the blob bursts instead).
- Grinding (section 8): normal foes never scale; far below Pip they flee or lose at once. Bosses rise by half the gap between Pip's level and par. EXP fades gently but never to zero. Grinders unlock extras.
- Items (section 3): ice lolly and Twin lolly for HP, ice cream and Triple scoop for FP, Pong salts, Sherbet spark and fountain, Knickerbocker glory, and buff treats (Fizzy pop, Wafer shield, Hundreds and thousands, Gherkin, Brain freeze, Toffee, Pond mint, plus the Sniff command). FP replaces "gas" and "wind" as the fart meter's name. Pip hates savoury food except gherkins.
- THE-34 and THE-37 were cancelled with the user's yes.

## Still proposals (the user hasn't confirmed)
- Section 8's numbers: par levels, fight-length targets, win-rate targets (99% for normal fights, 70 to 85% for bosses), and the Story / Normal / Hard setting.
- Section 9: weaknesses, foe tells, ambushes, rewards screen, bestiary, repeat-last-command and 2x speed, teaching, sound, settings, and heal and save points. The user was asked to strike anything unwanted and hasn't answered yet.
- Firefly's move list and the fart unlocks per region (section 3 table). Names are placeholders throughout.

## Board (Linear, M9)
- THE-148 battle core: Todo, owner Code. A build thread is running, told not to merge while the user is away.
- THE-150 foe roster on paper: Todo, owner Planning. A build thread is running, and was told about sections 3 and 8 and the grinder simulator runs.
- THE-149 first real fight (Steam Baths tail): Backlog, blocked by 148.
- THE-151 overworld encounters and the 3D clearing: Backlog, blocked by THE-145 and 148.
- THE-152 fart moves (spin-and-jump first): Backlog, blocked by 148.
- THE-153 toxic foes (one creature first): Backlog, blocked by 148, best after 152.

## What a fresh account should do first
1. Read `docs/plans/battle-design.md` and the 2026-12-17 DECISIONS lines.
2. Check the THE-148 and THE-150 issues and their branches or PRs for progress, and pick them up there. Their briefs are the issue text plus the plan.
3. Ask the user to confirm or strike section 9, then mark the plan.
4. Use Sonnet for the builds. Pip's rig is high-stakes.
