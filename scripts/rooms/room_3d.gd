class_name Room3D
extends Node3D
## A room Pip walks into through a door in a district (docs/recipes/rooms.md). It has its own world, light and camera
## (RoomHost), so the town outside is off while he's in. A room fills in `_furnish` (walls, furniture, things to do),
## `_step` and, if a fart does something there, `_farted`. Metres; the back wall is at -z, and the front is open toward
## the camera, with the doormat in the middle of it. Every word is in lines/rooms.txt.

signal left

const LINES := "res://lines/rooms.txt"
const SOUNDS := "res://assets/audio/rooms/"
const FURNITURE := "res://assets/rooms/furniture.glb"
const PIP := preload("res://assets/pip/live3d/pip_live.glb")
## Kenney's furniture is made small: this brings it to Pip's size.
const FURNITURE_SCALE := 2.3
const WALL_HIGH := 3.3
## A doorway in the back wall (`shell`).
const GAP_HIGH := 2.05
const PIP_WIDE := 0.32
const WALK := 1.9
const RUN := 3.4
const FART_RELEASE := 8.0 / 24.0
const FART_HOLD := 1.1
const INK_LINE := 0.018

## Across, and from the front to the back wall.
var size := Vector2(8.0, 6.0)
## Counted here and handed to the district, whose count the stats page watches.
var farts := 0
## Where the light, the walls' far side and the night outside sit.
var backdrop := Color(0.07, 0.06, 0.09)
var ambient := Color(0.62, 0.55, 0.6)
var ambient_strength := 0.75

var pip: Node3D
var pip_yaw := PI
var rester: PipRester
var sounds: PipSounds
var camera: Camera3D
## A closer look while something is on: {"at": where the camera stands, "look": what it looks at, "fov"}. Empty follows Pip.
var shot := {}
## Things to do: {"at": Vector3, "r": metres, "words": what the prompt says, "call": Callable}. "words" may be a Callable.
var spots: Array[Dictionary] = []
## What he can't walk through: {"c": Vector2, "r": float} or {"rect": Rect2}, on the floor (x, z).
var blockers: Array[Dictionary] = []
## Somebody is talking or a scene is running: he can't walk, fart or press anything.
var busy := false
## The room has his controls (the decks, the scoops, lying on the bed): he stands where he's put.
var captive := false
var clock := 0.0
## What is said the first time he comes in, before he can wander off (a conversation in LINES): who lives here, what they want and
## what he can do about it. The flag `room_met_<it>` remembers. `arrival_shot` is a `shot` for while they talk.
var arrival := ""
var arrival_shot := {}

var _set: Node3D            # the still parts, made one mesh at the end of _ready
var _anim: AnimationPlayer
var _face: PipFace
var _gait := ""
var _fart_t := 0.0
var _quiet := 0.4           # seconds before a press counts, so the one that closed a talk doesn't open the next
var _run := false
var _leaving := false
var _look := Vector3.INF
var _hud: CanvasLayer
var _prompt: Label
var _loops := {}
var _dropped := {}             # the room's lost thing, while it is still where it was dropped


# --- What a room fills in ---

func _furnish() -> void:
	pass


func _step(_delta: float) -> void:
	pass


## He has let one go, at his place.
func _farted() -> void:
	pass


## A press while the room has his controls (`captive`).
func _press(_action: StringName) -> void:
	pass


# --- Building ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_set = Node3D.new()
	_make_camera_and_air()
	_make_pip()
	_make_hud()
	sounds = PipSounds.new()
	add_child(sounds)
	_furnish()
	var still := MeshInstance3D.new()
	still.mesh = KitForms.baked(_set)
	add_child(still)
	_set = null
	doormat()
	pip.position = Vector3(0, 0, size.y / 2.0 - 0.75)
	pip.rotation.y = PI
	_place_camera(1.0)
	if arrival != "" and not GameState.get_flag("room_met_" + arrival):
		_arrive()


func _arrive() -> void:
	busy = true
	await wait(0.8)
	shot = arrival_shot
	GameState.set_flag("room_met_" + arrival)
	await say(arrival)
	shot = {}



func _make_camera_and_air() -> void:
	camera = Camera3D.new()
	camera.fov = 36.0
	add_child(camera)
	camera.make_current()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = backdrop
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = ambient
	air.ambient_light_energy = ambient_strength
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.glow_enabled = true
	air.glow_intensity = 0.5
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 1.1
	air.ssao_enabled = Quality.current() > 0
	air.ssao_radius = 0.5
	air.ssao_intensity = 1.6
	air.ssao_light_affect = 0.3
	var we := WorldEnvironment.new()
	we.environment = air
	add_child(we)
	# A soft key from over the camera's shoulder, so faces read whatever the lamps do.
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.93, 0.84)
	key.light_energy = 0.55
	key.rotation_degrees = Vector3(-48, 24, 0)
	key.name = "Key"
	add_child(key)


func _make_pip() -> void:
	pip = PIP.instantiate() as Node3D
	add_child(pip)
	StageGame3D._dress_pip(pip)
	pip.scale = Vector3.ONE * StageGame3D.PIP_SCALE
	_anim = pip.get_node("AnimationPlayer") as AnimationPlayer
	for clip in _anim.get_animation_list():
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_face = PipFace.wake(pip)
	rester = PipRester.give(pip)
	_anim.play("pip_idle")
	shadow_under(pip, 0.42 / pip.scale.x)


## A soft round shadow on the floor under something that walks about.
func shadow_under(on: Node3D, radius: float) -> void:
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(0.5, 0.0)
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(0.1, 0.05, 0.08, 0.5))
	fade.gradient.set_color(1, Color(0.1, 0.05, 0.08, 0.0))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = fade
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	KitForms.add(on, plane, mat, Vector3(0, 0.02 / on.scale.y, 0))


func _make_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_prompt = Label.new()
	UIStyle.menu_font_on(_prompt)
	_prompt.add_theme_font_size_override("font_size", 34)
	_prompt.add_theme_color_override("font_outline_color", KitForms.INK)
	_prompt.add_theme_constant_override("outline_size", 10)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -56
	_prompt.offset_top = -56
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.08, 0.07, 0.72)
	plate.set_corner_radius_all(16)
	plate.content_margin_left = 26.0
	plate.content_margin_right = 26.0
	plate.content_margin_top = 6.0
	plate.content_margin_bottom = 8.0
	_prompt.add_theme_stylebox_override("normal", plate)
	_prompt.visible = false
	_hud.add_child(_prompt)


## A box standing on `at`, in the still part of the room unless `on` is given.
func box(dims: Vector3, mat: Material, at: Vector3, yaw := 0.0, on: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	return KitForms.add(on if on != null else _set, mesh, mat, at + Vector3(0, dims.y / 2.0, 0), Vector3(0, deg_to_rad(yaw), 0))


## Plank floor, plastered walls with a wooden lower half, corner posts and a beam along the back. `gaps` are doorways in the
## back wall: {"x": its middle, "w": how wide}, GAP_HIGH high, with nothing behind them unless the room builds it.
func shell(wall: Color, wood: Color, planks: Color, gaps: Array[Dictionary] = []) -> void:
	var w := size.x
	var d := size.y
	box(Vector3(w + 0.5, 0.3, d + 0.3), KitForms.paint(planks.darkened(0.45), 0.0), Vector3(0, -0.36, 0))
	var n := roundi(d / 0.42)
	for i in n:
		var z := -d / 2.0 + (i + 0.5) * d / n
		var joint := fmod(i * 0.37 + 0.2, 1.0) * w * 0.7 - w * 0.35
		for side in 2:
			var from := -w / 2.0 if side == 0 else joint
			var to := joint if side == 0 else w / 2.0
			var shade := planks.darkened(0.05 * ((i * 3 + side * 2) % 4))
			box(Vector3(to - from - 0.025, 0.06, d / n - 0.025), KitForms.paint(shade, 0.0), Vector3((from + to) / 2.0, -0.06, z))
	var plaster := KitForms.paint(wall, 0.0)
	var panel := KitForms.paint(wood, 0.0)
	var post := KitForms.paint(wood.darkened(0.22), INK_LINE)
	var from_x := -w / 2.0
	for g in gaps + [{"x": w / 2.0 + 0.5, "w": 1.0}]:   # the last is the far end of the wall
		var to_x := float(g["x"]) - float(g["w"]) / 2.0
		var mid := (from_x + to_x) / 2.0
		box(Vector3(to_x - from_x + (0.4 if gaps.is_empty() else 0.0), WALL_HIGH, 0.2), plaster, Vector3(mid, 0, -d / 2.0 - 0.1))
		box(Vector3(to_x - from_x, 0.95, 0.06), panel, Vector3(mid, 0, -d / 2.0 + 0.02))
		box(Vector3(to_x - from_x, 0.09, 0.12), post, Vector3(mid, 0.95, -d / 2.0 + 0.04))
		if to_x < w / 2.0 - 0.01:
			box(Vector3(g["w"], WALL_HIGH - GAP_HIGH, 0.2), plaster, Vector3(g["x"], GAP_HIGH, -d / 2.0 - 0.1))
		from_x = to_x + float(g["w"])
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.2, WALL_HIGH, d), plaster, Vector3(sx * (w / 2.0 + 0.1), 0, 0))
		box(Vector3(0.06, 0.95, d), panel, Vector3(sx * (w / 2.0 - 0.02), 0, 0))
		box(Vector3(0.12, 0.09, d), post, Vector3(sx * (w / 2.0 - 0.04), 0.95, 0))
		box(Vector3(0.24, WALL_HIGH + 0.1, 0.24), post, Vector3(sx * (w / 2.0 - 0.04), 0, -d / 2.0 + 0.06))
		box(Vector3(0.24, WALL_HIGH + 0.1, 0.24), post, Vector3(sx * (w / 2.0 + 0.04), 0, d / 2.0))
	var boards := roundi(w / 0.5)
	for i in range(1, boards):
		var board_x := -w / 2.0 + i * w / boards
		if gaps.any(func(g: Dictionary) -> bool: return absf(board_x - float(g["x"])) < float(g["w"]) / 2.0 + 0.02):
			continue
		box(Vector3(0.025, 0.95, 0.02), KitForms.paint(wood.darkened(0.3), 0.0), Vector3(-w / 2.0 + i * w / boards, 0, -d / 2.0 + 0.055))
	box(Vector3(w + 0.3, 0.26, 0.28), post, Vector3(0, WALL_HIGH - 0.2, -d / 2.0 + 0.08))


## A big book on a stand to read, open towards `yaw`: `words` for the prompt, `id` its conversation in lines/rooms.txt.
func book(at: Vector3, yaw: float, words: String, id: String) -> void:
	model("res://assets/rooms/guest_book.glb", 1.05, at, yaw)
	spots.append({"at": at + Vector3(0, 0, 0.7).rotated(Vector3.UP, deg_to_rad(yaw)), "r": 0.75, "words": words, "call": say.bind(id)})


## A piece of the furniture set (assets/rooms/furniture.glb) with its foot on `at`. `solid` keeps Pip out of it.
func furniture(piece: String, at: Vector3, yaw := 0.0, k := 1.0, solid := true) -> MeshInstance3D:
	var scene := (load(FURNITURE) as PackedScene).instantiate()
	var from := scene.find_child(piece, true, false) as MeshInstance3D
	assert(from != null, "no furniture called " + piece)
	var one := MeshInstance3D.new()
	one.mesh = from.mesh
	one.material_override = _painted(from.get_active_material(0) as BaseMaterial3D, FURNITURE_SCALE * k)
	scene.free()
	one.position = at
	one.rotation.y = deg_to_rad(yaw)
	one.scale = Vector3.ONE * FURNITURE_SCALE * k
	add_child(one)
	if solid:
		_block(one)
	return one


static func _painted(from: BaseMaterial3D, k: float) -> StandardMaterial3D:
	var mat := from.duplicate() as StandardMaterial3D
	mat.metallic = 0.0
	mat.metallic_texture = null
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.next_pass = KitForms.ink(INK_LINE / k)
	return mat


## One of the town's own models, or a cat: `tall` high, foot on `at`.
func model(path: String, tall: float, at: Vector3, yaw := 0.0, solid := true) -> Node3D:
	var holder := KitForms.model(path, tall, INK_LINE)
	holder.position = at
	holder.rotation.y = deg_to_rad(yaw)
	add_child(holder)
	for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if solid:
			_block(mesh)
	return holder


## Somebody from the creature kit, `tall` in Pips, facing `yaw`.
func creature(kind: String, skin: String, tall: float, at: Vector3, yaw := 0.0, doing := "idle") -> KitCreature:
	var who := KitCreature.new()
	who.creature = kind
	who.skin = skin
	who.height = tall
	who.action = doing
	who.walking = true   # or it stands like a statue
	who.position = at
	who.rotation_degrees.y = yaw
	add_child(who)
	return who


func _block(mesh: MeshInstance3D) -> void:
	var b := (mesh.global_transform if mesh.is_inside_tree() else mesh.transform) * mesh.get_aabb()
	block(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))


func block(rect: Rect2) -> void:
	blockers.append({"rect": rect})


func lamp(at: Vector3, colour := Color(1.0, 0.76, 0.46), power := 2.2, reach := 5.5, shadow := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = power
	light.omni_range = reach
	light.shadow_enabled = shadow
	light.position = at
	add_child(light)
	return light


## A window in the back wall, its middle at (x, y). `mat` is what is seen through it.
func window(x: float, y: float, wide: float, tall: float, mat: Material, wood: Color) -> void:
	var z := -size.y / 2.0
	var frame := KitForms.paint(wood, INK_LINE)
	var pane := QuadMesh.new()
	pane.size = Vector2(wide, tall)
	KitForms.add(self, pane, mat, Vector3(x, y, z + 0.03))
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.12, tall + 0.2, 0.14), frame, Vector3(x + sx * wide / 2.0, y - tall / 2.0 - 0.1, z + 0.06))
	for sy: float in [-1.0, 1.0]:
		box(Vector3(wide + 0.3, 0.12, 0.16), frame, Vector3(x, y + sy * tall / 2.0 - 0.06, z + 0.06))
	box(Vector3(wide + 0.44, 0.07, 0.34), frame, Vector3(x, y - tall / 2.0 - 0.12, z + 0.14))
	box(Vector3(0.05, tall, 0.06), frame, Vector3(x, y - tall / 2.0, z + 0.05))
	box(Vector3(wide, 0.05, 0.06), frame, Vector3(x, y, z + 0.05))


## One of the game's own paintings in a frame. `side` is the wall: -1 left, 0 back, 1 right; `along` is x on the back wall, z on
## the others.
func picture(screen: String, side: int, along: float, y: float, wide: float, wood := Color("c08a3e")) -> void:
	var turn := -side * PI / 2.0
	var at := Vector3(along, y, -size.y / 2.0 + 0.05) if side == 0 else Vector3(side * (size.x / 2.0 - 0.03), y, along)
	var out := Basis(Vector3.UP, turn) * Vector3(0, 0, 0.05)
	var tall := wide * 0.62
	var frame := BoxMesh.new()
	frame.size = Vector3(wide + 0.16, tall + 0.16, 0.07)
	KitForms.add(_set, frame, KitForms.paint(wood, INK_LINE), at, Vector3(0, turn, 0))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/screens/%s/%s_bg.jpg" % [screen, screen])
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	var canvas := QuadMesh.new()
	canvas.size = Vector2(wide, tall)
	KitForms.add(self, canvas, mat, at + out, Vector3(0, turn, 0))


## A round rug in rings, the outside one first.
func round_rug(at: Vector3, radius: float, colours: Array[Color]) -> void:
	for i in colours.size():
		KitForms.tube(_set, radius * (1.0 - i / float(colours.size())), radius * (1.0 - i / float(colours.size())), 0.012 + i * 0.004,
				KitForms.paint(colours[i], 0.0), at, Vector3.ZERO, 40)


## Hides this room's lost thing (LostThings) at `at`, if he hasn't had it already: it winks now and then, and talk picks it up.
func hide_lost(at: Vector3, yaw := 0.0, reach := 0.75) -> void:
	var id := LostThings.in_room((get_script() as Script).resource_path.get_file().get_basename())
	if id == "" or LostThings.found(id):
		return
	var thing := LostThings.make(id)
	thing.position = at
	thing.rotation.y = deg_to_rad(yaw)
	add_child(thing)
	_dropped = {"id": id, "node": thing, "wink": 1.5}
	_dropped["spot"] = {"at": Vector3(at.x, 0, at.z), "r": reach, "words": "what's that?", "call": _take_lost}
	spots.append(_dropped["spot"])


func _wink(delta: float) -> void:
	if _dropped.is_empty():
		return
	_dropped["wink"] = float(_dropped["wink"]) - delta
	if _dropped["wink"] > 0.0:
		return
	_dropped["wink"] = 2.6
	var thing := _dropped["node"] as Node3D
	var star := KitForms.ball(thing, 0.05, KitForms.paint(Color("fff6c8"), 0.0, 2.2), Vector3(0.08, 0.3, 0.1), Vector3(1, 1, 0.3))
	var tw := star.create_tween()
	tw.tween_property(star, "scale", Vector3(0.25, 3.2, 0.25), 0.16)
	tw.tween_property(star, "scale", Vector3(3.2, 0.25, 0.25), 0.16)
	tw.tween_property(star, "scale", Vector3.ZERO, 0.2)
	tw.tween_callback(star.queue_free)


func _take_lost() -> void:
	var id: String = _dropped["id"]
	var thing := _dropped["node"] as Node3D
	spots.erase(_dropped["spot"])
	_dropped = {}
	LostThings.find(id)
	await show_off(thing)
	# typed out in full: `[x] as Array[String] if ... else [] as Array[String]` gives a plain Array on one side, and the
	# call fails with Pip left busy
	var then: Array[String] = []
	if LostThings.count_found() == 1 and not GameState.get_flag("room_store_met"):
		then.append("lost_first")
	await say("lost_" + id, {}, then)
	thing.queue_free()


## Holds something up over his head for all to see.
func show_off(thing: Node3D) -> void:
	busy = true
	play("res://assets/audio/stack/level.ogg", -6.0)
	_face.flash(&"happy", 2.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(thing, "position", pip.position + Vector3(0, 1.25, 0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(thing, "rotation", Vector3(0, TAU, 0), 0.9)
	await tw.finished
	burst(thing.position + Vector3(0, 0.2, 0), Color("ffe49a"), 16, 1.8, 0.03)


## Painted words on something, facing the room.
func words_on(words: String, at: Vector3, big := 0.0022, colour := KitForms.INK, turn := Vector3.ZERO, on: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = UIStyle.board_font()
	l.font_size = 64
	l.pixel_size = big
	l.outline_size = 0
	l.modulate = colour
	l.shaded = false
	l.position = at
	l.rotation = turn
	(on if on != null else self).add_child(l)
	return l


func doormat() -> void:
	var at := Vector3(0, 0, size.y / 2.0 - 0.42)
	box(Vector3(1.3, 0.035, 0.62), KitForms.paint(Color("a8663c"), 0.0), at, 0.0, self)
	box(Vector3(1.1, 0.04, 0.44), KitForms.paint(Color("d9a35b"), 0.0), at, 0.0, self)
	spots.append({"at": at, "r": 0.6, "words": "go back outside", "call": leave})


# --- Every frame ---

func _process(delta: float) -> void:
	clock += delta
	_quiet = maxf(_quiet - delta, 0.0)
	_place_camera(minf(1.0, delta * 3.2))
	_wink(delta)
	_step(delta)
	if Input.is_action_just_pressed("run_toggle") and not captive:
		_run = not _run
	var free := not busy and not _leaving and _fart_t <= 0.0
	var near := nearest_spot() if free and not captive else {}
	if not captive:   # a room with his controls says for itself what they do (`hint`)
		_show_prompt(near)
	if not free or _quiet > 0.0 or PauseMenu.closed_frame == Engine.get_process_frames():
		return
	if captive:
		for action: StringName in [&"talk", &"cancel", &"fart", &"move_left", &"move_right", &"move_up", &"move_down"]:
			if Input.is_action_just_pressed(action):
				_press(action)
				return
		return
	if Input.is_action_just_pressed("fart"):
		let_fart()
	elif Input.is_action_just_pressed("talk") and not near.is_empty():
		(near["call"] as Callable).call()


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not busy and not captive and not _leaving and _fart_t <= 0.0:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	walk(dir, delta)
	if not captive:
		rester.tick(dir == Vector2.ZERO and not busy and _fart_t <= 0.0, delta)
	# walking off the front of the mat is the way out too
	if dir.y > 0.3 and absf(pip.position.x) < 0.75 and pip.position.z >= size.y / 2.0 - 0.13:
		leave()


func walk(dir: Vector2, delta: float) -> void:
	var moving := dir.length() > 0.1
	var speed := RUN if _run else WALK
	if moving:
		var step := dir.normalized() * speed * delta
		for axis: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
			var to := Vector2(pip.position.x, pip.position.z) + axis
			if is_free(to):
				pip.position = Vector3(to.x, pip.position.y, to.y)
		pip_yaw = atan2(dir.x, dir.y)
		pip.rotation.y = lerp_angle(pip.rotation.y, pip_yaw, minf(1.0, delta * 12.0))
	if _fart_t > 0.0 or captive:
		return
	sounds.walk_tick(_anim, moving, "boards")
	var gait: Array = PipLoops.gait(speed / pip.scale.x, _run)
	var want: String = gait[0] if moving else "pip_idle"
	if want != _gait:
		_gait = want
		_anim.play(want)
	_anim.speed_scale = gait[1] if moving else 1.0


func is_free(at: Vector2) -> bool:
	if absf(at.x) > size.x / 2.0 - PIP_WIDE or at.y < -size.y / 2.0 + PIP_WIDE or at.y > size.y / 2.0 - 0.1:
		return false
	for b in blockers:
		if b.has("rect"):
			if (b["rect"] as Rect2).grow(PIP_WIDE * 0.8).has_point(at):
				return false
		elif at.distance_to(b["c"]) < float(b["r"]) + PIP_WIDE * 0.8:
			return false
	return true


func nearest_spot() -> Dictionary:
	var best := {}
	var least := INF
	for s in spots:
		var d := Vector2(pip.position.x - s["at"].x, pip.position.z - s["at"].z).length()
		if d <= float(s["r"]) and d < least:
			least = d
			best = s
	return best


func _show_prompt(near: Dictionary) -> void:
	_prompt.visible = not near.is_empty()
	if near.is_empty():
		return
	var words: String = near["words"].call() if near["words"] is Callable else String(near["words"])
	hint("{talk}: " + words)


## Words along the bottom of the screen, with the buttons in use filled in.
func hint(words: String) -> void:
	_prompt.visible = words != ""
	_prompt.text = ButtonHints.fill(words)


func _place_camera(k: float) -> void:
	var p := pip.position
	var at := Vector3(p.x * 0.3, 4.0, size.y / 2.0 + 5.9)
	var look := Vector3(p.x * 0.4, 0.95, clampf(p.z, -1.5, 1.5) * 0.25 - 0.5)
	if not shot.is_empty():
		at = shot["at"]
		look = shot["look"]
	if _look == Vector3.INF:
		camera.position = at
		_look = look
	camera.position = camera.position.lerp(at, k)
	_look = _look.lerp(look, k)
	camera.fov = lerpf(camera.fov, float(shot.get("fov", 36.0)), k)
	camera.look_at(_look)


# --- Doing things ---

## A fart from the pause menu: the room may have a use for it.
func press_fart() -> void:
	if captive:
		_press(&"fart")
	else:
		let_fart()


func let_fart() -> void:
	_fart_t = FART_HOLD
	farts += 1
	_gait = ""
	if not captive:
		_anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
		_anim.speed_scale = 1.0
		_anim.play("pip_fart")
	await wait(FART_RELEASE)
	puff(pip.position - Vector3(sin(pip.rotation.y), 0, cos(pip.rotation.y)) * 0.4 + Vector3(0, 0.4, 0))
	sounds.fart()
	_farted()
	await wait(FART_HOLD - FART_RELEASE)
	_fart_t = 0.0


## Seconds of the room's own time: it stands still when the game is paused.
func wait(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_interval(seconds)
	await tw.finished


## Plays a conversation from lines/rooms.txt and gives his controls back after it. `fills` swaps words in: {"n": "12"} for {n};
## the conversations in `then` follow on in the same window.
func say(id: String, fills := {}, then: Array[String] = []) -> void:
	busy = true
	hint("")
	var box_ := DialogueBox.open(get_tree(), id, false, LINES)
	if box_ != null:
		box_.process_mode = Node.PROCESS_MODE_PAUSABLE   # the district it is put on is off
		for more in then:
			box_.add_lines(DialogueBox.load_conversation(more, LINES))
		if not fills.is_empty():
			for l: Dictionary in box_._lines:
				l["text"] = String(l["text"]).format(fills)
			box_._show()
		await box_.finished
	_quiet = 0.25
	busy = false


## Whether the pause menu may open and the game be saved: nobody is talking and nothing is running that would be cut off.
func at_ease() -> bool:
	return not busy and not _leaving and _fart_t <= 0.0


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	left.emit()


func play(file: String, db := 0.0, pitch := 1.0) -> void:
	var path := file if file.begins_with("res://") else SOUNDS + file
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch
	p.bus = GameSettings.bus("Effects")
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## A looping sound of the room's (rain, a purr), at `level` 0 to 1. Call again to change the level; it eases there.
func loop(file: String, level: float) -> void:
	if not _loops.has(file):
		if not ResourceLoader.exists(SOUNDS + file):
			return
		var p := AudioStreamPlayer.new()
		p.stream = load(SOUNDS + file)
		p.bus = GameSettings.bus("Effects")
		p.volume_db = -60.0
		p.finished.connect(p.play)
		add_child(p)
		p.play()
		_loops[file] = p
	var player := _loops[file] as AudioStreamPlayer
	player.volume_db = lerpf(player.volume_db, linear_to_db(maxf(level, 0.001)), 0.08)


func puff(at: Vector3, colour := Color(0.72, 0.8, 0.42), power := 0.35) -> void:
	var p := bits(at, colour, int(lerpf(14.0, 60.0, power)), lerpf(1.0, 1.8, power), lerpf(0.1, 0.24, power))
	p.spread = 180.0
	p.initial_velocity_min = lerpf(0.4, 2.0, power)
	p.initial_velocity_max = lerpf(1.0, 4.5, power)
	p.gravity = Vector3(0, 0.4, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0


## Sparks, crumbs or splashes thrown up from a point.
func burst(at: Vector3, colour: Color, count := 24, speed := 3.5, big := 0.05) -> void:
	var p := bits(at, colour, count, 0.8, big)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7.0, 0)


## Round bits that fade: one go of them, or a stream if `forever`.
func bits(at: Vector3, colour: Color, count: int, life: float, big: float, forever := false) -> CPUParticles3D:
	var fade := Gradient.new()
	fade.set_color(0, Color(colour, 0.8))
	fade.set_color(1, Color(colour, 0.0))
	var p := CPUParticles3D.new()
	p.amount = maxi(count, 1)
	p.lifetime = life
	p.one_shot = not forever
	p.explosiveness = 0.0 if forever else 0.95
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var mesh := SphereMesh.new()
	mesh.radius = big
	mesh.height = big * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	p.color_ramp = fade
	p.position = at
	add_child(p)
	p.emitting = true
	if not forever:
		p.finished.connect(p.queue_free)
	return p


## A word that floats up from something and fades: a purr, a note.
func float_word(words: String, at: Vector3, colour := Color("fff1d0"), big := 0.0045) -> void:
	var l := Label3D.new()
	l.text = words
	l.font = UIStyle.board_font()
	l.font_size = 72
	l.pixel_size = big
	l.outline_size = 18
	l.outline_modulate = KitForms.INK
	l.modulate = colour
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position", at + Vector3(randf_range(-0.2, 0.2), 0.8, 0), 1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(1.0)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.6).set_delay(1.0)
	tw.chain().tween_callback(l.queue_free)


## Up on his feet at once, from lying or sitting.
func stand() -> void:
	rester.alone = 0.0
	rester.pose.sit = 0.0
	rester.pose.perch = 0.0
	rester.pose.lie = 0.0
	rester.pose.doze = 0.0
	rester.leaf.on = false


## Sits him up on the stool he has been `put` at, its top `high` metres off the floor. `stand` gets him down.
func perch(high: float) -> void:
	rester.pose.seat = high / pip.scale.x
	rester.pose.perch = 1.0


## Puts him at `at` facing `yaw`, for a scene or a game that has his controls.
func put(at: Vector3, yaw: float) -> void:
	pip.position = at
	pip.rotation.y = yaw
	pip_yaw = yaw


func clip(which: String, speed := 1.0) -> void:
	_gait = ""
	if _anim.has_animation(which):
		_anim.play(which, 0.25)
		_anim.speed_scale = speed
