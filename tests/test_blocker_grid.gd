extends SmokeTest
## What stands in Pip's way (BlockerGrid): nothing lets him in, and everything lets him out, if a street comes up round him or
## something has been put where he saved.

const BlockerGrid := preload("res://scripts/blocker_grid.gd")
const STEP := 0.05


## Walks from `from` toward `to`, each axis on its own as the town steps him. Where he gets to.
func _walk(some: Array, from: Vector2, to: Vector2) -> Vector2:
	var at := from
	for i in 200:
		var step := (to - at).limit_length(STEP)
		for axis: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if not BlockerGrid.any_at(some, at + axis, 0.0, {}, at):
				at += axis
	return at


func test_he_can_walk_out_but_not_in() -> void:
	var box := {"c": Vector2(10, 5), "hx": 1.75, "hz": 1.2, "yaw": -200.0}
	var post := {"c": Vector2(10, 5), "r": 1.2}
	for thing: Dictionary in [box, post]:
		var kind := "box" if thing.has("hx") else "post"
		for turn in 8:
			var out := Vector2(10, 5) + Vector2.from_angle(turn * TAU / 8.0) * 4.0
			check(not BlockerGrid.any_at([thing], _walk([thing], out, Vector2(10, 5)), 0.0, {}, Vector2.INF),
					"he walks into a %s from side %d" % [kind, turn])
		var free := 0
		for turn in 4:
			var at := _walk([thing], Vector2(9.2, 5.3), Vector2(9.2, 5.3) + Vector2.from_angle(turn * TAU / 4.0) * 5.0)
			if not BlockerGrid.any_at([thing], at, 0.0, {}, Vector2.INF):
				free += 1
		check(free > 0, "he is stuck for good inside a %s" % kind)
