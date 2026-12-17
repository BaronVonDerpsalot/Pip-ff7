# Walk areas from SAM road masks (2026-12-17)

How the ten midday queue entries got their first-guess `walk` area. Paths inside the scripts point at scratch folders; edit them first.

1. SAM 3 text masks on the painting (`road`, `path`, `street`, from `tools/blockout/paint_test/roads_sam.py` on a RunPod pod; `sam_more.py` adds `paving`, `paved road`, `dirt trail` for the scenes where `path` found nothing or little).
2. `build_walk.py`: union the masks, close and open, drop pieces under 0.4% of the frame, fill small holes, carve the bases of accepted objects (their `groundY` row band), trace polygons with OpenCV (`approxPolyDP` 2.5 px). Also prints how much of the painted road lies inside the blockout's automatic walk area, which turned out to say little: that area is a wide blob over all open ground.
3. `make_records.js`: loads each polygon set into the mask tool (`MSK.open({walk:{raw}})`) and reads back `MSK.walkRecord()`, so smoothing and the Godot polygon match what the tool saves.
4. Written to `queue/<id>` with `db_write_files` merge (`walk` and `walkGuess`).

The blockout comparison uses `snapshot.roadPolys`: only three of the ten scenes have path or paving boxes (Hall Square, Market Square, Organ Courtyard); the others draw their roads as plain ground.

## Second pass: free walking (2026-12-17)
The three noon entries `wick-market-square-noon`, `wick-old-willow-noon` and `wick-toads-gate-noon` got a bigger first guess: floor masks plus ground behind objects minus object footprints (`tools/segment/bench/walkable.py`, survey doc "Free walking"). Traced the same way (`approxPolyDP` 2.5 px, holes under 150 px dropped, loaded into the tool through `make_records.js` so smoothing matches), written as `walk` with `walkGuess.source` `sam-floor`. The road-only area from the first pass is kept on the entry as `walkRoad` and `walkRoadGuess`; copy it back into `walk` to undo. The footprints are the holes, so cutting a wrong one out by hand in the Walk area tool is quick.
