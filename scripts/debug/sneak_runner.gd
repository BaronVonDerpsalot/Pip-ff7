class_name SneakRunner
extends RefCounted
## Somebody who plays the Cypress Banks sneak without sneaking: he runs for the exit. For its tests and scratch/sneak/runner.gd.


## Runs for room `n`'s way on at eight moments, straight and by nine ways round. x: how many got there uncaught, y: of how many
## (none where nobody stands guard).
static func tries(game: SneakTest, n: int) -> Vector2i:
	game.open_level(n)
	if game.guards.is_empty() and game.lights.is_empty():
		return Vector2i.ZERO
	var spec := game._spec
	var ends: Array = [spec.goal] if spec.has("goal") else []
	for d: Dictionary in spec.get("doors", []):
		if d.to > n:
			ends.append(d.at)
	if ends.is_empty():
		return Vector2i.ZERO
	var from := game.pip_at
	var ways: Array[PackedVector2Array] = []
	for end: Array in ends:
		var to := Vector3(end[0], 0, end[1])
		ways.append(game.route(from, to))
		for share: float in [0.3, 0.6, 0.85]:
			var x := lerpf(from.x, to.x, share)
			for z: float in _lanes(game, x):
				var via := Vector3(x, 0, z)
				var way := game.route(from, via)
				way.append_array(game.route(via, to))
				ways.append(way)
	var through := 0
	var all := 0
	for moment in 8:
		for way in ways:
			all += 1
			if game.dash_works(way, 1.0):
				through += 1
		for i in 24:
			for l in game.lights:
				game._tick_light(l, 0.05)
			for g in game.guards:
				game._tick_guard(g, 0.05)
	return Vector2i(through, all)


## The far edge, the middle and the near edge of where he can walk at `x`.
static func _lanes(game: SneakTest, x: float) -> Array:
	var zs: Array = []
	for k in range(-36, 41):
		if game.can_stand(x, k * 0.25):
			zs.append(k * 0.25)
	return [zs[0], zs[zs.size() / 2], zs[-1]] if not zs.is_empty() else []
