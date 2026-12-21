extends SmokeTest
## No screen of the Prologue, and no screen with a minigame's host on it, is sealed off by who stands there: from every
## way in, Pip can walk to every way out with the villagers awake. Flood-fills with the same `Screen.is_walkable` that
## Pip's own steps ask, so it catches a creature put down in the middle of a narrow path (the frog at the lily pad pool,
## THE-239).

const PROLOGUE := ["m1_arrival_morning_01", "m1_sign_morning_01", "m1_lilypad_pool_morning_01", "m1_light_in_mist_morning_01"]
const STEP := 4  ## pixels between the points tried


func _enter_tree() -> void:
	SaveGame.autosave_enabled = false
	GameState.reset()


func _exit_tree() -> void:
	SaveGame.autosave_enabled = true
	GameState.reset()


## Every point Pip can walk to from `from`, on a grid of STEP pixels.
func _reach(screen: Screen, from: Vector2) -> Dictionary:
	var first := Vector2i((from / STEP).round())
	var seen := {}
	var todo: Array[Vector2i] = []
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var c := first + Vector2i(dx, dy)
			if screen.is_walkable(Vector2(c * STEP)):
				seen[c] = true
				todo.append(c)
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not seen.has(n) and screen.is_walkable(Vector2(n * STEP)):
				seen[n] = true
				todo.append(n)
	return seen


func test_nobody_seals_a_screen() -> void:
	var names: Array[String] = []
	names.assign(PROLOGUE)
	for spot: Dictionary in MinigameSpots.spots():
		if not names.has(spot["screen"]):
			names.append(spot["screen"])
	for screen_name in names:
		var screen := (load(MinigameSpots.screen_path(screen_name)) as PackedScene).instantiate() as Screen
		add_child(screen)
		await frames(4)
		for villager: Villager in get_tree().get_nodes_in_group(&"villagers"):
			if villager.guards != NodePath("") and villager.aside_at != Vector2.ZERO:
				villager.position = villager.aside_at  # he has woken and stepped out of the way
		await frames(1)
		for entry in screen.get_node("Entries").get_children():
			var seen := _reach(screen, (entry as Node2D).position)
			check(not seen.is_empty(), "%s: Pip can't stand at the way in %s" % [screen_name, entry.name])
			for way: Node in screen.get_node("Exits").get_children():
				if not way is Polygon2D:
					continue
				var reached := false
				for c: Vector2i in seen:
					if Geometry2D.is_point_in_polygon(Vector2(c * STEP), (way as Polygon2D).polygon):
						reached = true
						break
				check(reached, "%s: Pip can't walk from %s to %s" % [screen_name, entry.name, way.name])
		screen.queue_free()
		await frames(2)
