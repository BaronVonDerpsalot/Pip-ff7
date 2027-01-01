# The battle system: party, loop, growth, foes and encounters

Design thread of 2026-12-17, a proposal for the user to correct. Nothing here is decided until it has a line in `docs/DECISIONS.md`; picks are marked **Picked** once made. It turns the combat spike (`scripts/combat/`, throwaway) into the game's real battle system for M9 ("a turn-based fight plays once in the real game").

## Settled ground
- Battles are turn-based and FF7-style, with time gauges (ATB); the action mode is gone (DECISIONS 2026-12-09). Why: every painted screen has its own angle and scale, so a battle cuts to its own screen at one fixed angle (THE-36).
- No random fights inside regions. Each region has a few monster-filled tails ending in a quest item, plus set-piece fights; random encounters belong to the 3D overworld, off the road, more often the further from it (DECISIONS 2026-12-16, `docs/plans/overworld-design.md`).
- Fights swirl in through murk and play on a painted backdrop of the area (`docs/story/battle-backdrops.md`, 18 painted for the old hubs).
- Firefly is with Pip from Wickwater on and lights dark places (DECISIONS 2026-12-16). Canon: she eats Pip's farts to refill her glow, so farts are both a weapon and her food; feeding is deliberate, the fart button plus R1 (`docs/story/story-all.md`, "Firefly feeds on Pip's farts").
- The fights already placed in the game sidecars (`tools/map_board/specs/game/*.game.json`): Wickwater's Steam Baths tail (murk blob, drooping shroom) and the murk horde at the Organ Courtyard; Tidesend's Bell Tower Quay tail (stilt-lickers), Sunken Quarter tail (murk blob) and the Clog; Tendwell's Glasshouse Row tail (vine thing), the Wilt tail (fungus thing, spore puff) and the fungus; Lowmere's general in three phases.

## What exists (the spike, PRs 73 and 95)
- `turn_fight.gd`: Pip alone against one foe, both live 3D on a painted backdrop, FF7 blue windows. Time gauges; time stops while Pip looks down a list (FF7's Wait mode). Commands: Bonk, Fart (Toot, Stink cloud, Squeaker, Bubble guff, paid in gas, GP), Item, Defend. Hits fill the Limit bar; a full one turns Bonk into "Trouser thunder".
- The battle lab (`battle_lab.tscn`, F1 > battle): five foes (murk blob, stilt-licker, murk wraith, murk brute, hypnotised frog), Sleepy, Stinky and Hypnotised on both sides, the Snoozer fart and Pond mint, a victory screen, EXP and levels carried for the run (not saved).
- All numbers live in `combat.gd` as constants. One foe per fight. The spike's buttons are made at run time, not in the project's input actions.

## 1. Party (**Picked 2026-12-17: Pip plus Firefly**)
Firefly fights beside Pip from Wickwater on; before that (the marsh) Pip fights alone. **Picked 2026-12-17: her own gauge, running on Light**, as below:
- **Her own time gauge and command window**, smaller than Pip's. Commands: **Glow** (murk hates light: steady damage to murk foes, little to others), **Flash** (dazzles: knocks the foe's gauge back, wakes a hypnotised Pip), **Soothe** (heals Pip a little) and, later, one move per region.
- **Light instead of HP and FP.** Every move costs Light. Hits on her drain Light, and at zero she **dims**: that is her knocked-out state. Pip relights her by feeding her (Feed) or with a relight item (section 3, "Treats"); either brings her back, so no separate revive is needed for her.
- **Feed** is a Pip command (the canon fart plus R1): Pip spends FP to refill her Light instead of farting at the foe. That is the battle's main choice: fart to hurt, or feed her to keep the light up.
- Pip's Limit Break can grow a two-hander with her once she's in ("Firefly sparkler": she lights his fart). Optional.

Alternative: Firefly as an assist with no gauge (she acts when fed). Cheaper, but less FF7.

## 2. The battle loop
Keep what the spike has: time gauges with Wait mode, one command window per fighter, FF7 windows, Limit Break. Changes:
- **Up to three foes per fight** (FF7 groups), picked with left and right. Tails and the overworld need groups; one foe is just a group of one.
- **Run** in normal fights (a chance, better when Pip is faster); never in set pieces.
- **Losing** (**Picked 2026-12-17: classic game over**): game over is the whole party out, as in FF7, and the player goes back to the last save. If Pip falls, Firefly fights on alone and can bring him back with Pong salts; it's game over when Pip is down and she is dim (2026-12-17, the user wanting revives both ways). (The softer "try again or back off" was offered and turned down.) So save points need to sit before each tail and set piece.
- An Options setting for Active (time runs while choosing) versus Wait (default).

## 3. Growing stronger (**Picked 2026-12-17: light levels plus new farts**)
- **Changed 2026-12-30** (`../recipes/levels.md`): quests, races and minigames give EXP too, each early level brings something to see, and gear carries most of Bonk and Toughness.
- **Levels**: EXP from fights, a cap of about 30 (par reaches about 14 at the general; the rest is for grinders, section 8). A level adds health and FP, nothing else to manage. A player who never strays off the road is still strong enough for every set piece, so nobody grinds; overworld fights and tails make the bosses easier, not possible.
- **Farts come from the story**, one or two per region, tied to its mechanic, plus Firefly's new move:
  | Where | Pip learns | Firefly learns |
  |---|---|---|
  | Marsh (before Firefly) | Toot, Squeaker | (not yet with him) |
  | Wickwater (music and lights) | Stink cloud, a rhythm fart (its timed tap lands on the music's beat, using the beat clock) | Glow, Flash, Soothe |
  | Tidesend (tides) | Bubble guff, a "low tide" fart (wash the foe's buffs away) | Lantern buoy (lights the field: foes miss more) |
  | Tendwell (growth) | Snoozer, a "compost" fart (Stinky that spreads to every foe) | Sunbeam (heals over time) |
  | Lowmere | the Limit Break's last level | the two-hander |
  Exact names are placeholders until the user names them.
- **Treats** (the user, 2026-12-17): the potions are frozen treats, plus two fixes. **FP** (fart points) is the name for Pip's fart meter everywhere, in battle and in the pause menu (it was "gas" in the spike and "wind" in `lines/menu.cfg`; the quick field gas meter keeps its own name). Names are placeholders until the user names them:
  | Treat | Does | Hi version |
  |---|---|---|
  | Ice lolly | restores some HP | Twin lolly: a lot of HP |
  | Ice cream (one scoop) | restores some FP | Triple scoop: a lot of FP |
  | Pong salts | brings a fallen Pip back with a quarter of his HP (Firefly wafts them under his nose) | none |
  | Sherbet spark | relights a dim Firefly to half Light (Feed also works, but costs Pip FP) | Sherbet fountain: full Light |
  | Knickerbocker glory (rare, late) | everything back for both | none |
  Buffs and tricks, the classic set as treats (**Picked 2026-12-17**, all but hot sauce, which became the gherkin; names placeholders):
  | Treat | Does (FF equivalent) |
  |---|---|
  | Fizzy pop | Pip's time gauge fills faster for a while (Haste) |
  | Wafer shield | halves damage taken for a while (Protect) |
  | Hundreds and thousands | heals a little every few seconds (Regen) |
  | Gherkin | his next fart hits twice as hard, with a sour green-gold cloud (power up). His one savoury love, so he crunches it with glee |
  | Brain freeze (thrown) | the foe's gauge slows right down (Slow) |
  | Toffee (thrown) | the foe is stuck and loses its next turn (Stop) |
  | Pond mint | cures Stinky, Sleepy, Hypnotised and Murky (Remedy) |
  | Sniff (a command, not a treat) | Pip sniffs the foe: shows its health and what it hates (Scan) |
  Pip hates savoury food, except gherkins (the user, 2026-12-17), so every treat he eats is sweet; the gherkin is the one exception. A savoury drop from a foe could be a gag item he refuses to eat but can throw.
  Narrowed 2027-01-01: for anything new, he likes ice cream, ice lollies and pickles, gherkins most of all. The treats above stay.
  Most buffs also exist as fart or Firefly moves later (Bubble guff is already Protect), so treats are the early or emergency way to get them.
  The marsh berry and bog mint already in the menu stay as cheap early finds. Items from tails, side spots and the trader; cures (Pond mint) stay as in the lab.
- **Keepsakes** (the lab's drops) stay as collectables, with no stats.
- No gear, no materia, no stat screens beyond health, FP, Light and level. **Replaced 2026-12-28:** gear has numbers, like FF7 (`side-quests.md`).

## 4. Foes
- **Status effects use the standard words** (**Picked 2026-12-28**): Blind, Poison, Stun, Sleep, Confuse, Slow, Stop, Haste, Protect, Shield, Regen. No made-up names; jokes go in the descriptions (`docs/recipes/battle-data.md`, "Statuses").
From the creature kit and the sidecars, about three normal foes per area plus each set piece:
- **Marsh and Wickwater**: murk blob, drooping shroom, hypnotised frog. Set piece: the murk horde at the Organ (music and lights: Firefly's light and Pip's rhythm fart keep the instruments playing).
- **Overworld A and Tidesend**: stilt-licker, murk blob stack, murk wraith. Set piece: the Clog (tides: the fight's water level rises and falls, changing who can reach whom).
- **Overworld B and Tendwell**: fungus thing, spore puff, vine thing (new), murk brute. Set piece: the light-hating fungus (growth: Firefly's light makes it shrink, darkness makes it grow).
- **Overworld C and Lowmere**: murk wraith choir, reed brute, swirled villager shapes (the Smoke Basin's wisps). Set piece: the general, three phases, needing all three mechanics (THE-80).
- Hypnotised villagers are freed, not beaten (the lab's "freed" ending): a fart snaps them out, and they thank Pip.
- Overworld foes match the biome Pip stands in.

### Possibility for The Clog: the many chins (2026-12-27)
An idea the user wants kept for when the Sluice Works boss is built. It is **not decided**, and nothing is planned or built from it.
- **The chins are the fight.** Each chin is a flap of sludge that only surfaces at certain water levels, using the fight's rising and falling tide.
- A fart under a chin ripples all the way up, and the wobble gets worse each time.
- Every chin that goes lets some of the jammed water through, until the whole lot pops like a plughole.
- **It has to be menacing first** (the user's "good point", and the 2026-12-18 creature art rule). Chins are funny, so The Clog starts silent and still, only a shape in the dark water. Then it lifts its head, and the chins keep on coming.

## 5. Encounters
- **Tails inside regions**: visible foes on the painted screen that Pip walks into, as the spike's blob does; once beaten they stay gone (the sidecar's `when: once`). No random rolls inside regions.
- **Overworld**: random, off the road only, the rate rising with distance from it (the land's encounter zones, THE-145). Each zone lists its foe groups by biome.
- **Set pieces**: scripted from the quest steps, with their own music mood ("battle" on the layered engine) and backdrop.
- Data: one foe file per foe (name, model or kit creature, stats, moves, rewards) and one group table, instead of `combat.gd` constants, so adding a foe never touches code.

## 6. Backdrops
Road fights stand in the world itself, with no painting (**Picked 2026-12-28**); the rest may follow: `fights-in-3d.md`.
- **Regions**: about three painted backdrops per region, remixes of its districts, from the same painting pipeline (the battle shot worked in blockout round four, `docs/recipes/blockout.md`). The old hub backdrops stand in until then. Paid: cost first (THE-39).
- **Overworld** (**Picked 2026-12-17: 3D clearing**): fights stay in 3D, on a small clearing of the current biome built from its prop kit, with the same fixed battle camera. No painting needed, and the fight looks like where Pip was. Alternative: painted backdrops per biome (about 12 paintings).

## 7. Fart moves: a show, a timed tap and a live cloud (the user's idea, 2026-12-17)
Every fart is a little performance, and the cloud depends on how well the player times it.
- **The show**: each fart move is a short animation that builds to a fart aimed at the foe. Early examples from the user: spin, jump, stop smoothly at the top of the jump and fart down on the foe; rush the foe, skid to a stop facing away and fart. As Pip learns new farts and the foes get tougher, the moves get weirder and funnier: he reads a book, then farts; he does a handstand, then farts.
- **How they're made**: Mixamo clips retargeted onto Pip's own rig (never his rig swapped; `docs/recipes/pip-rig.md`). Each move is a clip, a **hold** (the clip pauses or slows at its peak, which most clips allow), the fart, and the rest of the clip. Ears, brows and face are keyed by hand on top (a squint, the cheeks puffing). The hold is where the timing happens.
- **The timed tap** (Expedition 33 style): during the hold a ring closes on Pip, and the player taps `talk` as it closes. Perfect gives the biggest, trippiest cloud and the most damage, plus a little extra Limit; Good gives a normal cloud; a miss gives a sad little puff for half damage. The window is generous and an Options setting can widen it or turn timing off (always Good). In Wickwater the window lands on the music's beat. The tap is for farts only for now (**Picked 2026-12-17**); a timed dodge on foes' attacks may come later, once the fart tap is proven.
- **The cloud**: the fluid sim (`scripts/fluid/fluid_sim.gd`, its "Pip fart" preset, `docs/recipes/fluid-sim.md`) puffs out from Pip toward the foe in the battle. How good the tap was sets its size, swirl, colour cycling and neon glow: a perfect one turns into a psychedelic bloom that fills the screen for a moment. Each fart has its own colour and shape (Stink cloud lingers green round the foe, Squeaker is a sharp thin jet, Toot is one round puff). Firefly's Feed uses the same cloud, which she gulps down.
- Order of work: one move end to end first (the spin and jump), judged by the user, then the rest.
- **The foe's side: properly toxic deaths** (the user, 2026-12-17): a foe beaten by a fart dies of it. Its face ramps to sickly green (the kit's tint by area, around its head), its eyes bulge (a shader puffs the mesh out around the kit's known eye centres, like the "bloated" state; cartoon eyeballs popping out on top as an option), and it vomits green everywhere (particles or the fluid sim in chunky green from a mouth point found once per creature, with splats left on the ground), then plays the kit's knock_down or faint clip. The murk blob has no face, so it turns green, bloats and bursts. Hits from Bonk keep the plain faint. One creature end to end first, then a mouth point per creature.
- **Getting sicker as the fight goes on** (the user, 2026-12-17): the death is the end of a build-up, not a sudden switch. Each fart that lands pushes the foe a step further, driven by how much fart damage it has taken: a faint green tinge, then greener cheeks, eyes starting to bulge, a wobble or sweat, then puffed cheeks and gagging in its idle. Each fart also has its own hit reaction on top: Toot squashes and stretches it, Squeaker makes its eyes pop out for a moment, Stink cloud spreads the green. All of it is shader settings and the same eye and head points the death uses, so it costs little once the death works.

## 8. Scaling: doable but challenging (proposal, 2026-12-17)
The usual JRPG recipe, for the user to correct:
- **Par level per area**: the level a player who only follows the story reaches by each region and set piece (about 3 in Wickwater rising to about 14 at the general). Every foe's health, damage and speed come from one formula keyed to its area's par level, not tuned by hand.
- **Target fight lengths at par**: a normal fight ends in 2 or 3 of Pip's turns; Pip survives 6 to 8 normal hits; a set piece lasts 3 to 5 minutes and can be lost by playing badly. Tune these counts, not raw numbers.
- **EXP that fades when ahead, gently**: a foe's EXP shrinks the further Pip is above it, but never to nothing, so grinding always moves the bar.
- **A simulator**: a headless script plays each fight thousands of times at par level with a plain strategy (Good taps, sensible feeding) and reports win rate and length. Targets: normal fights about 99% wins, set pieces about 70 to 85%. Perfect taps are the skill edge on top.
- **Grinding beyond par** (**Picked 2026-12-17: steamroll normals, bosses scale half**). Christine likes to grind one area far past what's needed, to feel powerful, so grinding must show:
  - Normal foes never scale. Well below Pip they cower or run on sight, and a fight against foes far below him can end at once with a "Pip's too mighty" win (EarthBound style).
  - Set pieces and bosses rise by half the gap between Pip's level and their par: ten levels over par meets a boss five levels up. Over-levelling always helps, but never makes a boss a walkover.
  - Rewards only grinders reach: new fart-cloud colours at level milestones, a secret over-the-top fart at a high level, and the optional lair foes (overworld side spots) tuned for an over-levelled Pip.
  - The simulator also checks a "grinder" player at par +10 and par +20.
- **A ladder of ten steps** (proposal, 2026-12-28, after "need to work out how enemies run from easy to hard, probably quite granular difficulties for enemies"). A fight is given a step, and `scratch/battle/balance.tscn` plays it on the autopilot and says which step it really is. The autopilot plays plainly, so a thinking player does better.

  | Step | A plain player loses about | Feels like | Where |
  |---|---|---|---|
  | 1 | under 10% of his health | a hello | the first foe of a place |
  | 2 | 10 to 17% | a scuffle | |
  | 3 | 17 to 25% | worth a fart | the ordinary fight early on |
  | 4 | 25 to 33% | worth a plan | the last fight of a road |
  | 5 | 33 to 42% | two in a row is a worry | the ordinary fight later on |
  | 6 | 42 to 52% | wants a treat | the last fight before a boss |
  | 7 | over 52%, still nearly always won | a proper scrap | an optional tough one |
  | 8 | the fight, up to 1 time in 10 | a boss | |
  | 9 | the fight, up to 1 time in 4 | a hard boss | |
  | 10 | the fight, more often than that | a lair | for people who grind |

  A road climbs as it goes and drops back a step or two at the start of the next one. The Strand road is 1, 3, 4. A fight is moved with its `hp_scale` (longer) and `dmg_scale` (hurts more) in `encounters.json`.
- **Difficulty setting**: Story / Normal / Hard in Options, scaling foes' damage and health, changeable any time. It matters more because losing is a classic game over.

## 9. Also needed (proposal, 2026-12-17)
The rest of what a battle system needs, not yet picked:
- **Weaknesses**: each foe hates some things and shrugs off others (murk hates light and fresh air, fungus hates light, stilt-lickers hate sour smells). Sniff reveals them; the foe roster lists them.
- **Foe tells**: big attacks are warned a turn ahead (the blob's swell is the model), and set pieces have phases with their own patterns.
- **Ambushes**: on the overworld, tapping as a foe touches Pip gives a first strike (foes' gauges start empty); being caught from behind gives them the first move.
- **Rewards screen**: EXP, pebbles (the money), drops and level-ups after each win, with a short victory dance and fanfare (the "battle" mood on the layered music engine ends in a stinger).
- **A bestiary**: every foe seen and beaten, with a doodle, its weaknesses and a funny note; a stamp for each, which feeds Christine's urge to complete things.
- **Grinding comfort**: "repeat last command" and a fast-forward (2x) button, so long grinds aren't a chore.
- **Teaching**: the first fight teaches the time gauge, the second the timed tap, Firefly's arrival teaches Feed; short and skippable.
- **Sound**: a set of fart sounds per move and per tap grade, foe hit and gag sounds, and Firefly's chimes.
- **Settings**: battle speed, Active or Wait, the timing window, text speed, and difficulty.
- **Heal and save points** before every tail end and set piece (needed for the classic game over).

## Splitting the build (after the picks)
Sonnet for all of it; each is a Backlog issue in M9 until the user starts it:
1. **Battle core**: rebuild the spike into the real system: data-driven foes and groups, Pip plus Firefly with Feed and Light, up to three foes, Run, the lose rule, real input actions (in the editor). The lab becomes its test scene.
2. **First real fight**: Wickwater's Steam Baths tail with visible foes on its screens, the boiler valve at the end, saved as beaten. Meets M9's fight goal.
3. **Foe roster on paper**: every foe's stats, moves and rewards, and each region's fart unlocks, as data files and a Story Room return for names. No code; runs in parallel.
4. **Overworld encounters**: random fights in the off-road zones and the 3D clearing backdrop, once THE-145's land exists.

6. **Fart moves**: Pip's retargeted clips with holds, the timed tap and the fluid-sim cloud, starting with one move (section 7).

Issues (M9, 2026-12-17): THE-148 battle core and THE-150 foe roster (Todo); THE-149 Steam Baths first fight, THE-151 overworld encounters and the fart moves issue (Backlog).
5. **Set pieces** stay with their chapters (M10 to M13).
