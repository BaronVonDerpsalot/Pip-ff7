class_name TownWalker
extends CharacterBody3D
## Pip on foot over real, solid scenery: he stands on whatever is under his feet, so paths may cross over each other, run
## through tunnels or move with him aboard. Walls stop a capsule carried a step's height off the ground, and one ray down the
## middle finds the floor, so kerbs, steps and seams never catch him. Used by scripts/towns/grey_town.gd (THE-349).

const EDGE := 2              ## the layer of walls only he feels, such as the map's edge
const RAILS := 4             ## the layer of stairs and handrails: solid to him, but the camera looks through
const STEP := 0.45           ## he walks straight up or down this much
const STEEP := 0.62          ## the least a floor's normal may point up: about 52 degrees
const GRAVITY := 20.0
const TALL := 1.15
const WIDE := 0.33
const FAR_DOWN := 60.0

var may_stand := Callable()  ## (spot: Vector3, floor: CollisionObject3D) -> bool: what the town rules out, such as deep water
var under: CollisionObject3D ## what he stands on, null in the air
var lie := Vector3.UP        ## which way the floor under him faces
var look: Node3D             ## his model hangs here, and eases over steps
var _fall := 0.0
var _on := Vector3.ZERO      ## where he stands on it, in its own space
var _ray := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1 | EDGE | RAILS
	var shape := CapsuleShape3D.new()
	shape.radius = WIDE
	shape.height = TALL - STEP
	var hit := CollisionShape3D.new()
	hit.shape = shape
	hit.position.y = STEP + shape.height * 0.5
	add_child(hit)
	look = Node3D.new()
	add_child(look)
	_ray.collision_mask = 1 | RAILS


func put(at: Vector3) -> void:
	position = at
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	look.position.y = 0.0
	under = null
	_fall = 0.0


## One physics step towards `dir` (x, z; its length doesn't matter) at `speed` metres a second.
func walk(dir: Vector2, speed: float, delta: float) -> void:
	var was := position.y
	if is_instance_valid(under):
		position = under.global_transform * _on   # carried along by whatever he stands on
	var before := Vector2(position.x, position.z)
	var go := Vector2.ZERO
	if speed > 0.0 and dir != Vector2.ZERO:
		var want := dir.normalized() * speed
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.35, -1.35]:   # along the water's edge rather than stopping dead
			var way := want.rotated(turn) * cos(turn)
			if _open(position + Vector3(way.x, 0, way.y) * delta, way.length() * delta):
				go = way
				break
	if go != Vector2.ZERO:
		var from := position
		velocity = Vector3(go.x, 0.0, go.y)
		move_and_slide()
		position.y = from.y
		if not _open(position, from.distance_to(position)):   # a wall turned him somewhere he may not stand
			position = from
	var went := Vector2(position.x, position.z) - before
	var hit := _floor(position)
	if not hit.is_empty():
		lie = hit["normal"]
	var gap: float = position.y - (hit["position"] as Vector3).y if not hit.is_empty() else INF
	if gap <= (STEP if under != null else 0.0):
		position.y -= gap
		under = hit["collider"]
		_on = under.global_transform.affine_inverse() * position
		_fall = 0.0
	else:
		under = null
		_fall += GRAVITY * delta
		if gap <= _fall * delta:   # landed; without this he'd never touch down on a road that keeps falling away
			position.y -= gap
			under = hit["collider"]
			_on = under.global_transform.affine_inverse() * position
			_fall = 0.0
		elif gap < INF:
			position.y -= _fall * delta
	# feet are exact at once; what we see follows in a moment
	var jolt := was - position.y if under != null else 0.0
	if under != null and lie.y != 0.0:   # a slope isn't a step: what it alone lifts him by is seen at once, or he wades up hills to the knees
		var ramp := (lie.x * went.x + lie.z * went.y) / lie.y
		jolt -= clampf(ramp, minf(jolt, 0.0), maxf(jolt, 0.0))
	look.position.y = lerpf(look.position.y + jolt, 0.0, minf(1.0, delta * 14.0))


## The first floor below a step's height over his feet; nothing higher counts, so a bridge overhead is only a roof.
func _floor(at: Vector3) -> Dictionary:
	_ray.from = at + Vector3.UP * STEP
	_ray.to = at + Vector3.DOWN * FAR_DOWN
	return get_world_3d().direct_space_state.intersect_ray(_ray)


## May he stand there, `went` metres on? A steep bit he hardly rises over is only a seam between two boards.
func _open(at: Vector3, went: float) -> bool:
	var hit := _floor(at)
	if hit.is_empty():
		return false
	var spot: Vector3 = hit["position"]
	if absf((hit["normal"] as Vector3).y) < STEEP and spot.y > at.y + maxf(0.02, went * 0.6):
		return false
	return not may_stand.is_valid() or bool(may_stand.call(spot, hit["collider"]))
