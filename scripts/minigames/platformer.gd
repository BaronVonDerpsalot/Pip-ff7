extends Node3D
## Minigame prototype (THE-174, Later: Minigames): a short side-view platformer. Pip runs and jumps through one
## level read from a JSON file (data/platformer/levels/, format in platformer_level.gd), collecting coins,
## stomping walkers, dodging spikes and reaching the flag. The world is real 3D (CC0 Kenney blocks, a
## perspective camera that follows on X and Y) but everything plays on one plane, so the controller is plain
## grid maths: the level is a grid, so a rectangle against cells never snags on seams the way a physics body does.
## Pip is his live model (PipLive3D) hung in the scene as a flat sprite; there are no jump or land clips on his
## rig (that is rig work and needs the user's yes), so he runs in the air and squashes and stretches instead.
## Not part of the game: open scenes/minigames/pip_platformer.tscn and run it (F6), or pick it in the debug
## menu's Scenes page.
## Controls: move_left/move_right run; talk (pad A, Space, Enter) jumps (hold it for a higher jump, which also
## restarts after a win); fart (pad X, Q) lets out a green cloud behind him that kills walkers it reaches (it costs
## gas from a GasMeter that refills, so it can't be spammed) and, in the air, is also one extra jump, with the
## sound. The phone's Talk and Fart buttons already work. No new input action: a dedicated jump action wants the
## editor, and is a later step.

const KENNEY := "res://assets/minigames/platformer/kenney/"
const BACKDROP := preload("res://assets/screens/marsh_wide/marsh_wide_bg.jpg")
const FART_SOUND := preload("res://assets/pip/fart.wav")

## Which level to play.
@export_file("*.json") var level_path := "res://data/platformer/levels/level_01.json"
## Show the level picker first (until a level is chosen). Probes and the autopilot skip it.
@export var show_picker := true
## Plays itself (a simple bot), for checking the scene without a pad and for probes.
@export var autopilot := false

# Pip's body, in cells (a cell is one block): his feet are the origin, so the box is half_w either side of x and
# BODY_H above y.
const HALF_W := 0.32
const BODY_H := 1.5
# Run and jump feel, per second. Jump height is about v^2 / (2 * GRAVITY): 16.5 gives about three and a half cells held
# and about one tapped.
const RUN_SPEED := 7.5
const GROUND_ACCEL := 60.0
const GROUND_DECEL := 70.0
const AIR_ACCEL := 38.0
const AIR_DECEL := 14.0
const JUMP_SPEED := 16.5
const FART_SPEED := 11.5
const STOMP_SPEED := 12.0
const GRAVITY := 38.0
const FALL_GRAVITY_MULT := 1.35
const JUMP_CUT_MULT := 2.6
const TERMINAL := 24.0
const COYOTE := 0.1
const JUMP_BUFFER := 0.12
const WALKER_SPEED := 1.8
## How far a walker strays from where it started, in cells.
const WALKER_RANGE := 4.0
const KILL_Y := -4.0
## Fart attack: gas cost (of 100), how fast gas refills per second, the cloud's size in cells and how long it lasts.
const FART_COST := 34.0
const GAS_REFILL := 22.0
const CLOUD_WIDTH := 3.2
const CLOUD_HEIGHT := 2.2
const CLOUD_TIME := 0.55

# Camera: a narrow perspective view straight along -Z, a little above Pip.
const CAM_DISTANCE := 20.0
const CAM_FOV := 32.0
const CAM_LIFT := 1.5
const CAM_LOOK_AHEAD := 2.5

# Pip's frame (PipLive3D): 320 px square at 50 px a unit, feet at pixel row 276. PIP_HEIGHT_PX is how tall he
# stands in that frame, so PIP_HEIGHT cells tall on screen sets the sprite's size.
const FRAME_FEET_PX := 276.0
const FRAME_CENTRE_PX := 160.0
const PIP_HEIGHT_PX := 239.0
const PIP_HEIGHT := 1.75

## Multiplies the blocks' colour (Kenney's are bright orange).
const BLOCK_TINT := Color(0.62, 0.7, 0.5)

enum State { PLAYING, DEAD, WON }

## Replaces the keyboard and pad (probes and the autopilot): a Callable returning
## {dir, jump_pressed, jump_held, fart_pressed}.
var input_override := Callable()

var level: PlatformerLevel
var state := State.PLAYING
var pos := Vector2.ZERO          # Pip's feet, in cells
var vel := Vector2.ZERO
var grounded := false
var facing := 1.0
var coins := 0
var coins_total := 0
var time_played := 0.0
var death_reason := ""
var _invulnerable := 0.0
var _prev_y := 0.0

var _coyote := 0.0
var _buffer := 0.0
var _air_fart := true
var _was_grounded := false

var _live: PipLive3D
var _rig: Node3D
var _sprite: Sprite3D
var _camera: Camera3D
var _backdrop: Sprite3D
var _cam_pos := Vector2.ZERO
var _coin_nodes: Dictionary = {}     # Vector2i -> Node3D
var _walkers: Array[Dictionary] = [] # {node, pos, dir, alive}
var _spikes: Array[Vector2i] = []
var _goal := Vector2i(-1, -1)
var _label: Label
var _big: Label
var _flag: Node3D
var _sounds: Dictionary = {}
var _fart_player: AudioStreamPlayer
var _state_time := 0.0
var _restarting := false
var gas: GasMeter
var _clouds: Array[Dictionary] = []  # {node, rect, age}


## The level picked on the picker, kept across the scene reloads of a run. Empty: show the picker.
static var chosen_level := ""
const LEVEL_DIR := "res://data/platformer/levels/"

var _picker: CanvasLayer
var _picker_levels: Array[Dictionary] = []   # {path, meta, size}
var _picker_index := 0
var _picker_labels: Array[Label] = []
var _picker_info: Label


func _ready() -> void:
	if show_picker and chosen_level == "" and not autopilot and not input_override.is_valid():
		_open_picker()
		return
	if chosen_level != "":
		level_path = chosen_level
	level = PlatformerLevel.load_file(level_path)
	if level == null:
		return
	_build_environment()
	_build_level()
	_build_pip()
	_build_hud()
	for sound in ["coin", "jump", "land", "fall"]:
		var player := AudioStreamPlayer.new()
		player.stream = load(KENNEY + sound + ".ogg")
		add_child(player)
		_sounds[sound] = player
	_fart_player = AudioStreamPlayer.new()
	_fart_player.stream = FART_SOUND
	add_child(_fart_player)
	gas = GasMeter.new()
	gas.refill_per_second = GAS_REFILL
	var start := level.start_cell()
	pos = Vector2(start.x + 0.5, start.y)
	_cam_pos = Vector2(pos.x, pos.y)
	_place_camera(1.0)
	_refresh_hud()


# --- world -----------------------------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.9)
	env.ambient_light_energy = 0.75
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.96, 0.86)
	add_child(sun)

	_camera = Camera3D.new()
	_camera.fov = CAM_FOV
	_camera.near = 1.0
	_camera.far = 200.0
	add_child(_camera)
	_camera.current = true

	# The marsh painting far behind, sliding slowly, so the plane has somewhere to be.
	_backdrop = Sprite3D.new()
	_backdrop.texture = BACKDROP
	_backdrop.pixel_size = 0.05
	_backdrop.shaded = false
	_backdrop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_backdrop.position.z = -60.0
	add_child(_backdrop)


## The first mesh in a model file and the transform to put it at the model's origin.
func _mesh_of(file: String) -> Array:
	var root := (load(KENNEY + file + ".glb") as PackedScene).instantiate()
	var found := root.find_children("*", "MeshInstance3D", true, false)
	var instance := found[0] as MeshInstance3D
	var xf := Transform3D.IDENTITY
	var node: Node = instance
	while node != root and node != null:
		xf = (node as Node3D).transform * xf
		node = node.get_parent()
	var mesh := instance.mesh
	root.free()
	return [mesh, xf]


## One MultiMeshInstance3D drawing the mesh at every transform.
func _scatter(file: String, transforms: Array[Transform3D], tint := Color.WHITE) -> void:
	if transforms.is_empty():
		return
	var made := _mesh_of(file)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = made[0]
	if tint != Color.WHITE:
		# Colour the blocks toward the marsh, so they sit a little less loudly on the painting.
		var mesh := (made[0] as Mesh).duplicate() as Mesh
		for surface in mesh.get_surface_count():
			var mat := mesh.surface_get_material(surface)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				(mat as BaseMaterial3D).albedo_color = tint
				mesh.surface_set_material(surface, mat)
		multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i] * (made[1] as Transform3D))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	add_child(instance)


func _model(file: String, at: Vector3, scale := 1.0) -> Node3D:
	var node := (load(KENNEY + file + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.scale = Vector3.ONE * scale
	add_child(node)
	return node


func _build_level() -> void:
	var blocks: Array[Transform3D] = []
	var tufts: Array[Transform3D] = []
	var planks: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# The front face of each block sits on z = 0, where Pip stands.
	for r in level.height:
		var cy := level.height - 1 - r
		for cx in level.width:
			match level.rows[r][cx]:
				PlatformerLevel.SOLID:
					blocks.append(Transform3D(Basis.IDENTITY, Vector3(cx + 0.5, cy, -0.5)))
					if not level.is_solid(cx, cy + 1) and rng.randf() < 0.45:
						var spin := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
						tufts.append(Transform3D(spin, Vector3(cx + rng.randf_range(0.2, 0.8), cy + 1.0, rng.randf_range(-0.9, -0.1))))
				PlatformerLevel.ONE_WAY:
					# Kenney's platform is 2 x 0.55 x 2: squeezed into the top of the cell.
					planks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.5, 0.35, 0.3)), Vector3(cx + 0.5, cy + 0.8, -0.2)))
				PlatformerLevel.COIN:
					var coin := _model("coin", Vector3(cx + 0.5, cy + 0.3, -0.05), 1.4)
					_coin_nodes[Vector2i(cx, cy)] = coin
					coins_total += 1
				PlatformerLevel.SPIKES:
					_spikes.append(Vector2i(cx, cy))
					_make_spikes(cx, cy)
				PlatformerLevel.WALKER:
					_walkers.append({"node": _make_walker(), "pos": Vector2(cx + 0.5, cy), "home": cx + 0.5, "dir": -1.0, "alive": true})
				PlatformerLevel.GOAL:
					_goal = Vector2i(cx, cy)
					_flag = _model("flag", Vector3(cx + 0.5, cy, -0.1), 1.5)
	_scatter("brick", blocks, BLOCK_TINT)
	_scatter("grass-small", tufts)
	_scatter("platform", planks)
	for walker in _walkers:
		(walker["node"] as Node3D).position = Vector3(walker["pos"].x, walker["pos"].y, -0.05)


func _make_spikes(cx: int, cy: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.84, 0.9)
	mat.roughness = 0.4
	for i in 3:
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.17
		mesh.height = 0.55
		mesh.radial_segments = 8
		mesh.material = mat
		cone.mesh = mesh
		cone.position = Vector3(cx + 0.2 + i * 0.3, cy + 0.275, -0.1)
		add_child(cone)


func _make_walker() -> Node3D:
	var root := Node3D.new()
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.62, 0.25, 0.4)
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.8
	sphere.material = body_mat
	body.mesh = sphere
	body.position.y = 0.4
	body.scale = Vector3(1.05, 0.95, 0.9)
	root.add_child(body)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 1, 0.95)
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.1, 0.05, 0.1)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.13
		eye_mesh.height = 0.26
		eye_mesh.material = eye_mat
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.17, 0.52, 0.32)
		root.add_child(eye)
		var pupil := MeshInstance3D.new()
		var pupil_mesh := SphereMesh.new()
		pupil_mesh.radius = 0.06
		pupil_mesh.height = 0.12
		pupil_mesh.material = pupil_mat
		pupil.mesh = pupil_mesh
		pupil.position = Vector3(side * 0.17, 0.5, 0.43)
		root.add_child(pupil)
	add_child(root)
	return root


func _build_pip() -> void:
	_live = PipLive3D.new()
	_live.elevation = 0.0   # seen from the side, level with him
	add_child(_live)
	_rig = Node3D.new()
	add_child(_rig)
	_sprite = Sprite3D.new()
	_sprite.texture = _live.viewport.get_texture()
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_sprite.pixel_size = PIP_HEIGHT / PIP_HEIGHT_PX
	_sprite.position.y = (FRAME_FEET_PX - FRAME_CENTRE_PX) * _sprite.pixel_size
	_rig.add_child(_sprite)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(40, 28)
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	_label.add_theme_constant_override("outline_size", 10)
	layer.add_child(_label)
	_big = Label.new()
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.add_theme_font_size_override("font_size", 84)
	_big.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	_big.add_theme_constant_override("outline_size", 16)
	layer.add_child(_big)
	var help := Label.new()
	help.text = "Run: stick or arrows    Jump: A or Space (hold for higher)    Fart: X or Q (kills walkers behind you, costs gas; one more jump in the air)"
	help.position = Vector2(40, 1010)
	help.add_theme_font_size_override("font_size", 30)
	help.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	help.add_theme_constant_override("outline_size", 8)
	layer.add_child(help)


func _refresh_hud() -> void:
	var title := str(level.meta.get("title", "Level"))
	_label.text = "%s      Coins %d / %d      Gas %d      %.1f s" % [title, coins, coins_total, roundi(gas.gas), time_played]


# --- play ------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _picker != null:
		_step_picker()
		return
	if level == null:
		return
	if _restarting:
		return
	delta = minf(delta, 1.0 / 30.0)
	_state_time += delta
	gas.tick(delta)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	if Input.is_action_just_pressed("cancel") and show_picker and not autopilot:
		chosen_level = ""
		_restart()
		return
	match state:
		State.PLAYING:
			time_played += delta
			step(delta, _read_input(delta))
		State.DEAD:
			if _state_time > 0.9:
				_restart()
				return
		State.WON:
			if _state_time > 1.0 and Input.is_action_just_pressed("talk"):
				chosen_level = ""   # back to the picker
				_restart()
				return
	_step_walkers(delta, state == State.PLAYING)
	_step_clouds(delta)
	_animate(delta)
	_place_camera(delta)
	_refresh_hud()


func _read_input(delta: float) -> Dictionary:
	if input_override.is_valid():
		return input_override.call()
	if autopilot:
		return _bot(delta)
	return {
		"dir": Input.get_axis("move_left", "move_right"),
		"jump_pressed": Input.is_action_just_pressed("talk"),
		"jump_held": Input.is_action_pressed("talk"),
		"fart_pressed": Input.is_action_just_pressed("fart"),
	}


# --- level picker ------------------------------------------------------------------------------------------

func _open_picker() -> void:
	for file in DirAccess.get_files_at(LEVEL_DIR):
		if file.ends_with(".json"):
			var loaded := PlatformerLevel.load_file(LEVEL_DIR + file)
			if loaded != null:
				_picker_levels.append({"path": LEVEL_DIR + file, "meta": loaded.meta, "size": Vector2i(loaded.width, loaded.height)})
	# Our own level first, then the rest by title.
	_picker_levels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ao: bool = a["meta"].get("converted_by", "") == ""
		var bo: bool = b["meta"].get("converted_by", "") == ""
		if ao != bo:
			return ao
		return str(a["meta"].get("title", "")) < str(b["meta"].get("title", "")))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.86)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	_picker = CanvasLayer.new()
	add_child(_picker)
	var back := TextureRect.new()
	back.texture = BACKDROP
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picker.add_child(back)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.08, 0.1, 0.62)
	_picker.add_child(shade)
	var head := _picker_label("Pick a level", 72, Vector2(120, 50))
	_picker.add_child(head)
	var shown := mini(_picker_levels.size(), 12)
	for i in shown:
		var label := _picker_label("", 44, Vector2(160, 170 + i * 62))
		_picker.add_child(label)
		_picker_labels.append(label)
	_picker_info = _picker_label("", 32, Vector2(120, 960))
	_picker.add_child(_picker_info)
	_refresh_picker()


func _picker_label(text: String, size: int, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	label.add_theme_constant_override("outline_size", 10)
	return label


func _refresh_picker() -> void:
	var first := clampi(_picker_index - _picker_labels.size() / 2, 0, maxi(_picker_levels.size() - _picker_labels.size(), 0))
	for i in _picker_labels.size():
		var idx := first + i
		var label := _picker_labels[i]
		if idx >= _picker_levels.size():
			label.text = ""
			continue
		var meta: Dictionary = _picker_levels[idx]["meta"]
		label.text = ("> " if idx == _picker_index else "   ") + str(meta.get("title", "?"))
		label.modulate = Color(1.0, 0.9, 0.45) if idx == _picker_index else Color(0.92, 0.95, 1.0)
	var chosen: Dictionary = _picker_levels[_picker_index]["meta"] if not _picker_levels.is_empty() else {}
	var size: Vector2i = _picker_levels[_picker_index]["size"] if not _picker_levels.is_empty() else Vector2i.ZERO
	_picker_info.text = "by %s   [%s]   %d x %d cells      Up and down choose, Jump (A or Space) plays" % [
			chosen.get("author", "?"), chosen.get("licence", "?"), size.x, size.y]


func _step_picker() -> void:
	if _restarting or _picker_levels.is_empty():
		return
	var move := 0
	if Input.is_action_just_pressed("move_down"):
		move = 1
	elif Input.is_action_just_pressed("move_up"):
		move = -1
	if move != 0:
		_picker_index = posmod(_picker_index + move, _picker_levels.size())
		_refresh_picker()
	if Input.is_action_just_pressed("talk"):
		chosen_level = _picker_levels[_picker_index]["path"]
		_restart()


## Reloads the scene. The rest of this tick must not run: the old scene leaves the tree at once and its viewport
## is gone (this was the crash when Pip was hurt or died).
func _restart() -> void:
	_restarting = true
	get_tree().reload_current_scene()


## One tick of Pip. Public so probes can drive it with fixed steps.
func step(delta: float, input: Dictionary) -> void:
	var dir: float = input["dir"]
	var jump_pressed: bool = input["jump_pressed"]
	var jump_held: bool = input["jump_held"]
	if absf(dir) > 0.1:
		facing = signf(dir)

	# Running: quick to speed, quicker to stop, loose in the air.
	var target := dir * RUN_SPEED if absf(dir) > 0.1 else 0.0
	var accel := GROUND_ACCEL if grounded else AIR_ACCEL
	if absf(target) < 0.01:
		accel = GROUND_DECEL if grounded else AIR_DECEL
	vel.x = move_toward(vel.x, target, accel * delta)

	# Jumping, forgiving: a press just before landing still counts, and so does one just after running off an edge.
	_coyote = COYOTE if grounded else maxf(_coyote - delta, 0.0)
	_buffer = JUMP_BUFFER if jump_pressed else maxf(_buffer - delta, 0.0)
	if _buffer > 0.0 and _coyote > 0.0:
		vel.y = JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		grounded = false
		_rig.scale = Vector3(0.75, 1.3, 1.0)
		_play("jump")
	elif input["fart_pressed"]:
		var jumped := false
		if not grounded and _air_fart:
			_air_fart = false
			vel.y = FART_SPEED
			_rig.scale = Vector3(0.8, 1.25, 1.0)
			jumped = true
		# The cloud: out the back, so a jump fart blows it behind and below him.
		if gas.spend(FART_COST):
			_release_cloud()
			jumped = true
		if jumped:
			_fart_player.play()

	var gravity := GRAVITY
	if vel.y < 0.0:
		gravity *= FALL_GRAVITY_MULT
	elif not jump_held:
		gravity *= JUMP_CUT_MULT   # let go early and he stops rising sooner
	vel.y = maxf(vel.y - gravity * delta, -TERMINAL)

	_was_grounded = grounded
	_prev_y = pos.y
	var fall_speed := vel.y
	_move_x(vel.x * delta)
	_move_y(vel.y * delta)
	if grounded:
		_air_fart = true
		if not _was_grounded and fall_speed < -9.0:
			_rig.scale = Vector3(1.25, 0.78, 1.0)
			_play("land")

	if pos.y < KILL_Y:
		_die("fall")
		return
	_touch_things()


func _box_hits_solid(left: float, right: float, bottom: float, top: float) -> bool:
	for cy in range(floori(bottom), floori(top - 0.0001) + 1):
		for cx in range(floori(left), floori(right - 0.0001) + 1):
			if level.is_solid(cx, cy):
				return true
	return false


func _move_x(dx: float) -> void:
	if dx == 0.0:
		return
	var nx := pos.x + dx
	if _box_hits_solid(nx - HALF_W, nx + HALF_W, pos.y + 0.001, pos.y + BODY_H):
		# Snap to the wall.
		if dx > 0.0:
			nx = floorf(nx + HALF_W) - HALF_W - 0.0005
		else:
			nx = floorf(nx - HALF_W) + 1.0 + HALF_W + 0.0005
		vel.x = 0.0
	pos.x = nx


func _move_y(dy: float) -> void:
	var ny := pos.y + dy
	var left := floori(pos.x - HALF_W + 0.001)
	var right := floori(pos.x + HALF_W - 0.001)
	grounded = false
	if dy <= 0.0:
		# Every block top the feet pass on the way down, highest first, so a fast fall can't skip a thin platform.
		# A top is at a whole number; the block under it is the row below.
		for top in range(floori(pos.y + 0.0005), ceili(ny - 0.0005) - 1, -1):
			for cx in range(left, right + 1):
				var cell := level.at(cx, top - 1)
				if cell == PlatformerLevel.SOLID or cell == PlatformerLevel.ONE_WAY:
					pos.y = float(top)
					vel.y = 0.0
					grounded = true
					return
		pos.y = ny
	else:
		var head_row := floori(ny + BODY_H)
		for cx in range(left, right + 1):
			if level.is_solid(cx, head_row):
				pos.y = head_row - BODY_H - 0.0005
				vel.y = 0.0
				return
		pos.y = ny


func _overlaps(cell_rect: Rect2) -> bool:
	return cell_rect.intersects(Rect2(pos.x - HALF_W + 0.05, pos.y + 0.05, HALF_W * 2.0 - 0.1, BODY_H - 0.05))


func _touch_things() -> void:
	for cell: Vector2i in _coin_nodes.keys():
		if _overlaps(Rect2(cell.x + 0.15, cell.y + 0.05, 0.7, 0.8)):
			(_coin_nodes[cell] as Node3D).queue_free()
			_coin_nodes.erase(cell)
			coins += 1
			_play("coin")
	for cell in _spikes:
		if _overlaps(Rect2(cell.x + 0.2, cell.y, 0.6, 0.45)):
			_die("spikes")
			return
	if _goal.x >= 0 and _overlaps(Rect2(_goal.x + 0.2, _goal.y, 0.6, 1.8)):
		state = State.WON
		_state_time = 0.0
		_big.text = "Made it!\n%d / %d coins   %.1f s" % [coins, coins_total, time_played]
		return
	for walker in _walkers:
		if not walker["alive"]:
			continue
		var wpos: Vector2 = walker["pos"]
		if _overlaps(Rect2(wpos.x - 0.4, wpos.y, 0.8, 0.8)):
			# A stomp is coming down onto it: his feet were above its middle a moment ago.
			if vel.y <= 0.0 and _prev_y >= wpos.y + 0.4:
				walker["alive"] = false
				(walker["node"] as Node3D).scale = Vector3(1.2, 0.2, 1.2)
				vel.y = STOMP_SPEED
				_invulnerable = 0.25
				_air_fart = true
				_play("land")
			elif _invulnerable <= 0.0:
				_die("walker")
				return


## A green puff behind Pip that kills any walker inside its box.
func _release_cloud() -> void:
	var cx := pos.x - facing * 1.0
	var rect := Rect2(cx - CLOUD_WIDTH * 0.5, pos.y - 0.4, CLOUD_WIDTH, CLOUD_HEIGHT)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.8, 0.25, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var root := Node3D.new()
	for i in 5:
		var puff := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.55
		mesh.height = 1.1
		mesh.material = mat
		puff.mesh = mesh
		puff.position = Vector3(-facing * (0.1 + i * 0.28), 0.5 + (i % 2) * 0.35, 0.25 + (i % 3) * 0.1)
		root.add_child(puff)
	root.position = Vector3(pos.x, pos.y, 0.0)
	add_child(root)
	_clouds.append({"node": root, "rect": rect, "age": 0.0, "mat": mat, "from": pos.x})
	for walker in _walkers:
		if walker["alive"] and rect.has_point(Vector2(walker["pos"].x, walker["pos"].y + 0.4)):
			_kill_walker(walker)


func _kill_walker(walker: Dictionary) -> void:
	walker["alive"] = false
	var node := walker["node"] as Node3D
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ZERO, 0.3)
	tween.tween_callback(node.hide)


func _step_clouds(delta: float) -> void:
	for cloud in _clouds.duplicate():
		cloud["age"] += delta
		var node := cloud["node"] as Node3D
		var t: float = cloud["age"] / CLOUD_TIME
		if t >= 1.0:
			node.queue_free()
			_clouds.erase(cloud)
			continue
		node.scale = Vector3.ONE * (1.0 + t * 1.4)
		(cloud["mat"] as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - t)
		# Walkers that wander into the cloud while it hangs there die too.
		for walker in _walkers:
			if walker["alive"] and (cloud["rect"] as Rect2).has_point(Vector2(walker["pos"].x, walker["pos"].y + 0.4)):
				_kill_walker(walker)


func _die(why: String) -> void:
	if state != State.PLAYING:
		return
	death_reason = why
	state = State.DEAD
	_state_time = 0.0
	_big.text = "Oops!"
	_play("fall")


func _step_walkers(delta: float, active: bool) -> void:
	for walker in _walkers:
		var node := walker["node"] as Node3D
		if not walker["alive"]:
			continue
		if not active:
			continue
		var wpos: Vector2 = walker["pos"]
		var dir: float = walker["dir"]
		var nx := wpos.x + dir * WALKER_SPEED * delta
		var ahead := floori(nx + dir * 0.4)
		var row := floori(wpos.y + 0.1)
		var blocked := level.is_solid(ahead, row)
		var edge := not (level.is_solid(ahead, row - 1) or level.at(ahead, row - 1) == PlatformerLevel.ONE_WAY)
		if blocked or edge or absf(nx - float(walker["home"])) > WALKER_RANGE:
			walker["dir"] = -dir
		else:
			wpos.x = nx
			walker["pos"] = wpos
		node.position = Vector3(wpos.x, wpos.y, -0.05)


func _animate(delta: float) -> void:
	var gait := "idle"
	var pace := 1.0
	if state == State.PLAYING or state == State.WON:
		if not grounded:
			gait = "run"
			pace = 0.6
		elif absf(vel.x) > 0.6:
			gait = "run"
			pace = clampf(absf(vel.x) / RUN_SPEED, 0.5, 1.2)
	_live.step(Vector2(facing, 0.0), gait, pace, delta)
	_rig.position = Vector3(pos.x, pos.y, 0.15)
	_rig.scale = _rig.scale.lerp(Vector3.ONE, minf(delta * 12.0, 1.0))
	if _flag != null:
		_flag.rotation.y = sin(_state_time * 2.0) * 0.15
	for coin: Node3D in _coin_nodes.values():
		coin.rotation.y += delta * 3.0


func _place_camera(delta: float) -> void:
	var half_h := CAM_DISTANCE * tan(deg_to_rad(CAM_FOV * 0.5))
	var aspect := 16.0 / 9.0
	var size := get_viewport().get_visible_rect().size
	if size.y > 0.0:
		aspect = size.x / size.y
	var half_w := half_h * aspect
	var want := Vector2(pos.x + facing * CAM_LOOK_AHEAD * clampf(absf(vel.x) / RUN_SPEED, 0.0, 1.0), pos.y)
	_cam_pos = _cam_pos.lerp(want, minf(delta * 5.0, 1.0))
	var x := _cam_pos.x
	var y := _cam_pos.y + CAM_LIFT
	if level.width > half_w * 2.0:
		x = clampf(x, half_w, level.width - half_w)
	else:
		x = level.width * 0.5
	y = clampf(y, half_h - 0.8, maxf(level.height - half_h, half_h - 0.8))
	_camera.position = Vector3(x, y, CAM_DISTANCE)
	_camera.look_at(Vector3(x, y - 1.0, 0.0), Vector3.UP)
	_backdrop.position = Vector3(x * 0.5 + 20.0, y * 0.8, -60.0)


func _play(sound: String) -> void:
	var player := _sounds.get(sound) as AudioStreamPlayer
	if player:
		player.play()


# --- the bot ---------------------------------------------------------------------------------------------

## A simple runner that keeps going right and jumps before pits, walls, spikes and walkers. Enough to prove
## a level can be crossed; not a model of a good player.
func _bot(_delta: float) -> Dictionary:
	var ahead_x := floori(pos.x + 0.5)
	var wall_x := floori(pos.x + 0.9)
	var row := floori(pos.y + 0.1)
	var ground_ahead := level.is_solid(ahead_x, row - 1) or level.at(ahead_x, row - 1) == PlatformerLevel.ONE_WAY
	var wall_ahead := level.is_solid(wall_x, row)
	var spike_ahead := level.at(ahead_x, row) == PlatformerLevel.SPIKES or level.at(floori(pos.x + 0.6), row) == PlatformerLevel.SPIKES
	var walker_ahead := false
	for walker in _walkers:
		if walker["alive"] and walker["pos"].x - pos.x > 0.0 and walker["pos"].x - pos.x < 4.6 and absf(walker["pos"].y - pos.y) < 1.0:
			walker_ahead = true
	var jump := grounded and (not ground_ahead or wall_ahead or spike_ahead or walker_ahead)
	# In the air with nothing underneath, use the fart jump.
	var floor_below := false
	for k in 3:
		var cell := level.at(floori(pos.x), floori(pos.y) - k)
		if cell == PlatformerLevel.SOLID or cell == PlatformerLevel.ONE_WAY:
			floor_below = true
	var fart := not grounded and _air_fart and vel.y < -4.0 and not floor_below and pos.y < 1.2
	return {"dir": 1.0, "jump_pressed": jump, "jump_held": jump or (not grounded and vel.y > 0.0), "fart_pressed": fart}
