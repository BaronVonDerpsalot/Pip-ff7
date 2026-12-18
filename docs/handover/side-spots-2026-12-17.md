# Handover: overworld side spots (THE-147), 2026-12-17

Work is on branch `claude/project-thread-bpnppa`, [PR 212](https://github.com/BaronVonDerpsalot/Pip-ff7/pull/212), pushed and not merged. CI was green on the earlier head; the last push added the prize pick and the sweet-treat rewards, so check CI once. THE-147 is In Review with Owner User.

## What is there
- `docs/plans/overworld-side-spots.md`: the 15 spots (kind, stretch, what Pip finds, reward, stamp), the Wallow stamps card, rewards by stretch, in-jokes used, open questions, and a seed list (id, kind, stretch) for the placement view (THE-146).
- `docs/story/returns/story-return-ho-20261208-1352-d3bcf0-overworld-side-spots.json`: Story Room return, all `brainstorm`: place records, arrival, stamp post and reward text, five hosts with seed bark sets, two short lore books, the fruit stack, the card and its issuer, open questions. It parses, and its ids, links, screens and line keys were checked against `data.json` and the other returns. `road_h3_h4` and `lowmere` exist only in the Story Room, not in the repo's 8 Dec `data.json`.
- One pointer line in `docs/plans/overworld-design.md`, section 5.

## Decided
- Full-card prize: a rare keepsake and a short ceremony scene from the Squirrel Committee for Pleasant Walking (the user's pick on a decision card). Logged in `docs/DECISIONS.md`, 2026-12-17.
- Earlier, already in DECISIONS: about 15 spots with a stamp card (2026-12-17).

## Still a proposal (the user has not said yes)
The 15 spots, their names, kinds, rewards and stamps; the card design and the first card on a hook at the Skimming Pool; the Committee as issuer; eight spots playing on existing painted route screens and seven as 3D set pieces; the in-jokes placed (THE-125, 127, 132, 134, 135); the sweet-treat item rewards (honey reed-cakes HP, press juice FP), following `docs/plans/battle-design.md`.

## Open questions
Also in the return file as open loose records.
1. Painted screens (eight spots) or 3D set pieces for the spots?
2. How big is each item reward, and do keepsakes get a collection screen?
3. Fruit stack at the Press House or the Lantern Market (THE-125)?
4. The mushroom snake mock-up collects ice creams, which clashes with "nobody counts the tubs". Proposal: apples or dew-berries.
5. Wreck and nest as one spot (here) or two (sixteen spots)?
6. Does the ferry hut, a mystery spec, keep its stamp while the other hint-only sights get none?
7. The lair's foe group and moves belong to the foe roster (THE-150); only the aftermath is written.
8. Can Pip still collect stamps after the rim at Lowmere? Proposal: a warning at the rim while the card is not full.
9. Where does Pip get the card? Proposal: the Skimming Pool hook.
10. Which in-jokes stay? Cut any.

## Next, for a fresh account
1. Check CI on PR 212. Do not merge until the user says yes to the list, or marks changes.
2. When the user answers: apply the changes in `docs/plans/overworld-side-spots.md` and the return JSON, add DECISIONS lines for what they confirm (append only), then set THE-147 Done.
3. Give the placement thread (THE-146) the seed list at the end of the doc if it has not taken it. Positions are set on the board, not here.
4. Not done on purpose: no code, no painting, no positions, no sidecar entries, no prize scene wording, no bark pools beyond about ten lines per host.

Rules for whoever continues: say "the user" in commits, PRs and branch names, never the owner's names. Stage files by name.
