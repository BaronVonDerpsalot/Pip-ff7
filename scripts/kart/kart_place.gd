class_name KartPlace
extends MinigamePlace
## A kart race on the town's own streets (THE-336): MinigamePlace with the whole loop as its stage. The villagers along it
## are out of sight, small things standing in the road are put away, and Pip's walking self is hidden while he drives.
## The place sits at the world's origin, so the course's points are the town's own.

## Metres from the lap's middle that are cleared of people.
const CLEAR := 85.0
## What is put away: anything standing in the road smaller than this across and lower than this.
const SMALL := 3.2
const LOW := 3.6

var put_away := 0
var pulled := 0              ## plants and stones taken off the road
var _course: KartCourse
var _weeded := {}            ## the ground cover's nodes already seen to
var _weed_in := 0.0


func race(world: Node3D, course_id: String) -> KartGame:
	_world = world
	staged = true
	var pip: Node3D = world.pip_node()
	_back = pip.global_transform
	var kart := KartGame.new()
	kart.course_id = course_id
	kart.ground = Callable(world, "stage_ground")
	kart.place_pip = pip
	game = kart
	add_child(kart)
	kart.enter(self, Transform3D.IDENTITY)
	_glide_len = 0.05
	var cam: Camera3D = world.hold_camera(true)
	_from = cam.global_transform
	_fov_from = cam.fov
	for body: Node3D in world.stage_bodies(Vector3(kart.course.middle.x, 0, kart.course.middle.y), CLEAR):
		_hide(body)
	_hide(pip)
	_course = kart.course
	_clear_road(_course)
	_weed()
	return kart


## The ground cover comes and goes in tiles, so new ones are seen to as they arrive.
func _process(delta: float) -> void:
	super(delta)
	_weed_in -= delta
	if _weed_in <= 0.0 and game != null:
		_weed_in = 0.5
		_weed()


## Grass, flowers and boulders growing inside the barriers. The town keeps its tiles for the next visit, so this works on
## a copy of each.
func _weed() -> void:
	var cover := _world.get_node_or_null("GroundCover")
	if cover == null:
		return
	for c in cover.get_children():
		var tile := c as MultiMeshInstance3D
		if tile == null or tile.multimesh == null or _weeded.has(tile.get_instance_id()):
			continue
		_weeded[tile.get_instance_id()] = true
		var mm: MultiMesh = null
		for i in tile.multimesh.instance_count:
			var stand := tile.global_transform * tile.multimesh.get_instance_transform(i)
			var at := _course.locate(Vector2(stand.origin.x, stand.origin.z))
			var room := tile.multimesh.mesh.get_aabb().size.x * stand.basis.get_scale().x * 0.35
			if absf(at.y) > _course.half_width(at.x) + room:
				continue
			if mm == null:
				mm = tile.multimesh.duplicate() as MultiMesh
				tile.multimesh = mm
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
			pulled += 1


func _hide(body: Node3D) -> void:
	if body.visible:
		body.visible = false
		_hidden.append(body)


## Barrels, carts, lamps and signs that stand inside the barriers. Houses, trees overhead and the ground stay.
func _clear_road(course: KartCourse) -> void:
	for mi: GeometryInstance3D in _world.find_children("*", "GeometryInstance3D", true, false):
		if is_ancestor_of(mi) or not mi.is_visible_in_tree() or mi is MultiMeshInstance3D:
			continue
		var box := mi.global_transform * mi.get_aabb()
		var mid := Vector2(box.get_center().x, box.get_center().z)
		if box.size.y < 9.0 and course.away.any(func(a: Vector3) -> bool: return mid.distance_to(Vector2(a.x, a.y)) < a.z):
			_hide(mi)
			put_away += 1
			continue
		if maxf(box.size.x, box.size.z) > SMALL or box.size.y > LOW or box.size.y < 0.12:
			continue
		var at := course.locate(mid)
		var floor_y: float = _world.stage_ground(mid.x, mid.y)
		if absf(at.y) < course.half_width(at.x) + minf(box.size.x, box.size.z) * 0.35 and box.position.y < floor_y + 1.6 and box.end.y > floor_y + 0.1:
			_hide(mi)
			put_away += 1
