# Recipe: a character comes apart when it moves

For a tail that swings with an arm, a torn chest, a hand through the body, or a face pointing at the floor (2026-12-24, THE-169).
Meshy's rigger expects people. It ties tails to legs or arms, wings to arms and round bellies to thighs.

## Find it
1. **Look:** `tools/mangle_check/sheet.tscn` photographs characters in a grid, one row each, one clip a column (the command is at the
   top of `sheet.gd`; ten seconds for a dozen). `--turn=` and `--at=` change the side and the moment.
2. **Measure:** `dump_poses.gd` writes every shared clip's poses, then `stretch.py <folder>` counts the edges pulled long. Under
   about 20 looks fine. It names the clips and the pair of bones pulling apart. All 35 rigged bodies take under a minute.
3. **See which bone has what:** `map.py out.png <who>` paints the skin by bone, from four sides.

## Fix it
- **Everybody looks wrong in shared clips, fine in their own walk:** it's `KitCreature.retarget`. Only arms and legs are pointed the
  way the source's point (`SWUNG`). The spine, head, shoulders and feet turn from the character's own rest.
- **One body is wrong:** add it to `FIX` in `rebind.py` (what is surely tail, what surely isn't, the bone it goes on) and run it on
  the file as Meshy made it, never twice. It changes only the weights inside the `.glb`. Import, then look and measure again.
- Then watch a real talk: the wickwater scene with `--openings --npc=<id>` (`cinematics-3d.md`).

## Gotchas
- **The squirrel's left hand joint sat inside its tail**, so every pose aimed that forearm backwards. `mirror` copies the right side over.
- **A tail that looks joined to the back may not be.** The squirrel's touches the body only at its root, so sharing the skin out by
  distance along the surface splits it cleanly, and a cut by depth doesn't.
- **Clothes baked from weights** (`VillagerLook.bake`, the old crowd test only) now count a tail as torso, because it is on the hips.
- **A `-s` script's poses all come out at rest** unless it waits a frame before `seek`.
- **A bought clip fitted to another body stands too deep or too high** (2026-12-24): `KitCreature._feet_down` shifts the standing and
  dancing ones until the lower foot is where it is at rest. The clip probe still lists the otter and one squirrel: that is the tail.
- **The heron has his own rig** (2026-12-24): `tools/creatures/rig_heron.py <still.glb> <out.glb>` builds it from Meshy's still model, with
  `idle` and `walk`. He now faces +Z like everybody else (he was 50 degrees off). Kit clips don't fit him; `play_clip("walk")` finds his own.
- **Pip holding something he wears** (2027-01-02): put a `Node3D` called `Held` on the thing in `PipWear` and `PipGrip` keeps his left hand there
  over every clip. It has to be the last modifier on the skeleton, which `PipWear` sees to, and it gives way to a `PipHoldArms` (a wheel).
