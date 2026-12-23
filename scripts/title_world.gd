class_name TitleWorld
extends Node3D
## The living picture behind the title (THE-296): the real 3D place of the newest save, with Pip where he was saved. He
## sits up looking about if somebody was playing only a moment ago, and drops off; otherwise he is already asleep. With no
## save yet (or one made somewhere that has no 3D place in this build) he sleeps under a willow by the marsh's lily pool.
## Firefly wanders round him. Nothing here plays: the places run with `backdrop` on. How-to: docs/recipes/title.md.

## The place can be shown: what is round Pip has been built.
signal shown

const WICKWATER := "res://scenes/wickwater_3d.tscn"
const WALKS: Array[String] = ["res://scenes/marsh_arrival_3d.tscn", "res://scenes/prologue_overworld.tscn"]
const WILLOW_AT := "res://scenes/screens/m1_lilypad_pool_morning_01.tscn"
## Saved this lately (seconds), he is still up; and how long he then sits before he nods off.
const STILL_UP := 900.0
const NOD_OFF := 25.0
## Seconds a street may take to build before the picture is shown as it is, and building time a frame until then.
const WAIT_MAX := 40.0
const HIDDEN_SLICE_MS := 9.0
const NEAR := 32.0
## The camera: metres from Pip, height above him, field of view, and how far to its left it stands, so that he is on the
## right of the picture and the menu has the left.
const BACK := 6.6
const UP := 2.35
const FOV := 38.0
const ASIDE := -1.75
const LOOK_UP := 1.05
const SNORE := 4.6
## Pip in Wickwater against the marsh's, and how far the paving stands above the ground he is put on.
const TOWN_SIZE := 0.77
const PAVING := 0.13
## Villagers this near the line from the camera to Pip, or this much further than that from the camera, aren't drawn (metres).
const IN_THE_WAY := 1.2
const AT_CAMERA := 3.0

## Turn off for a run that wants only the menu (nothing is built without a screen to draw on, either).
static var enabled := true

var is_ready := false
## Which place it is, for tests: "willow", "marsh", "walk" or "town".
var kind := ""
var asleep := true

var _host: Node3D
var _screen: Screen          # the painted screen the marsh's land is read from; never shown
var _pip: Node3D
var _anim: AnimationPlayer
var _pose: PipRestPose
var _cam: Camera3D
var _firefly: Firefly3D
var _zs: Array[Label3D] = []
var _head: BoneAttachment3D
var _t := 0.0
var _awake_t := 0.0
var _snore_t := 0.0
var _blink_in := 2.0
var _yaw := 0.0
var _size := 1.0             # how big he is here against the marsh's Pip: the camera and Firefly keep to it
var _getting_up := false
var _unseen := {}             # villagers not drawn because they're in the way


## Builds the place for the newest save, or the willow. Await it, or listen for `shown`.
func build() -> void:
	var save := {}
	if SaveGame.has_any():
		save = SaveGame.read(SaveGame.latest())
	var path := String(save.get("save", {}).get("screen", ""))
	var pip: Dictionary = save.get("pip", {})
	var at: Variant = pip.get("position")
	if path == "" or not ResourceLoader.exists(path) or Release.blocked(path):
		path = ""
	asleep = Time.get_unix_time_from_system() - float(save.get("save", {}).get("unix", 0.0)) > STILL_UP or path == ""
	var id := path.get_file().get_basename()
	if path == WICKWATER and at is Vector3:
		await _town(at, pip.get("heading", 0.0))
	elif WALKS.has(path) and at is Vector3:
		_walk(path, at, pip.get("heading", 0.0))
	elif MarshLand3D.PLACES.has(id) and at is Vector2:
		_marsh(path, at, pip.get("heading", Vector2.DOWN))
	else:
		_willow()
	if not is_inside_tree() or _host == null:
		return
	_wake_or_sleep()
	_cam.make_current()
	_aim()
	is_ready = true
	shown.emit()


# --- the places ------------------------------------------------------------------------------------------------

func _town(at: Vector3, heading: Variant) -> void:
	kind = "town"
	ResourceLoader.load_threaded_request(WICKWATER)
	while ResourceLoader.load_threaded_get_status(WICKWATER) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_host = (load(WICKWATER) as PackedScene).instantiate() as Node3D
	_host.set("backdrop", true)
	SaveGame.place_at(WICKWATER, at, float(heading) if heading is float else 0.0)
	add_child(_host)
	_host.set("slice_ms", HIDDEN_SLICE_MS)
	_pip = _host.get("_pip")
	_cam = _host.get("_cam")
	_size = TOWN_SIZE
	get_viewport().disable_3d = true  # building goes faster while nobody sees it
	var since := Time.get_ticks_msec()
	while not _streets_stand() and Time.get_ticks_msec() - since < WAIT_MAX * 1000.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	get_viewport().disable_3d = false
	_host.set("slice_ms", _host.get("SLICE_MS"))
	_pip.position.y += PAVING
	_yaw = _best_view(float(heading) if heading is float else 0.0)
	_dress_pip()


func _exit_tree() -> void:
	get_viewport().disable_3d = false
	if _screen != null:
		_screen.free()


## Whether every street, square and meadow near him is up.
func _streets_stand() -> bool:
	var chunks: Dictionary = _host.get("_chunks")
	var at := Vector2(_pip.position.x, _pip.position.z)
	for def: Dictionary in _host.call("_defs"):
		var room := minf(NEAR, float(_host.call("stream_radius", def)) - 1.0)
		if float(_host.call("_def_dist", def, at)) < room and String(chunks.get(def["id"], {}).get("state", "none")) != "ready":
			return false
	return true


func _walk(path: String, at: Vector3, heading: Variant) -> void:
	kind = "walk"
	_host = (load(path) as PackedScene).instantiate() as Node3D
	_host.set("backdrop", true)
	SaveGame.place_at(path, at, float(heading) if heading is float else PI)
	add_child(_host)
	(_host.get("_firefly") as Node3D).visible = false
	_pip = _host.get("_pip")
	_cam = _host.get("_camera")
	_yaw = _best_view(float(heading) if heading is float else PI)
	_dress_pip()


func _marsh(path: String, at: Vector2, heading: Variant) -> void:
	kind = "marsh"
	var land := _marsh_land(path)
	_pip.position = land.spot(at)
	var way: Vector2 = heading if heading is Vector2 else Vector2.DOWN
	_yaw = _best_view(atan2(way.x, way.y))
	_dress_pip()


## No save yet: evening at the lily pool, and a willow to lie under.
func _willow() -> void:
	kind = "willow"
	var land := _marsh_land(WILLOW_AT)
	_pip.position = land.spot(Vector2(1010, 872))
	_yaw = 0.0
	_dress_pip()
	var tree := TitleWillow.new()
	var root := _pip.position + Vector3(2.6, 0.0, -1.5)
	tree.position = Vector3(root.x, land.ground_height(root.x, root.z) - 0.1, root.z)
	add_child(tree)
	land.set_light(Vector3(-17.0, 128.0, 0.0), Color(1.0, 0.74, 0.50), 1.2, Color(0.52, 0.56, 0.80), 0.62,
			Color(0.96, 0.72, 0.58), 22.0, 130.0, Color(1.0, 0.82, 0.76))


## One of the marsh's places as land alone, with a Pip and a camera of its own.
func _marsh_land(path: String) -> MarshLand3D:
	_screen = (load(path) as PackedScene).instantiate() as Screen
	_screen.walk_area = _screen.get_node(^"WalkArea") as Polygon2D
	var land := MarshLand3D.new()
	land.backdrop = true
	land.setup(_screen)
	add_child(land)
	land._build_pip()
	_host = land
	_pip = land._pip
	_cam = Camera3D.new()
	_cam.far = 320.0
	add_child(_cam)
	for p in land.pools:
		_rings(Vector3(p.x, PrologueOverworld.WATER_Y + 0.02, p.y), p.z)
	return land


## Rings that open now and then on a pool, where something has touched the water.
func _rings(at: Vector3, r: float) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(1.0, 1.0)
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/title_ripple.gdshader")
		mat.set_shader_parameter("wait", randf() * 9.0)
		var ring := MeshInstance3D.new()
		ring.mesh = quad
		ring.material_override = mat
		var off := Vector2.from_angle(randf() * TAU) * r * 0.55 * sqrt(randf())
		ring.position = at + Vector3(off.x, 0.0, off.y)
		ring.scale = Vector3.ONE * randf_range(1.8, 3.2)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)


# --- where the camera stands -------------------------------------------------------------------------------------

func _ground(x: float, z: float) -> float:
	return float(_host.call("_ground_y" if kind == "town" else "ground_height", x, z))


## Whether nothing stands at `p` that the camera would be inside of, or see only the back of.
func _open(p: Vector2) -> bool:
	if absf(_ground(p.x, p.y) - _pip.position.y) > 1.6:
		return false
	if kind == "town":
		return bool(_host.call("_free", p)) or not bool(_host.call("_in_house", p)) and bool(_host.call("_walkable_ground", p))
	for cell_x in range(floori(p.x / 8.0) - 1, floori(p.x / 8.0) + 2):
		for cell_z in range(floori(p.y / 8.0) - 1, floori(p.y / 8.0) + 2):
			for o: Vector3 in (_host.get("_obstacles") as Dictionary).get(Vector2i(cell_x, cell_z), []):
				if o.y < 3.0 and p.distance_to(Vector2(o.x, o.z)) < o.y + 0.3:
					return false
	return true


## The way to look at him from (the camera's yaw): as near to the player's own view, from behind him, as leaves the camera
## in the open, him in plain sight and something to see beyond.
func _best_view(heading: float) -> float:
	var at := Vector2(_pip.position.x, _pip.position.z)
	var best := heading + PI
	var best_score := -INF
	for i in 16:
		var yaw := heading + PI + TAU * i / 16.0
		var out := Vector2(sin(yaw), cos(yaw))
		var side := Vector2(out.y, -out.x)
		var score := -0.6 * absf(angle_difference(heading + PI, yaw))
		for step in range(1, 9):
			for lane in [-1.8, -0.6, 0.6, 1.6]:
				if not _open(at + out * step + side * float(lane)):
					score -= 2.5 if step < 8 else 1.0
		for step in range(2, 7):
			for lane in [-1.5, 0.0, 1.5]:
				if not _open(at - out * step + side * float(lane)):
					score -= 0.35
		if score > best_score:
			best_score = score
			best = yaw
	return best


func _aim() -> void:
	var out := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var side := Vector3(out.z, 0.0, -out.x)
	var sway := side * sin(_t * 0.17) * 0.28 + Vector3.UP * sin(_t * 0.23) * 0.07 + out * sin(_t * 0.11) * 0.18
	var at := _pip.position + (out * BACK + Vector3.UP * UP + side * ASIDE + sway) * _size
	at.y = maxf(at.y, _ground(at.x, at.z) + 0.7)
	_cam.fov = FOV
	_cam.look_at_from_position(at, _pip.position + (side * ASIDE + Vector3.UP * LOOK_UP + sway * 0.4) * _size, Vector3.UP)


# --- Pip ---------------------------------------------------------------------------------------------------------

func _dress_pip() -> void:
	_anim = _pip.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# His own copy of the idle loop, with the blink taken out of it: the game's Pips share the original.
	var shut := PipLive3D.shut_lids(_anim, PipLive3D.SHUT_UPPER_MORE)
	var blink := PipLive3D.shut_lids(_anim, 1.0)
	var idle := _anim.get_animation("pip_idle").duplicate(true) as Animation
	idle.loop_mode = Animation.LOOP_LINEAR
	PipLive3D.hold_lids_open(idle)
	var own := AnimationLibrary.new()
	own.add_animation("idle", idle)
	_anim.add_animation_library("title", own)
	_anim.play("title/idle")
	var skeleton := _pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_pose = PipRestPose.new()
	_pose.shut_lids = shut
	_pose.blink_lids = blink
	_pose.life = 1.0
	skeleton.add_child(_pose)
	_head = BoneAttachment3D.new()
	_head.bone_name = "head"
	skeleton.add_child(_head)
	for i in 3:
		var z := Label3D.new()
		z.text = "Z"
		z.font = UIStyle.menu_font()
		z.font_size = 96
		z.outline_size = 22
		z.pixel_size = 0.003
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.shaded = false
		z.no_depth_test = true
		z.modulate = Color(1.0, 0.97, 0.88, 0.0)
		z.outline_modulate = Color(0.16, 0.11, 0.09, 0.0)
		add_child(z)
		_zs.append(z)
	_firefly = Firefly3D.new()
	_firefly.follow_story = false
	_firefly.embodied = true
	_firefly.scale = Vector3.ONE * 0.72 * _size
	add_child(_firefly)
	_firefly.jump_to(_firefly_at())
	_firefly.settle()


## Lies down (or sits up) where he stands, and turns so that the picture has the best of him.
func _wake_or_sleep() -> void:
	_pose.sit = 1.0
	_pose.lie = 1.0 if asleep else 0.0
	_pose.doze = _pose.lie
	_pip.rotation.y = _turned()
	# His paint is told where the sun is; whichever way we look at him from, it is over our shoulder.
	var from := Vector3(sin(_yaw - 0.7), 1.1, cos(_yaw - 0.7))
	for mi: MeshInstance3D in _pip.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("light_dir", -from.normalized())


## Asleep he lies across the picture, feet to the left and a little towards us; sitting, he looks past the camera.
func _turned() -> float:
	return _yaw - (1.05 if asleep else 0.35)


## He stirs and sits up: Continue has been pressed.
func get_up() -> void:
	_getting_up = true


func _firefly_at() -> Vector3:
	var out := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var side := Vector3(out.z, 0.0, -out.x)
	return _pip.position + (side * (0.1 + sin(_t * 0.31) * 1.6 + sin(_t * 0.83) * 0.3) \
			+ Vector3.UP * (1.7 + sin(_t * 0.47) * 0.35 + sin(_t * 1.9) * 0.08) + out * (-0.7 + sin(_t * 0.39 + 1.0) * 0.8)) * _size


func _process(delta: float) -> void:
	if _pose == null:
		return
	_t += delta
	if is_ready:
		_aim()
		if kind == "town":
			_clear_the_view()
	if _host is PrologueOverworld:
		for mat in (_host as PrologueOverworld)._card_mats:
			mat.set_shader_parameter("pip", _pip.position + Vector3.UP * 0.5)
	_firefly.fly_to(_firefly_at(), delta, 2.5)
	_firefly.glow = FireflyFollower.GLOW_REST
	if not asleep and not _getting_up:
		_awake_t += delta
		if _awake_t > NOD_OFF:
			asleep = true
	var down := asleep and not _getting_up
	_pose.lie = move_toward(_pose.lie, 1.0 if down else 0.0, delta / (1.8 if down else 0.45))
	_pose.doze = move_toward(_pose.doze, 1.0 if down and _pose.lie >= 1.0 else 0.0, delta / (2.0 if down else 0.25))
	_pip.rotation.y = rotate_toward(_pip.rotation.y, _turned(), delta * 0.5)
	_breathe(delta)
	_blink(delta)


## Villagers walk where they like. One right in front of the camera would fill the picture or hide Pip, so they are not
## drawn while they are there.
func _clear_the_view() -> void:
	var cam := Vector2(_cam.global_position.x, _cam.global_position.z)
	var to_pip := Vector2(_pip.global_position.x, _pip.global_position.z)
	for n: Dictionary in _host.get("_active_npcs"):
		var node: Node3D = n.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var p := Vector2(node.global_position.x, node.global_position.z)
		var gap := minf(p.distance_to(Geometry2D.get_closest_point_to_segment(p, cam, to_pip)), p.distance_to(cam) - AT_CAMERA)
		var hidden := _unseen.has(node)
		if not hidden and node.visible and gap < IN_THE_WAY:
			_unseen[node] = true
			node.visible = false
		elif hidden and gap > IN_THE_WAY + 0.4:
			_unseen.erase(node)
			node.visible = true


func _breathe(delta: float) -> void:
	_pose.breath_cycle = fmod(_pose.breath_cycle + delta / PipLive3D.BREATH_SECONDS, 1.0)
	if _pose.doze < 1.0:
		_snore_t = 0.0
		_pose.breath = 0.0
	else:
		_snore_t += delta
		var p := fmod(_snore_t, SNORE) / SNORE
		_pose.breath = smoothstep(0.0, 0.4, p) * (1.0 - smoothstep(0.4, 0.8, p))
	for i in _zs.size():
		var age := _snore_t - 0.8 - i * SNORE / _zs.size()
		var k := fmod(age, SNORE) / SNORE
		var seen := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.6, 1.0, k)) if age > 0.0 and _pose.doze >= 1.0 else 0.0
		_zs[i].modulate.a = seen
		_zs[i].outline_modulate.a = seen
		if age > 0.0:
			var side := _cam.global_basis.x
			_zs[i].global_position = _head.global_position + (Vector3.UP * (0.45 + k * 1.0) + side * (0.15 + k * 0.45 + sin(age * 2.4) * 0.06)) * _size
			_zs[i].scale = Vector3.ONE * lerpf(0.5, 1.15, k) * _size


func _blink(delta: float) -> void:
	_blink_in -= delta
	if _blink_in < -0.18:
		_blink_in = randf_range(PipLive3D.BLINK_MIN, PipLive3D.BLINK_MAX)
	_pose.blink = sin(clampf(-_blink_in / 0.18, 0.0, 1.0) * PI)
