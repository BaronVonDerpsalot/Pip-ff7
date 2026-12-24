extends Node3D
## The mushroom-trip snake. Pip eats a mushroom, the camera pulls out and up, and he plays a real 3D game of snake
## with ice creams as the dots. WIN_SCORE ice creams win it; after that he can carry on for an encore, which has no
## end but a crash. Snake rules, with one kindness: at a wall or his own tail he teeters for a moment, and a turn in
## time saves him.
## The snake is made from what exists, with no Blender: Pip's live model (pip_live.glb) is the head, round segments
## in his colour are the body and a cream pom-pom ends the tail. The ground swims and shifts colour, for the trip.
## Started by the firefly in the mist (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: move_* steer; talk skips the intro, starts and plays again; ui_cancel leaves from the cards (held, it
## leaves at any time: MinigameLink).

const MODEL := preload("res://assets/pip/live3d/pip_live.glb")
const BODY_TEX := preload("res://assets/pip/live3d/pip_live_pip_base_belly.png")
const BROW_TEX := preload("res://assets/pip/live3d/pip_live_pip texture.png")
const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const EAT_SOUND := preload("res://assets/minigames/platformer/kenney/coin.ogg")
const TUNE := "res://assets/music/mushroom/mushroom_waltz.ogg"
const LEVELS := preload("res://scripts/pip_levels/pip_levels.gd")
const GULP_SOUND := preload("res://assets/audio/skim/plop.ogg")

## Ice creams that win the game.
const WIN_SCORE := 15
## Ice creams, encore and all, that the snail has special words for.
const GREAT_SCORE := 25
## Seconds he teeters at a wall or his tail before he crashes.
const TEETER := 0.3
const EASY_TEETER := 0.7
## Seconds he waits, open to a first turn, when a go starts.
const READY := 0.7
## Below this score, ice creams keep off the outermost cells.
const EASY_SCORE := 5
## The stick counts as pushed past STICK_ON, and must come back inside STICK_OFF, or lean clearly another way.
const STICK_ON := 0.6
const STICK_OFF := 0.35
## What each ice cream does to him: from these scores his colours run, the ground breathes, he goes to blocks, and to bigger
## blocks. All of it eases with `_high`, and drains away when he crashes.
const COLOURS_AT := 3
const BREATHES_AT := 5
const BLOCKS_AT := 9
const BIG_BLOCKS_AT := 11
const STAGE_WORDS := {COLOURS_AT: "His colours are running.", BREATHES_AT: "The floor is breathing.",
		BLOCKS_AT: "Pip has gone all corners.", BIG_BLOCKS_AT: "He's mostly blocks now."}
## The blocky Pips (pip_levels.gd), and how tall his model is in its own units.
const BLOCKS: Array[String] = ["X3", "X4"]
const MODEL_HEIGHT := 4.82
const INK := Color(0.15, 0.05, 0.2)
## The best score, kept in the save.
const BEST_FLAG := "mushroom_snake_best"
const DONE_FLAG := "mushroom_snake_done"

## Cells across and deep.
@export var grid := Vector2i(15, 13)
## Seconds per step at the start, the fastest it gets, and how much quicker each ice cream makes it.
@export var step_time := 0.22
@export var min_step_time := 0.12
@export var speed_up := 0.006
## Segments the snake starts with behind his head.
@export var start_length := 3
## Seconds of the intro (eat the mushroom, pull out and up). 0 skips it.
@export var intro_time := 2.4

const CELL := 1.0
const PIP_HEIGHT_IN_CELLS := 1.6
## Where the camera stands for the intro, and how high it looks.
const CLOSE_AT := Vector3(0, 2.4, 6.2)
const CLOSE_LOOK := 1.5

## Quietens the music of wherever he was (MinigameLink): the game has a tune of its own.
var own_music := true

var _rng := RandomNumberGenerator.new()
var _tune: AudioStreamPlayer
var _big_ones: Array[MeshInstance3D] = []
var _cells: Array[Vector2i] = []        # head first
var _prev: Array[Vector2i] = []         # where each segment was last step, for smooth motion
var _dir := Vector2i(1, 0)
var _queued: Array[Vector2i] = []
var _timer := 0.0
## intro, idle (the first card), playing, won, over, leaving
var _state := "intro"
var _wait_left := 0.0       # the pause before a go's first step
var _teetering := false
var _encore := false
var _pad := false           # whether the player last touched a pad: prompts follow
var _stick := Vector2i.ZERO # the way the stick last counted as pushed
var _stick_ready := false   # false until the stick has been at rest once
var _score := 0
var _best := 0
var _treat := Vector2i(-1, -1)
var _served := 0            # which ice cream is next

var _head: Node3D
var _head_scale := 1.0
var _head_pop := 0.0
var _intro_grow := 1.0      # how much bigger he stands in the intro
var _ice_pop := 0.0
var _intro_tween: Tween
var _intro_shroom: Node3D
var _head_anim: AnimationPlayer
var _segments: Array[MeshInstance3D] = []
var _pom: MeshInstance3D
var _ice: Node3D
var _camera: Camera3D
var _ground_mat: ShaderMaterial
var _env: Environment
var _label: Label
var _big: Label
var _hint: Label
var _note: Label              # a word at the top as he nears the end
var _note_left := 0.0
var _card: Panel              # the dark backing behind the words of a card
var _party: Array[Node3D] = []  # the ice creams that rain down on a win
var _seg_mesh: SphereMesh
var _seg_mat: ShaderMaterial
var _hull: ShaderMaterial
var _time := 0.0
var _high := 0.0              # how far gone he is: 0 sober, 1 at the win, a little over in an encore
var _swim := 0.0              # the ground's clock, which runs faster the higher he is
var _pip_mats: Array[ShaderMaterial] = []
var _pupils: Array[ShaderMaterial] = []
var _body_colour: Color
var _bodies: Array[MeshInstance3D] = []
var _worn := ""               # which of BLOCKS he is in, "" for himself
var _blocky := {}             # each of BLOCKS -> his meshes in it, in the order of _bodies; "" -> his own
var _quit := false
var _building := -1           # the task making them, while he's in his intro
var _cube: BoxMesh
var _pom_ball: SphereMesh
var _haze: ShaderMaterial


func _ready() -> void:
	_rng.randomize()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()
	_build_world()
	_build_ui()
	_reset()
	if intro_time > 0.0:
		_intro()
	else:
		_end_intro()


func _build_world() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.35, 0.2, 0.45)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	# The snake and the mushrooms light themselves; this is for the ice creams.
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.86, 0.8, 0.92)
	_env.ambient_light_energy = 0.8
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 28.0, 0.0)
	add_child(sun)

	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)

	# The board: a swimming, hue-cycling meadow, with a low hedge of mushrooms for walls.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(grid.x + 46, grid.y + 40) * CELL
	plane.subdivide_width = 110
	plane.subdivide_depth = 100
	ground.mesh = plane
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = _trip_shader()
	_ground_mat.set_shader_parameter("grid", Vector2(grid))
	ground.material_override = _ground_mat
	add_child(ground)

	for x in range(-1, grid.x + 1):
		_wall_mushroom(Vector2i(x, -1))
		_wall_mushroom(Vector2i(x, grid.y))
	for y in range(0, grid.y):
		_wall_mushroom(Vector2i(-1, y))
		_wall_mushroom(Vector2i(grid.x, y))

	_giants()
	_spores()

	_hull = ShaderMaterial.new()
	_hull.shader = HULL

	# Head: Pip himself, dressed as in game (toon fill, hull lines), walking on the spot.
	_head = MODEL.instantiate() as Node3D
	add_child(_head)
	var s := PIP_HEIGHT_IN_CELLS * CELL / MODEL_HEIGHT
	_head_scale = s
	_hull.set_shader_parameter("thickness", 0.035 / s)
	_dress_pip(_head)
	_head_anim = _head.get_node("AnimationPlayer") as AnimationPlayer
	PipFace.wake(_head)
	_head_anim.get_animation("pip_walk").loop_mode = Animation.LOOP_LINEAR
	_head_anim.get_animation("pip_idle").loop_mode = Animation.LOOP_LINEAR

	# Body: round segments in Pip's own orange, sampled from his texture so it matches.
	_seg_mesh = SphereMesh.new()
	_seg_mesh.radius = 0.46 * CELL
	_seg_mesh.height = 0.84 * CELL
	_body_colour = _pip_colour()
	_seg_mat = _toon(_body_colour)
	var seg_hull := ShaderMaterial.new()
	seg_hull.shader = HULL
	seg_hull.set_shader_parameter("thickness", 0.035)
	_seg_mat.next_pass = seg_hull

	_pom = MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.26 * CELL
	pm.height = 0.52 * CELL
	_pom.mesh = pm
	_pom_ball = pm
	_cube = BoxMesh.new()
	_cube.size = Vector3.ONE * 0.74 * CELL
	var pom_mat := _toon(Color(1.0, 0.95, 0.85))
	pom_mat.next_pass = seg_hull
	_pom.material_override = pom_mat
	add_child(_pom)

	_ice = _ice_cream()
	add_child(_ice)
	_make_blocky()


## His blocky selves, made on another thread while he eats his mushroom: they take a second or two.
func _make_blocky() -> void:
	for mi: MeshInstance3D in _head.find_children("*", "MeshInstance3D", true, false):
		_bodies.append(mi)
	_blocky[""] = _bodies.map(func(mi: MeshInstance3D) -> Mesh: return mi.mesh)
	var parts: Array = _blocky[""].map(func(m: Mesh) -> Array: return LEVELS.arrays_of(m))
	_building = WorkerThreadPool.add_task(func() -> void:
		for level in BLOCKS:
			var made := []
			for surfaces: Array in parts:
				made.append(surfaces.map(func(a: Array) -> Array: return [] if _quit else LEVELS.shape(a, level, MODEL_HEIGHT)))
			if not _quit:
				_keep_blocky.call_deferred(level, made))


func _keep_blocky(level: String, made: Array) -> void:
	_blocky[level] = range(made.size()).map(func(i: int) -> Mesh: return LEVELS.joined(_blocky[""][i], made[i]))


func _exit_tree() -> void:
	_quit = true
	if _building >= 0:
		WorkerThreadPool.wait_for_task_completion(_building)
		_building = -1


## Puts him in blocks, or back in himself (""), with everything behind him to match.
func _wear(level: String) -> void:
	if level == _worn or not _blocky.has(level):
		return
	_worn = level
	for i in _bodies.size():
		_bodies[i].mesh = _blocky[level][i]
	for mat in _pip_mats:   # blocks need no line round them, and it would cover them
		mat.next_pass = _hull if level == "" else null
	for seg in _segments:
		seg.mesh = _seg_mesh if level == "" else _cube
	_pom.mesh = _pom_ball if level == "" else _cube
	_head_pop = 1.0
	_sprinkles(_head.position)


func _build_ui() -> void:
	var under := CanvasLayer.new()   # over the picture, under the words
	under.layer = 0
	add_child(under)
	var haze := ColorRect.new()
	haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haze = ShaderMaterial.new()
	_haze.shader = _haze_shader()
	haze.material = _haze
	under.add_child(haze)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(44, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_note = _make_label(52, 14)
	_note.position = Vector2(0, 100)
	_note.size = Vector2(1920, 80)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_note)
	_card = Panel.new()
	_card.position = Vector2(400, 330)
	_card.size = Vector2(1120, 460)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(INK, 0.8)
	back.set_corner_radius_all(36)
	_card.add_theme_stylebox_override("panel", back)
	layer.add_child(_card)
	_big = _make_label(68, 18)
	_big.size = Vector2(1920, 100)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_hint = _make_label(40, 14)
	_hint.position = Vector2(0, 495)
	_hint.size = Vector2(1920, 260)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_hint)


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	return l


func _reset() -> void:
	_clear_party()
	_cells.clear()
	var start := Vector2i(grid.x / 2 - 2, grid.y / 2)
	for i in start_length + 1:
		_cells.append(start - Vector2i(i, 0))
	_prev = _cells.duplicate()
	_dir = Vector2i(1, 0)
	_queued.clear()
	_score = 0
	_timer = 0.0
	_teetering = false
	_encore = false
	_head.rotation = Vector3(0, atan2(1.0, 0.0), 0)
	for seg in _segments:
		seg.queue_free()
	_segments.clear()
	for i in _cells.size() - 1:
		_add_segment()
	_place_treat()
	_refresh()
	_place_snake(1.0)


func _intro() -> void:
	# Pip stands big in the middle, a mushroom pops up, he gulps it and the camera pulls out and up.
	var mid := _world(Vector2i(grid.x / 2, grid.y / 2))
	_camera.position = mid + CLOSE_AT
	_camera.look_at(mid + Vector3(0, CLOSE_LOOK, 0))
	_head.position = mid
	_head.rotation.y = 0.0
	_intro_grow = 2.2
	_pom.visible = false
	_ice.visible = false
	for seg in _segments:
		seg.visible = false
	var shroom := _mushroom()
	shroom.position = mid + Vector3(0.0, 0.0, 1.1)
	shroom.scale = Vector3.ONE * 0.01
	add_child(shroom)
	_intro_shroom = shroom
	_big.text = "Pip found a funny mushroom..."
	var t := create_tween()
	_intro_tween = t
	t.tween_property(shroom, "scale", Vector3.ONE * 1.4, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(shroom, "position", mid + Vector3(0, 0.9, 0.3), 0.25)
	t.parallel().tween_property(shroom, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(func() -> void:
		shroom.queue_free()
		_play(GULP_SOUND)
		if _tune == null:
			_play_tune()
		Feel.rumble(&"hit")
		_big.text = "...whoa.")
	t.tween_property(self, "_intro_grow", 1.0, intro_time * 0.4)
	t.parallel().tween_method(_camera_to_game, 0.0, 1.0, intro_time * 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_end_intro)


## The board as it stands when play can start, and the first card. Also where skipping the intro lands.
func _end_intro() -> void:
	if _intro_tween:
		_intro_tween.kill()
	if is_instance_valid(_intro_shroom):
		_intro_shroom.queue_free()
	_intro_grow = 1.0
	if _tune == null:
		_play_tune()
	_camera_to_game(1.0)
	_pom.visible = true
	_ice.visible = true
	for seg in _segments:
		seg.visible = true
	_head.rotation.y = atan2(float(_dir.x), float(_dir.y))
	_place_snake(1.0)
	_state = "idle"
	_refresh()


## Moves the camera between the close-up (0) and the game's high three-quarter view (1).
func _camera_to_game(k: float) -> void:
	var mid := _world(Vector2i(grid.x / 2, grid.y / 2))
	var close_at := mid + CLOSE_AT
	var far_at := mid + Vector3(0, grid.y * 1.2, grid.y * 0.6)
	_camera.position = close_at.lerp(far_at, k)
	_camera.look_at(mid + Vector3(0, CLOSE_LOOK * (1.0 - k), 0.35 * k))


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	# The stick is read in _process: it sends an event for every wobble, and each would count as another turn.
	if event.is_echo() or event is InputEventJoypadMotion or ScreenChanger.busy:
		return
	if event.is_action_pressed("talk"):
		match _state:
			"intro":
				_end_intro()
			"idle":
				_go()
			"over":
				_reset()
				_go()
			"won":
				if _free_cells(0).is_empty():
					_reset()
					_go()
				else:
					_start_encore()
		return
	if event.is_action_pressed("ui_cancel") and _state in ["idle", "won", "over"] and MinigameLink.active():
		_state = "leaving"
		MinigameLink.leave()
		return
	if event.is_action_pressed("move_left"):
		_steer(Vector2i(-1, 0))
	elif event.is_action_pressed("move_right"):
		_steer(Vector2i(1, 0))
	elif event.is_action_pressed("move_up"):
		_steer(Vector2i(0, -1))
	elif event.is_action_pressed("move_down"):
		_steer(Vector2i(0, 1))


## One push of the stick is one turn, and so is rolling it from one way to another. A lean near a diagonal keeps
## the way it had.
func _read_stick() -> void:
	var v := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", 0.0)
	if v.length() < STICK_OFF:
		_stick_ready = true
		_stick = Vector2i.ZERO
		return
	if not _stick_ready or v.length() < STICK_ON:
		return
	var across := absf(v.x) > absf(v.y)
	if _stick != Vector2i.ZERO and minf(absf(v.x), absf(v.y)) > 0.75 * maxf(absf(v.x), absf(v.y)):
		return
	var way := Vector2i(int(signf(v.x)), 0) if across else Vector2i(0, int(signf(v.y)))
	if way != _stick:
		_stick = way
		_steer(way)


## Queues up to two turns, so a quick left-then-up doesn't get lost between steps; he never turns back on himself.
func _steer(want: Vector2i) -> void:
	if _state != "playing" or ScreenChanger.busy:
		return
	var last := _queued[-1] if not _queued.is_empty() else _dir
	if want != last and want != -last and _queued.size() < 2:
		_queued.append(want)


func _go() -> void:
	_state = "playing"
	_wait_left = READY
	_refresh()


## Carries on after the win from where he stands.
func _start_encore() -> void:
	_encore = true
	_clear_party()
	_place_treat()
	_go()


func _clear_party() -> void:
	for ice in _party:
		ice.queue_free()
	_party.clear()


func _process(delta: float) -> void:
	_time += delta
	_note_left = maxf(0.0, _note_left - delta) if _state == "playing" else 0.0
	_note.modulate.a = minf(1.0, _note_left * 3.0)
	_read_stick()
	_trip(delta)
	if _tune != null:
		var pace := 0.72 if _state == "over" else 1.0 + 0.012 * minf(_score, WIN_SCORE)
		_tune.pitch_scale = move_toward(_tune.pitch_scale, pace, delta * 0.45)
	for i in _big_ones.size():
		var breath := sin(_time * 1.6 + i * 1.3)
		var size: float = _big_ones[i].get_meta(&"size")
		_big_ones[i].scale = Vector3(1.0 + 0.06 * breath, 1.0 - 0.07 * breath, 1.0 + 0.06 * breath) * size
	_ice_pop = maxf(0.0, _ice_pop - delta * 6.0)
	# It spins, leaning back from the camera high above, which would otherwise only see its cherry.
	_ice.basis = Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.UP, _time * 2.0)
	_ice.position.y = 0.08 + sin(_time * 4.0) * 0.08
	_ice.scale = Vector3.ONE * (1.75 + 0.5 * sin(_ice_pop * PI))
	_head_pop = maxf(0.0, _head_pop - delta * 6.0)
	var stretch := 0.13 * _high * sin(_swim * 3.4)   # he goes in and out like a bagpipe
	_head.scale = Vector3(1.0 - stretch, 1.0 + stretch, 1.0 - stretch) * _head_scale * _intro_grow * (1.0 if _worn == "" else 1.25) * (1.0 + 0.3 * sin(_head_pop * PI))
	var walking := _state == "playing" and _wait_left <= 0.0 and not _teetering
	_head_anim.play("pip_walk" if walking else "pip_idle")
	_head_anim.speed_scale = 1.4 * PipLoops.beat("pip_walk") if walking else 1.0
	for ice in _party:
		ice.position.y = maxf(0.05, ice.position.y - delta * 7.0)
		ice.rotation.y += delta * 3.0
	if _state == "intro":
		return
	if _state == "playing":
		_wait_left = maxf(0.0, _wait_left - delta)
		if _wait_left <= 0.0:
			_advance(delta)
	var turn := atan2(float(_dir.x), float(_dir.y))
	_head.rotation.y = rotate_toward(_head.rotation.y, turn if _state != "won" else _head.rotation.y + 1.0, 21.0 * delta if _state != "won" else 6.0 * delta)
	_place_snake(_timer / _step_seconds() if _state == "playing" else 1.0)
	_head.rotation.z = sin(_time * 45.0) * 0.15 if _teetering else _head.rotation.z


## Everything that comes of the ice creams he has had, eased, so one bite is a step further and a crash is a slow way down.
func _trip(delta: float) -> void:
	var want := minf(_score / float(WIN_SCORE), 1.25) if _state != "over" else 0.0
	_high = move_toward(_high, want, delta * (0.35 if want > _high else 0.8))
	var calm := 0.5 if GameSettings.reduce_flashing else 1.0
	_swim += delta * (1.0 + 1.6 * _high * calm)
	_ground_mat.set_shader_parameter("trip", (0.3 + 0.7 * minf(_high, 1.0)) * calm)
	_ground_mat.set_shader_parameter("swim", _swim)
	_haze.set_shader_parameter("high", _high * calm)
	_haze.set_shader_parameter("swim", _swim)
	_env.background_color = Color.from_hsv(fmod(0.75 + _swim * 0.03, 1.0), 0.55 + 0.2 * minf(_high, 1.0), 0.35)
	var runs := smoothstep((COLOURS_AT - 1.0) / WIN_SCORE, (COLOURS_AT + 3.0) / WIN_SCORE, _high)
	for mat in _pip_mats:
		mat.set_shader_parameter("hue_turn", fmod(_swim * 0.16, 1.0) * runs)
		mat.set_shader_parameter("tex_sat", 1.0 + 0.9 * runs)
	for i in _segments.size():
		var rainbow := Color.from_hsv(fposmod(_swim * 0.16 - i * 0.085, 1.0), 0.62, 1.0)
		(_segments[i].material_override as ShaderMaterial).set_shader_parameter("base_colour", _body_colour.lerp(rainbow, runs))
	var gone := smoothstep((BLOCKS_AT - 2.0) / WIN_SCORE, 1.0, _high)
	for mat in _pupils:
		mat.set_shader_parameter("base_colour", (mat.get_meta(&"own") as Color).lerp(Color.from_hsv(fposmod(-_swim * 0.3, 1.0), 0.8, 0.75), gone))
	if _state in ["playing", "won"]:
		_wear(BLOCKS[1] if _score >= BIG_BLOCKS_AT and _blocky.has(BLOCKS[1]) else (BLOCKS[0] if _score >= BLOCKS_AT and _blocky.has(BLOCKS[0]) else ""))
	elif _high < 0.45:
		_wear("")
	if _state not in ["intro", "leaving"]:   # the whole meadow leans, never far enough to spoil his steering
		_camera.rotation.z = 0.055 * minf(_high, 1.0) * calm * sin(_swim * 0.7)


func _step_seconds() -> float:
	return maxf(min_step_time, step_time - _score * speed_up)


func _advance(delta: float) -> void:
	_timer += delta
	if _teetering:
		if _queued.is_empty():
			if _timer < (EASY_TEETER if MinigameAssist.easy() else TEETER):
				return
		_timer = _step_seconds()
	if _timer >= _step_seconds():
		# One step a frame at most: after a hitch he carries on, instead of jumping ahead.
		_timer = minf(_timer - _step_seconds(), _step_seconds() * 0.5)
		_step()


func _step() -> void:
	if not _queued.is_empty():
		_dir = _queued.pop_front()
	var next := _cells[0] + _dir
	var grows := next == _treat
	var body := _cells.slice(0, _cells.size() - (0 if grows else 1))
	if next.x < 0 or next.y < 0 or next.x >= grid.x or next.y >= grid.y or body.has(next):
		_prev = _cells.duplicate()  # he stands still
		_timer = 0.0
		if _teetering:
			_crash()
		else:
			_teetering = true
		return
	_teetering = false
	_head.rotation.z = 0.0
	_prev = _cells.duplicate()
	_cells.push_front(next)
	if not grows:
		_cells.pop_back()
		return
	_prev.append(_prev[-1])  # the new tail grows out of the old one
	_eat()


func _eat() -> void:
	_score += 1
	_keep_best()
	_add_segment()
	_head_pop = 1.0
	_sprinkles(_world(_cells[0]))
	# A little higher each time, up to an octave at the win.
	_play(EAT_SOUND, pow(2.0, minf(_score, WIN_SCORE) / WIN_SCORE) * 0.8)
	Feel.vibrate(0.4, 0.2, 0.08)
	if _score == WIN_SCORE and not _encore:
		_win()
	elif not _place_treat():
		_win()  # not a free cell left: nobody can do better
	else:
		_refresh()
		HudPop.pop(_label)
		var word: String = "" if _encore else STAGE_WORDS.get(_score, HudPop.milestone(_score, WIN_SCORE))
		if word != "":
			_note.text = word
			_note_left = 1.4 if not STAGE_WORDS.has(_score) else 2.2
			HudPop.pop(_note, 1.3)


func _win() -> void:
	MinigameLink.went_by(_score, WIN_SCORE, GREAT_SCORE)
	GameState.set_flag(DONE_FLAG)
	_prev = _cells.duplicate()
	_treat = Vector2i(-1, -1)
	_ice.visible = false
	_state = "won"
	Feel.rumble(&"heavy")
	WinFlourish.throw(self)
	var free := _free_cells(0)
	free.shuffle()
	for c: Vector2i in free.slice(0, 24):
		var ice := _ice_cream()
		add_child(ice)
		ice.scale = Vector3.ONE * 1.4
		ice.position = _world(c) + Vector3(0, _rng.randf_range(5.0, 14.0), 0)
		_party.append(ice)
	_refresh()


func _crash() -> void:
	MinigameLink.went_by(_score, WIN_SCORE, GREAT_SCORE)
	_state = "over"
	_teetering = false
	_play(PipSounds.fart_stream(), 0.8)
	Feel.rumble(&"hit")
	Feel.shake(0.3)
	_refresh()
	var t := create_tween()
	t.tween_property(_head, "rotation:z", 0.5, 0.15)
	t.tween_property(_head, "rotation:z", -0.5, 0.15)
	t.tween_property(_head, "rotation:z", 0.0, 0.1)


func _keep_best() -> void:
	if _score > _best:
		_best = _score
		GameState.set_flag(BEST_FLAG, _best)


func _play(stream: AudioStream, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _place_snake(k: float) -> void:
	var points: Array[Vector3] = []
	for i in _cells.size():
		var from := _world(_prev[mini(i, _prev.size() - 1)])
		points.append(from.lerp(_world(_cells[i]), clampf(k, 0.0, 1.0)))
	_head.position = points[0]
	for i in _segments.size():
		var p := points[i + 1]
		var wobble := sin(_time * 8.0 - i * 0.8) * (0.06 if _state != "won" else 0.3)
		wobble = maxf(wobble, -0.06)
		_segments[i].position = p + Vector3(0, 0.33 + wobble, 0)
		var shrink := 1.0 - 0.3 * float(i) / maxf(1.0, _segments.size())
		_segments[i].scale = Vector3.ONE * shrink * (1.0 + 0.1 * _high * sin(_swim * 5.0 - i * 0.9))
		_segments[i].rotation.y = 0.0 if _worn == "" else 0.35 * sin(_swim * 2.0 - i * 0.6)
	var tail := points[-1]
	_pom.scale = Vector3.ONE * (1.0 if _worn == "" else 0.6)
	var before := points[-2] if points.size() > 1 else tail + Vector3(1, 0, 0)
	_pom.position = tail + (tail - before).normalized() * 0.45 * CELL + Vector3(0, 0.3, 0)


func _add_segment() -> void:
	var seg := MeshInstance3D.new()
	seg.mesh = _seg_mesh if _worn == "" else _cube
	seg.material_override = _seg_mat.duplicate()   # each has a colour of its own once they run
	add_child(seg)
	_segments.append(seg)


## Puts the next ice cream on a free cell. False if there isn't one.
func _place_treat() -> bool:
	var free := _free_cells(1 if _score < EASY_SCORE else 0)
	if free.is_empty():
		return false
	_treat = free[_rng.randi() % free.size()]
	var at := _world(_treat)
	_served += 1
	(_ice as MeshInstance3D).mesh = KitForms.ice_cream_mesh(_served, _served * 2)
	_ice.position = Vector3(at.x, 0.0, at.z)
	_ice.visible = true
	_ice_pop = 1.0
	return true


## The cells he isn't on, leaving out `margin` rows round the edge.
func _free_cells(margin: int) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for y in range(margin, grid.y - margin):
		for x in range(margin, grid.x - margin):
			if not _cells.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	return free


# --- Words ---

func _refresh() -> void:
	_label.text = "Ice creams: %d%s" % [_score, "" if _encore else " / %d" % WIN_SCORE]
	if _best > 0:
		_label.text += "     Best: %d" % _best
	_label.visible = _state != "intro"
	_card.visible = _state in ["idle", "won", "over"]
	_big.position.y = 370.0 if _card.visible else 860.0  # the intro's words go under Pip
	var again := "\n%s: %%s" % _talk_name()
	if MinigameLink.active():
		again += "     %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc")
	match _state:
		"idle":
			_big.text = "Ice creams! Everywhere!"
			_hint.text = "Eat %d of them. Each one makes Pip longer and faster.\nMind the mushrooms, and his own tail.\n\nSteer with %s     %s: start" % [
				WIN_SCORE, "the stick or D-pad" if _pad else "the arrow keys", _talk_name()]
		"won":
			_big.text = "Best mushroom ever!" if not _encore else "Not one more would fit!"
			_hint.text = "%s, and still hungry.\n" % _ice_creams(_score) + again % "keep eating" if not _encore \
				else "%s.\n" % _ice_creams(_score) + again % "start again"
		"over":
			_big.text = "Pip sobers up."
			_hint.text = "%s.\n" % _ice_creams(_score) + again % "try again"
		"intro":
			_hint.text = ""
		_:
			_big.text = ""
			_hint.text = ""


## The button or key for talk, as the player has it set. Space is the easiest of the keys to find.
func _talk_name() -> String:
	var names := GameSettings.binding_name(&"talk", _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _ice_creams(n: int) -> String:
	return "1 ice cream" if n == 1 else "%d ice creams" % n


func _world(c: Vector2i) -> Vector3:
	return Vector3((c.x - (grid.x - 1) * 0.5) * CELL, 0.0, (c.y - (grid.y - 1) * 0.5) * CELL)


## The next ice cream along: five kinds in five flavours, so no two in a row are alike.
func _ice_cream() -> Node3D:
	_served += 1
	var ice := MeshInstance3D.new()
	ice.mesh = KitForms.ice_cream_mesh(_served, _served * 2)
	return ice


func _mushroom() -> Node3D:
	var root := Node3D.new()
	var stalk := MeshInstance3D.new()
	var st := CylinderMesh.new()
	st.top_radius = 0.09
	st.bottom_radius = 0.12
	st.height = 0.3
	stalk.mesh = st
	stalk.position.y = 0.15
	stalk.material_override = _toon(Color(0.97, 0.93, 0.85))
	root.add_child(stalk)
	var cap := MeshInstance3D.new()
	var cp := SphereMesh.new()
	cp.radius = 0.24
	cp.height = 0.24
	cp.is_hemisphere = true
	cap.mesh = cp
	cap.position.y = 0.28
	cap.material_override = _toon(Color(0.88, 0.18, 0.15))
	root.add_child(cap)
	for i in 4:
		var dot := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 0.04
		dm.height = 0.08
		dot.mesh = dm
		var a := i * TAU / 4.0 + 0.4
		dot.position = Vector3(cos(a) * 0.15, 0.4, sin(a) * 0.15)
		dot.material_override = _toon(Color.WHITE)
		root.add_child(dot)
	return root


func _wall_mushroom(c: Vector2i) -> void:
	var m := _mushroom()
	m.position = _world(c)
	m.scale = Vector3.ONE * _rng.randf_range(1.2, 1.9)
	m.rotation.y = _rng.randf() * TAU
	add_child(m)


## Mushrooms as big as houses all round the board, breathing in and out.
func _giants() -> void:
	var caps := [Color(0.93, 0.25, 0.3), Color(0.98, 0.62, 0.2), Color(0.55, 0.42, 0.9), Color(0.25, 0.72, 0.72), Color(0.95, 0.45, 0.75)]
	for i in 26:
		var a := TAU * i / 26.0
		var out := Vector2(cos(a), sin(a)) * Vector2(grid.x * 0.5 + 5.0, grid.y * 0.5 + 4.5) * _rng.randf_range(1.0, 1.35)
		if out.y > grid.y * 0.5 + 1.0:
			continue   # none between the board and the camera
		var root := Node3D.new()
		KitForms.tube(root, 0.34, 0.24, 1.3, KitForms.paint(Color(1.0, 0.95, 0.84), 0.03))
		var cap := SphereMesh.new()
		cap.radius = 0.95
		cap.height = 1.0
		cap.is_hemisphere = true
		KitForms.add(root, cap, KitForms.paint(caps[i % caps.size()], 0.03), Vector3(0.0, 1.1, 0.0))
		for k in 7:
			var b := k * 2.4
			var up := 0.3 + 0.09 * k
			KitForms.ball(root, 0.13, KitForms.paint(Color(1.0, 0.98, 0.92), 0.0),
					Vector3(cos(b) * sqrt(1.0 - up * up) * 0.95, 1.1 + up, sin(b) * sqrt(1.0 - up * up) * 0.95))
		var giant := MeshInstance3D.new()
		giant.mesh = KitForms.baked(root)
		giant.position = Vector3(out.x, -0.2, out.y)
		giant.rotation.y = a
		giant.set_meta(&"size", _rng.randf_range(1.6, 3.4))
		add_child(giant)
		_big_ones.append(giant)


## Lights drifting up off the ground, in every colour.
func _spores() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(grid.x * 0.5 + 6.0, 0.2, grid.y * 0.5 + 5.0)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.8
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = 0.07
	dot.height = 0.14
	dot.radial_segments = 8
	dot.rings = 4
	dot.material = _spark_paint()
	p.mesh = dot
	p.color_initial_ramp = _rainbow()
	add_child(p)


func _spark_paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	return mat


func _rainbow() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.6, 0.75), Color(1.0, 0.92, 0.5), Color(0.6, 1.0, 0.7), Color(0.6, 0.85, 1.0), Color(0.85, 0.65, 1.0)])
	return g


## Sprinkles thrown up where an ice cream was.
func _sprinkles(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 26
	p.lifetime = 0.8
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 55.0
	p.gravity = Vector3(0.0, -13.0, 0.0)
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 7.0
	p.angular_velocity_max = 600.0
	p.particle_flag_rotate_y = true
	var bit := CapsuleMesh.new()
	bit.radius = 0.045
	bit.height = 0.24
	bit.radial_segments = 6
	bit.rings = 2
	bit.material = _spark_paint()
	p.mesh = bit
	p.color_initial_ramp = _rainbow()
	p.position = at + Vector3(0.0, 0.5, 0.0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Its own tune (tools/music/mushroom_waltz.py), a touch quicker and higher with every ice cream; it winds down when he crashes.
func _play_tune() -> void:
	_tune = AudioStreamPlayer.new()
	var waltz := load(TUNE) as AudioStreamOggVorbis
	waltz.loop = true
	_tune.stream = waltz
	_tune.bus = GameSettings.bus("Music")
	_tune.volume_db = -5.0
	add_child(_tune)
	_tune.play()


func _toon(colour: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("use_texture", false)
	mat.set_shader_parameter("base_colour", colour)
	return mat


## Pip's base colour: the median of his body texture by brightness, which skips the unused dark corners of the
## UV layout and the lighter belly oval.
func _pip_colour() -> Color:
	var img := BODY_TEX.get_image()
	if img.is_compressed():
		img.decompress()
	var picks: Array[Color] = []
	for y in range(0, img.get_height(), 16):
		for x in range(0, img.get_width(), 16):
			var c := img.get_pixel(x, y)
			if c.get_luminance() > 0.2:
				picks.append(c)
	picks.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return picks[picks.size() / 2] if not picks.is_empty() else Color(0.95, 0.6, 0.45)


## Pip's toon fill and hull lines, as PipLive3D dresses him (eyes flat, brows their own texture).
func _dress_pip(node: Node) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat_name := src.resource_name if src else ""
			var mat := ShaderMaterial.new()
			mat.shader = TOON
			if mat_name.begins_with("pip_eye"):
				mat.set_shader_parameter("use_texture", false)
				mat.set_shader_parameter("flat_tone", true)
				var own := (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
				mat.set_shader_parameter("base_colour", own)
				if own.get_luminance() < 0.3:
					mat.set_meta(&"own", own)
					_pupils.append(mat)
			elif mat_name == "pip_brow":
				mat.set_shader_parameter("base_tex", BROW_TEX)
			else:
				mat.set_shader_parameter("base_tex", BODY_TEX)
				mat.next_pass = _hull
				_pip_mats.append(mat)
			mi.set_surface_override_material(i, mat)


func _trip_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform vec2 grid = vec2(15.0, 13.0);
uniform float trip = 0.3;
uniform float swim = 0.0;
varying vec3 wpos;
vec3 hsv(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float inside = step(abs(w.x), grid.x * 0.5) * step(abs(w.z), grid.y * 0.5);
	VERTEX.y += (1.0 - inside) * sin(w.x * 1.3 + swim * 1.5) * sin(w.z * 1.1 + swim) * 0.25 * trip;
	wpos = w;
}
void fragment() {
	vec2 p = wpos.xz;
	float swirl = sin(length(p) * 1.4 - swim * 1.8 + atan(p.y, p.x) * 3.0);
	vec2 cell = floor(p + grid * 0.5);
	float check = mod(cell.x + cell.y, 2.0);
	vec3 meadow = mix(vec3(0.42, 0.66, 0.3), vec3(0.36, 0.6, 0.27), check);
	vec3 rainbow = hsv(fract(swim * 0.05 + length(p) * 0.04 + swirl * 0.05), 0.7, 0.9);
	vec3 col = mix(meadow, rainbow, trip * (0.5 + 0.2 * swirl));
	bool inside = abs(p.x) < grid.x * 0.5 && abs(p.y) < grid.y * 0.5;
	col *= inside ? 1.0 : 0.55;
	// The colours are picked as they should look on screen, and Forward+ expects linear ones.
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2));
}
"""
	return sh


## The picture itself going: it wavers, its colours come apart and turn in rings from the edges in. Least in the middle, where
## he has to see where he's going.
func _haze_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float high = 0.0;
uniform float swim = 0.0;
vec3 turn(vec3 c, float a) {
	vec3 k = vec3(0.57735);
	return c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));
}
void fragment() {
	vec2 c = (SCREEN_UV - 0.5) * vec2(1.6, 1.0);
	float r = length(c);
	float edge = smoothstep(0.18, 0.85, r);
	float much = high * (0.25 + 1.6 * edge);
	vec2 uv = SCREEN_UV + vec2(sin(SCREEN_UV.y * 13.0 + swim * 1.7), cos(SCREEN_UV.x * 11.0 + swim * 1.3)) * 0.0055 * much;
	uv = 0.5 + (uv - 0.5) * (1.0 - 0.025 * high * (0.6 + 0.4 * sin(swim * 1.1)));
	vec2 apart = (SCREEN_UV - 0.5) * 0.016 * much;
	vec3 col = vec3(texture(screen, uv + apart).r, texture(screen, uv).g, texture(screen, uv - apart).b);
	col = turn(col, high * edge * 1.9 * sin(r * 10.0 - swim * 1.6));
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(max(mix(vec3(grey), col, 1.0 + 0.3 * high), vec3(0.0)), 1.0);
}
"""
	return sh
