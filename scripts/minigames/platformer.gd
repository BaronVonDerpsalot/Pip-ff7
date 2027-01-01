extends Node3D
## Pip's platformer (THE-174, THE-261): a side-view platformer. Pip picks a level, then runs and jumps through it,
## collecting coins, stomping walkers, dodging spikes and reaching the flag. The levels are JSON files
## (data/platformer/levels/, format in platformer_level.gd). A tumble puts him back at the last checkpoint flag
## with his coins kept. The world is real 3D (CC0 Kenney blocks, a perspective camera that follows on X and Y) but
## everything plays on one plane, so the controller is plain grid maths: the level is a grid, so a rectangle
## against cells never snags on seams the way a physics body does.
## Pip is his live model (PipLive3D) hung in the scene as a flat sprite; there are no jump or land clips on his
## rig (that is rig work and needs the user's yes), so he runs in the air and squashes and stretches instead.
## Started by the beetle in the courtyard (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: move_left/move_right run; talk jumps (hold it for a higher jump) and answers the cards; fart lets out a
## green cloud behind him that kills walkers it reaches (it costs gas from a GasMeter that refills, so it can't be
## spammed) and, in the air, is also one extra jump; a tap of ui_cancel opens the level list, and leaves from there
## (held, it leaves at any time: MinigameLink). No new input action: a dedicated jump action wants the editor.
## The movement numbers are copied in tools/platformer/check_levels.cpp, which proves every level can be finished:
## change them in both and run it.

## Turns Kenney's flag, which flies along Z, side on to the camera.
const FLAG_OUT := PI * 0.5
const LEVEL_DIR := "res://data/platformer/levels/"
const KENNEY := "res://assets/minigames/platformer/kenney/"
const ICE_CREAM := "res://assets/creatures/props/ice_cream_tub.glb"

## Which level to play.
@export_file("*.json") var level_path := "res://data/platformer/levels/level_01.json"
## Show the level list first. Probes and the autopilot skip it.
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
## Who the walkers are: creatures from the game's own kit (Meshy models), all of them in the Windows build. The blob comes
## twice as often. `new` is the model made for the game that stands in for it (NewModels), with its own gait. The box Pip bumps into is the same for all, so any can stand for any.
const WALKERS: Array[Dictionary] = [
	{"creature": "murk_blob", "height": 0.98, "light": 1.35, "gait": &"ooze", "new": "foe_burr", "new_gait": &"waddle"},
	{"creature": "goose", "height": 1.15, "light": 1.0, "gait": &"waddle", "new": "foe_crab", "new_gait": &"scuttle"},
	{"creature": "murk_blob", "height": 0.82, "light": 1.35, "gait": &"ooze", "new": "foe_puff", "new_gait": &"ooze"},
	{"creature": "snail", "height": 0.95, "light": 1.1, "gait": &"glide"},
]
## How far round from facing the camera a walker turns, so its face still shows.
const WALKER_TURN := 1.05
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

## Seconds a tumble takes before he's back at the checkpoint, and how soon talk can hurry it.
const TUMBLE := 0.9
const TUMBLE_MIN := 0.3
## Seconds he can't be hurt by a walker once he's back.
const MERCY := 1.5
## Easy mode: walkers at this share of their pace, a longer mercy and gas back quicker.
const EASY_WALKERS := 0.5
const EASY_MERCY := 3.5
const EASY_REFILL := 2.0
## Seconds the controls stay up when a level starts.
const HELP_SECONDS := 9.0
## The stick counts as pushed past STICK_ON, and must come back inside STICK_OFF before it counts again.
const STICK_ON := 0.6
const STICK_OFF := 0.35
const INK := Color(0.05, 0.08, 0.1)
const GOLD := Color(1.0, 0.9, 0.45)
const GAS_GREEN := Color(0.62, 0.85, 0.3)
const DUST := Color(0.93, 0.88, 0.74)
## Seconds between coins that still counts as a run of them.
const COIN_CHAIN := 0.7
## Best times in the save, in tenths of a second: this and the level's id. DONE_FLAG is set by the first win.
const BEST_FLAG := "platformer_best_"
## Set when a level's hidden ice cream has been found: this and the level's id.
const SECRET_FLAG := "platformer_secret_"
const DONE_FLAG := "pip_platformer_done"

enum State { PICKING, PLAYING, DEAD, WON, LEAVING }

## Replaces the keyboard and pad (probes and the autopilot): a Callable returning
## {dir, jump_pressed, jump_held, fart_pressed}.
var input_override := Callable()

var level: PlatformerLevel
var state := State.PICKING
var pos := Vector2.ZERO          # Pip's feet, in cells
var vel := Vector2.ZERO
var grounded := false
var facing := 1.0
var coins := 0
var coins_total := 0
var time_played := 0.0
var death_reason := ""
var tumbles := 0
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
var _backdrop: PlatformerBackdrop
var _env: Environment
var _sun: DirectionalLight3D
var _left_edge := 0.0               # how far left the camera may go: the room before the start is a secret
var _secret: Node3D                 # the hidden ice cream, null once he has it
var _false_wall: StandardMaterial3D
var _wall_open := false
var _toast := 0.0                   # seconds the "found it" line has left
var _cam_pos := Vector2.ZERO
var _coin_nodes: Dictionary = {}     # Vector2i -> Node3D
var _walker_time := 0.0
var _walkers: Array[Dictionary] = [] # {node, pos, dir, alive}
var _spikes: Array[Vector2i] = []
var _goal := Vector2i(-1, -1)
var _world: Node3D                  # everything that belongs to the level being played
var _checkpoints: Array[Dictionary] = []  # {cell, node, reached}
var _respawn := Vector2.ZERO
var _hud: CanvasLayer
var _label: Label
var _help: Label
var _gas_fill: ColorRect
var _gas_flash := 0.0
var _coin_run := 0          # coins taken in quick succession, and when the last was
var _coin_at := -10.0
var _card: BattleWindow
var _big: Label
var _hint: Label
var _pad := false                   # whether the player last touched a pad: prompts follow
var _talk_fresh := false            # false until talk has been let go since a card: that press isn't a jump
var _cancel_held := -1.0            # seconds ui_cancel has been down, -1 when it isn't
var _cancel_spent := false
var _stick_ready := false
var _flag: Node3D
var _sounds: Dictionary = {}
var _fart_player: AudioStreamPlayer
var _state_time := 0.0
var gas: GasMeter
var _clouds: Array[Dictionary] = []  # {node, rect, age}

var _picker: CanvasLayer
var _picker_arm: MenuPicker   ## the lit arm and glove over the level picked
var _picker_levels: Array[Dictionary] = []   # {path, meta}
var _picker_index := 0
var _picker_labels: Array[Label] = []
var _picker_info: Label
var _picker_keys: Label
## The level left for the list, which can be carried on with. Empty when there's nothing to go back to.
var _paused_level := ""
## True while the level behind the list is only there to be looked at.
var _fresh := false


func _ready() -> void:
	_pad = not Input.get_connected_joypads().is_empty()
	_build_environment()
	_build_pip()
	_build_hud()
	for sound in ["coin", "jump", "land", "fall"]:
		_sounds[sound] = _make_player(load(KENNEY + sound + ".ogg"))
	_fart_player = _make_player(PipSounds.fart_stream())
	gas = GasMeter.new()
	gas.refill_per_second = GAS_REFILL
	gas.ran_dry.connect(func() -> void: _gas_flash = 1.0)
	_find_levels()
	if show_picker and not autopilot and not input_override.is_valid() and _any_finished():
		_open_picker()
	else:
		play_level(level_path)


func _make_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	return player


## What a level is called here: its `name`, or the title its author gave it (which the list still credits).
static func shown_name(meta: Dictionary) -> String:
	return str(meta.get("name", meta.get("title", "?")))


## The first time, the beetle's own course starts straight away; the list is for once Pip has reached a flag.
func _any_finished() -> bool:
	return _picker_levels.any(func(one: Dictionary) -> bool: return _best_of(one["meta"]) > 0.0)


## Builds a level and starts it from the beginning.
func play_level(path: String) -> void:
	var loaded := PlatformerLevel.load_file(path)
	if loaded == null:
		return
	level = loaded
	level_path = path
	if _world != null:
		_world.queue_free()
	_world = Node3D.new()
	add_child(_world)
	_coin_nodes.clear()
	_walkers.clear()
	_spikes.clear()
	_clouds.clear()
	_checkpoints.clear()
	_flag = null
	_secret = null
	_false_wall = null
	_wall_open = false
	_toast = 0.0
	_goal = Vector2i(-1, -1)
	coins = 0
	coins_total = 0
	tumbles = 0
	time_played = 0.0
	_coin_at = -10.0
	_build_level()
	_left_edge = level.left_room
	_build_backdrop()
	var start := level.start_cell()
	_respawn = Vector2(start.x + 0.5, start.y)
	_paused_level = ""
	if _picker != null:
		_picker.visible = false
	_hud.visible = true
	_rig.visible = true
	_put_back()
	_invulnerable = 0.0
	_animate(0.0)
	_place_camera(1000.0)


func _build_backdrop() -> void:
	_backdrop = PlatformerBackdrop.new()
	_world.add_child(_backdrop)
	_backdrop.build(str(level.meta.get("id", "")), level.width, _half_h() - 0.8, _env, _sun)


## Half of what the camera sees at the plane he plays on, in cells.
func _half_h() -> float:
	return CAM_DISTANCE * tan(deg_to_rad(CAM_FOV * 0.5))


## Stands Pip at the last checkpoint, ready to go. The walkers he has dealt with stay dealt with.
func _put_back() -> void:
	pos = _respawn
	vel = Vector2.ZERO
	facing = 1.0
	grounded = false
	_coyote = 0.0
	_buffer = 0.0
	_air_fart = true
	_invulnerable = EASY_MERCY if MinigameAssist.easy() else MERCY
	gas.refill_per_second = GAS_REFILL * (EASY_REFILL if MinigameAssist.easy() else 1.0)
	gas.fill()
	for walker in _walkers:
		if walker["alive"]:
			walker["pos"] = Vector2(walker["home"], walker["pos"].y)
			walker["dir"] = -1.0
	death_reason = ""
	_rig.rotation.z = 0.0
	_rig.scale = Vector3.ONE
	state = State.PLAYING
	_state_time = 0.0
	_talk_fresh = false
	_refresh_card()
	_refresh_hud()


# --- world -----------------------------------------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	_env = env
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
	_sun = sun

	_camera = Camera3D.new()
	_camera.fov = CAM_FOV
	_camera.near = 1.0
	_camera.far = 200.0
	add_child(_camera)
	_camera.current = true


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
func _scatter(file: String, transforms: Array[Transform3D], tint := Color.WHITE) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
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
	_world.add_child(instance)
	return instance


func _model(file: String, at: Vector3, scale := 1.0) -> Node3D:
	var node := (load(KENNEY + file + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.scale = Vector3.ONE * scale
	_world.add_child(node)
	return node


func _build_level() -> void:
	var blocks: Array[Transform3D] = []
	var tufts: Array[Transform3D] = []
	var planks: Array[Transform3D] = []
	var false_blocks: Array[Transform3D] = []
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
				PlatformerLevel.FALSE_WALL:
					false_blocks.append(Transform3D(Basis.IDENTITY, Vector3(cx + 0.5, cy, -0.5)))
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
					_walkers.append({"node": _make_walker(Vector2i(cx, cy)), "pos": Vector2(cx + 0.5, cy), "home": cx + 0.5, "dir": -1.0, "alive": true})
				PlatformerLevel.GOAL:
					_goal = Vector2i(cx, cy)
					_flag = _model("flag", Vector3(cx + 0.5, cy, -0.1), 1.5)
	for cell in level.checkpoints:
		var pole := _model("flag", Vector3(cell.x + 0.5, cell.y, -0.35), 0.8)
		pole.rotation.y = 0.0   # edge on until he reaches it
		_checkpoints.append({"cell": cell, "node": pole, "reached": false})
	_scatter("brick", blocks, BLOCK_TINT)
	# A shade off the real thing, for sharp eyes.
	var wall := _scatter("brick", false_blocks, BLOCK_TINT * Color(0.9, 0.93, 0.98))
	if wall != null:
		_false_wall = wall.multimesh.mesh.surface_get_material(0) as StandardMaterial3D
	if level.secret.x >= 0:
		var cone := NewModels.path("ice_cream_cone")
		if cone != "":
			_secret = KitForms.model(cone, 1.15)
		else:
			_secret = (load(ICE_CREAM) as PackedScene).instantiate() as Node3D
			_secret.scale = Vector3.ONE * 2.3
		_secret.position = Vector3(level.secret.x + 0.5, level.secret.y + 0.05, -0.5)
		_world.add_child(_secret)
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
		_world.add_child(cone)


## One of the kit's creatures for the walker that starts in this cell: always the same one in the same place.
func _make_walker(cell: Vector2i) -> Node3D:
	var kind: Dictionary = WALKERS[posmod(cell.x * 7 + cell.y * 3, WALKERS.size())]
	var root := Node3D.new()
	var fresh := NewModels.path(kind.get("new", ""))
	var who: Node3D
	if fresh != "":
		who = KitForms.model(fresh, 0.72 if kind["new"] == "foe_crab" else 1.05, 0.02)
	else:
		var beast := KitCreature.new()
		beast.creature = kind["creature"]
		beast.height = kind["height"]
		beast.brightness = kind["light"]
		beast.walking = true
		who = beast
	who.rotation.y = -WALKER_TURN
	root.add_child(who)
	root.set_meta(&"who", who)
	root.set_meta(&"gait", kind["new_gait"] if fresh != "" else kind["gait"])
	_world.add_child(root)
	return root


## How a walker gets along: the blob heaves itself, the snail stretches and gathers, the goose waddles. It turns to face the
## way it is going. Only looks: what Pip bumps into stays where it was.
func _move_walker(node: Node3D, dir: float, delta: float) -> void:
	var who := node.get_meta(&"who") as Node3D
	who.rotation.y = lerp_angle(who.rotation.y, WALKER_TURN * dir, 1.0 - exp(-9.0 * delta))
	var t := _walker_time + node.position.y * 1.7 + float(node.get_index()) * 0.9
	match node.get_meta(&"gait"):
		&"ooze":
			var k := sin(t * 6.0) * 0.12
			who.scale = Vector3(1.0 - k * 0.6, 1.0 + k, 1.0 - k * 0.6)
			who.rotation.z = sin(t * 3.0) * 0.06
		&"glide":
			who.scale = Vector3(1.0, 1.0 - sin(t * 4.0) * 0.05, 1.0 + sin(t * 4.0) * 0.1)
		&"scuttle":   # a crab keeps its face to you and hurries along sideways
			who.rotation.y = 0.35 * dir
			who.rotation.z = sin(t * 17.0) * 0.07
			who.position.y = absf(sin(t * 17.0)) * 0.05
		&"waddle":
			who.rotation.z = sin(t * 11.0) * 0.16
			who.position.y = absf(sin(t * 11.0)) * 0.08


func _build_pip() -> void:
	_live = PipLive3D.new()
	_live.elevation = 0.0   # seen from the side, level with him
	add_child(_live)
	_rig = Node3D.new()
	add_child(_rig)
	_rig.visible = false
	_sprite = Sprite3D.new()
	_sprite.texture = _live.viewport.get_texture()
	_sprite.shaded = false
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_sprite.pixel_size = PIP_HEIGHT / PIP_HEIGHT_PX
	_sprite.position.y = (FRAME_FEET_PX - FRAME_CENTRE_PX) * _sprite.pixel_size
	_rig.add_child(_sprite)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_label = _make_label(44, 12)
	_label.position = Vector2(48, 30)
	_hud.add_child(_label)
	var gas_label := _make_label(44, 12)
	gas_label.text = "Gas"
	gas_label.position = Vector2(1500, 30)
	_hud.add_child(gas_label)
	var back := ColorRect.new()
	back.color = Color(INK, 0.8)
	back.position = Vector2(1600, 42)
	back.size = Vector2(272, 36)
	_hud.add_child(back)
	_gas_fill = ColorRect.new()
	_gas_fill.position = Vector2(1606, 48)
	_gas_fill.size = Vector2(260, 24)
	_hud.add_child(_gas_fill)
	_help = _make_label(36, 12)
	_help.position = Vector2(0, 940)
	_help.size = Vector2(1920, 50)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_help)
	_card = BattleWindow.make(Vector2(460, 290), Vector2(1000, 480))
	_hud.add_child(_card)
	_big = _make_label(72, 16)
	_big.position = Vector2(0, 335)
	_big.size = Vector2(1920, 100)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_big)
	_hint = _make_label(40, 12)
	_hint.position = Vector2(0, 455)
	_hint.size = Vector2(1920, 250)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_hint)
	_hud.visible = false


func _make_label(font_size: int, outline: int) -> Label:
	var label := Label.new()
	UIStyle.menu_font_on(label)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", outline)
	return label


func _refresh_hud() -> void:
	_label.text = "Coins %d / %d      %s" % [coins, coins_total, _clock(time_played)] if coins_total > 0 else _clock(time_played)
	_gas_fill.size.x = 260.0 * gas.share()
	var colour := GAS_GREEN if gas.can_afford(FART_COST) else GAS_GREEN.darkened(0.45)
	_gas_fill.color = colour.lerp(Color(1.0, 0.35, 0.25), _gas_flash)
	if _toast > 0.0:
		_help.text = "You found the hidden ice cream!   %d of %d" % [_secrets_found(), _picker_levels.size()]
		_help.modulate = Color(GOLD, minf(_toast, 1.0))
	else:
		_help.modulate = Color(1, 1, 1, clampf(HELP_SECONDS - time_played, 0.0, 1.0) if tumbles == 0 else 0.0)


## The words that change with the state or the pad: the win card, the "Oops!" and the controls line.
func _refresh_card() -> void:
	_help.text = "Run: %s     Jump: %s (hold for higher)     Fart: %s" % [_run_name(), _key(&"talk"), _key(&"fart")]
	_card.visible = state == State.WON
	_big.text = ""
	_hint.text = ""
	if state == State.DEAD:
		_big.text = "Oops!"
	elif state == State.WON:
		_big.text = "Made it!"
		var lines: Array[String] = [_clock(time_played)]
		if coins_total > 0:
			lines[0] += "     %d of %d coins" % [coins, coins_total]
		lines.append("Not one tumble!" if tumbles == 0 else "1 tumble" if tumbles == 1 else "%d tumbles" % tumbles)
		lines[1] += "     Best: %s" % _clock(_best_of(level.meta))
		lines.append("Hidden ice cream found!" if _has_secret(level.meta) else "There's a hidden ice cream here somewhere...")
		lines.append("")
		lines.append("%s: next level     %s: pick a level" % [_key(&"talk"), GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc"])
		_hint.text = "\n".join(lines)


## The button or key for an action, as the player has it set. Space is the easiest of talk's keys to find.
func _key(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _run_name() -> String:
	return "stick or D-pad" if _pad else "arrow keys"


func _clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]


func _has_secret(meta: Dictionary) -> bool:
	return bool(GameState.get_flag(SECRET_FLAG + str(meta.get("id", "")), false))


func _secrets_found() -> int:
	return _picker_levels.filter(func(one: Dictionary) -> bool: return _has_secret(one["meta"])).size()


## The best time for a level in seconds, 0 if it hasn't been finished.
func _best_of(meta: Dictionary) -> float:
	return float(GameState.get_flag(BEST_FLAG + str(meta.get("id", "")), 0)) / 10.0


# --- play ------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)
	_state_time += delta
	if _watch_cancel(delta):
		_cancel_tapped()
	if state == State.PICKING:
		_read_stick()
	if level == null or state == State.PICKING or state == State.LEAVING:
		return
	if not Input.is_action_pressed(&"talk"):
		_talk_fresh = true
	gas.tick(delta)
	_gas_flash = maxf(_gas_flash - delta * 3.0, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	if _toast > 0.0:
		_toast -= delta
		if _toast <= 0.0:
			_refresh_card()
	match state:
		State.PLAYING:
			time_played += delta
			step(delta, _read_input(delta))
		State.DEAD:
			if _state_time > TUMBLE:
				_put_back()
		State.WON:
			_move(delta, {"dir": 0.0, "jump_pressed": false, "jump_held": false, "fart_pressed": false})
	_step_walkers(delta, state == State.PLAYING)
	_step_clouds(delta)
	_animate(delta)
	_place_camera(delta)
	_refresh_hud()


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh_card()
		if _picker != null:
			_refresh_picker()


## The cards and the level list. Running and jumping are read every tick, in _read_input.
func _unhandled_input(event: InputEvent) -> void:
	# The stick is read in _read_stick: it sends an event for every wobble, and each would count as another push.
	if event is InputEventJoypadMotion or ScreenChanger.busy:
		return
	if state == State.PICKING:
		if event.is_action_pressed("move_down", true):
			_move_picker(1)
		elif event.is_action_pressed("move_up", true):
			_move_picker(-1)
		elif event.is_action_pressed("talk"):
			_pick()
		elif event.is_action_pressed("fart") and _can_carry_on():
			MenuSound.play(MenuSound.Kind.PICK)
			play_level(level_path)
	elif state == State.DEAD and _state_time > TUMBLE_MIN and event.is_action_pressed("talk"):
		_put_back()
	elif state == State.WON and _state_time > 0.6 and event.is_action_pressed("talk"):
		_next_level()


## A press that closed the pause menu or the easy mode card isn't a jump, or a tap for the list.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_talk_fresh = false
		_cancel_spent = true


## True on the tick ui_cancel is let go after a tap. A hold belongs to MinigameLink, which leaves.
func _watch_cancel(delta: float) -> bool:
	if Input.is_action_pressed(&"ui_cancel"):
		if _cancel_spent:
			return false
		_cancel_held = maxf(_cancel_held, 0.0) + delta
		return false
	var tapped := _cancel_held >= 0.0 and _cancel_held < 0.4
	_cancel_held = -1.0
	_cancel_spent = false
	return tapped and not ScreenChanger.busy


func _cancel_tapped() -> void:
	match state:
		State.PICKING:
			if MinigameLink.active():
				state = State.LEAVING
				MinigameLink.leave()
		State.PLAYING, State.DEAD:
			MenuSound.play(MenuSound.Kind.BACK)
			_paused_level = level_path
			_open_picker()
		State.WON:
			MenuSound.play(MenuSound.Kind.BACK)
			_open_picker()


func _read_input(delta: float) -> Dictionary:
	if input_override.is_valid():
		return input_override.call()
	if autopilot:
		return _bot(delta)
	if ScreenChanger.busy:
		return {"dir": 0.0, "jump_pressed": false, "jump_held": false, "fart_pressed": false}
	return {
		"dir": Input.get_axis("move_left", "move_right"),
		"jump_pressed": _talk_fresh and Input.is_action_just_pressed("talk"),
		"jump_held": Input.is_action_pressed("talk"),
		"fart_pressed": Input.is_action_just_pressed("fart"),
	}


# --- level list ------------------------------------------------------------------------------------------

func _find_levels() -> void:
	for file in DirAccess.get_files_at(LEVEL_DIR):
		if file.ends_with(".json"):
			var loaded := PlatformerLevel.load_file(LEVEL_DIR + file)
			if loaded != null:
				_picker_levels.append({"path": LEVEL_DIR + file, "meta": loaded.meta})
	# Our own level first, then the rest by title.
	_picker_levels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ao: bool = a["meta"].get("converted_by", "") == ""
		var bo: bool = b["meta"].get("converted_by", "") == ""
		if ao != bo:
			return ao
		return shown_name(a["meta"]) < shown_name(b["meta"]))


func _open_picker() -> void:
	if level == null and not _picker_levels.is_empty():
		play_level(_picker_levels[0]["path"])   # something to look at behind the list
		_paused_level = ""
		_fresh = true
	state = State.PICKING
	_hud.visible = false
	_rig.visible = level != null
	_stick_ready = false
	if _picker == null:
		_build_picker()
	for i in _picker_levels.size():
		if level != null and _picker_levels[i]["path"] == level_path:
			_picker_index = i
	_picker.visible = true
	_refresh_picker()


func _build_picker() -> void:
	_picker = CanvasLayer.new()
	add_child(_picker)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(INK, 0.68)
	_picker.add_child(shade)
	_picker.add_child(BattleWindow.make(Vector2(100, 176), Vector2(940, mini(_picker_levels.size(), 11) * 64.0 + 70.0)))
	_picker.add_child(BattleWindow.make(Vector2(1090, 110), Vector2(760, 900)))
	var board := LanternBits.board(Vector2(720, 100))
	board.position = Vector2(100, 40)
	_picker.add_child(board)
	var head := UIStyle.label("Pip's platformer", 66, "name")
	head.size = board.size
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board.add_child(head)
	for i in mini(_picker_levels.size(), 11):
		var label := _make_label(42, 0)
		label.custom_minimum_size.x = 820.0
		var row := MarginContainer.new()   # room on the left for the glove
		row.add_theme_constant_override("margin_left", int(MenuPicker.HAND_ROOM))
		row.position = Vector2(126, 212 + i * 64)
		row.add_child(label)
		_picker.add_child(row)
		_picker_labels.append(label)
	var how := _make_label(40, 10)
	how.text = "Run and jump to the flag.\nJump on blobs, snails and geese.\nKeep off the spikes.\nA tumble only costs you a walk back\nto the last little flag.\n\nPip's fart clears walkers behind him.\nIn mid-air it's one more jump!\nEvery level hides an ice cream."
	how.position = Vector2(1130, 150)
	_picker.add_child(how)
	_picker_keys = _make_label(40, 10)
	_picker_keys.modulate = GOLD
	_picker_keys.position = Vector2(1130, 650)
	_picker.add_child(_picker_keys)
	_picker_info = _make_label(30, 8)
	_picker_info.position = Vector2(1130, 880)
	_picker.add_child(_picker_info)
	_picker_arm = MenuPicker.new()
	_picker.add_child(_picker_arm)


## Whether the level the cursor is on is the one he left half way.
func _can_carry_on() -> bool:
	return _paused_level != "" and _picker_levels[_picker_index]["path"] == _paused_level


func _refresh_picker() -> void:
	if _picker_levels.is_empty():
		return
	var first := clampi(_picker_index - _picker_labels.size() / 2, 0, maxi(_picker_levels.size() - _picker_labels.size(), 0))
	for i in _picker_labels.size():
		var idx := first + i
		var meta: Dictionary = _picker_levels[idx]["meta"]
		var best := _best_of(meta)
		_picker_labels[i].text = shown_name(meta) + (
				"   (%s)" % _clock(best) if best > 0.0 else "") + ("   + ice cream" if _has_secret(meta) else "")
		_picker_labels[i].modulate = Color.WHITE if idx == _picker_index else (Color(0.72, 0.92, 0.7) if best > 0.0 else Color(0.92, 0.95, 1.0))
		if idx == _picker_index:
			_picker_arm.point_at(_picker_labels[i].get_parent())
	var chosen: Dictionary = _picker_levels[_picker_index]["meta"]
	var by := "Level by %s" % chosen.get("author", "?")
	if chosen.has("name") and chosen["name"] != chosen.get("title", ""):
		by = "\"%s\" by %s" % [chosen.get("title", "?"), chosen.get("author", "?")]
	_picker_info.text = "%s\nHidden ice creams: %d of %d" % [by, _secrets_found(), _picker_levels.size()]
	var lines: Array[String] = ["Run: %s" % _run_name(), "Jump: %s (hold for higher)" % _key(&"talk"), "Fart: %s" % _key(&"fart"), ""]
	lines[3] = "%s: %s" % [_key(&"talk"), "carry on" if _can_carry_on() else "play"]
	if _can_carry_on():
		lines[3] += "     %s: start again" % _key(&"fart")
	if MinigameLink.active():
		lines[3] += "     %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc")
	_picker_keys.text = "\n".join(lines)


func _move_picker(by: int) -> void:
	_stick_ready = false   # _read_stick sees this press too
	if _picker_levels.is_empty():
		return
	_picker_index = posmod(_picker_index + by, _picker_levels.size())
	MenuSound.play(MenuSound.Kind.MOVE)
	_refresh_picker()


## One push of the stick is one step in the list.
func _read_stick() -> void:
	var v := Input.get_axis(&"move_up", &"move_down")
	if absf(v) < STICK_OFF:
		_stick_ready = true
	elif _stick_ready and absf(v) > STICK_ON and not ScreenChanger.busy:
		_move_picker(1 if v > 0.0 else -1)


func _pick() -> void:
	if _picker_levels.is_empty():
		return
	MenuSound.play(MenuSound.Kind.PICK)
	if _fresh and _picker_index == 0:
		_paused_level = level_path   # it's already built behind the list
	_fresh = false
	if not _can_carry_on():
		play_level(_picker_levels[_picker_index]["path"])
		return
	_paused_level = ""
	_picker.visible = false
	_hud.visible = true
	if death_reason != "":
		_put_back()   # he was mid-tumble
	else:
		state = State.PLAYING
		_talk_fresh = false


## On to the next level not finished yet, or the list when there are none left.
func _next_level() -> void:
	for i in range(1, _picker_levels.size()):
		var next: Dictionary = _picker_levels[(_index_of(level_path) + i) % _picker_levels.size()]
		if _best_of(next["meta"]) <= 0.0:
			play_level(next["path"])
			return
	_open_picker()


func _index_of(path: String) -> int:
	for i in _picker_levels.size():
		if _picker_levels[i]["path"] == path:
			return i
	return 0


## One tick of Pip. Public so probes can drive it with fixed steps.
func step(delta: float, input: Dictionary) -> void:
	_move(delta, input)
	if pos.y < KILL_Y:
		_die("fall")
		return
	_touch_things()


func _move(delta: float, input: Dictionary) -> void:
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
		PipVoice.now(self, ["move_jump"], 0.6, 0.8, -6.0)
		_kick_up(pos, DUST, 6, 2.0)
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
			_fart_player.stream = PipSounds.fart_stream()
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
			PipVoice.now(self, ["move_land"], 0.6, 2.0, -5.0)
			_kick_up(pos, DUST, 12, 3.2)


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
			# One straight after another climbs in pitch.
			_coin_run = _coin_run + 1 if time_played - _coin_at < COIN_CHAIN else 0
			_coin_at = time_played
			_play("coin", 1.0 + 0.06 * mini(_coin_run, 12))
			_kick_up(Vector2(cell.x + 0.5, cell.y + 0.45), GOLD, 8, 3.0)
			HudPop.pop(_label, 1.06)
	if _secret != null and _overlaps(Rect2(level.secret.x, level.secret.y, 1.0, 0.8)):
		_find_secret()
	for checkpoint in _checkpoints:
		if not checkpoint["reached"] and pos.x >= checkpoint["cell"].x:
			_reach(checkpoint)
	for cell in _spikes:
		if _overlaps(Rect2(cell.x + 0.2, cell.y, 0.6, 0.45)):
			_die("spikes")
			return
	if _goal.x >= 0 and _overlaps(Rect2(_goal.x + 0.2, _goal.y, 0.6, 1.8)):
		_win()
		return
	for walker in _walkers:
		if not walker["alive"]:
			continue
		var wpos: Vector2 = walker["pos"]
		if _overlaps(Rect2(wpos.x - 0.4, wpos.y, 0.8, 0.8)):
			# A stomp is coming down onto it: his feet were above its middle a moment ago.
			if vel.y <= 0.0 and _prev_y >= wpos.y + 0.4:
				walker["alive"] = false
				_flatten(walker["node"])
				vel.y = STOMP_SPEED
				_invulnerable = 0.25
				_air_fart = true
				_play("land", 1.3)
				_kick_up(wpos + Vector2(0.0, 0.3), Color.WHITE, 16, 5.0)
				Feel.vibrate(0.3, 0.3, 0.08)
				Feel.shake(0.12)
			elif _invulnerable <= 0.0:
				_die("walker")
				return


## The hidden ice cream: kept in the save at once, whether or not he finishes.
func _find_secret() -> void:
	_secret.queue_free()
	_secret = null
	GameState.set_flag(SECRET_FLAG + str(level.meta.get("id", "")))
	_toast = 4.0
	Feel.rumble(&"heavy")
	var tween := create_tween()
	for pitch: float in [1.0, 1.5, 1.33, 2.0]:
		tween.tween_callback(_play.bind("coin", pitch))
		tween.tween_interval(0.12)


func _flatten(node: Node3D) -> void:
	node.scale = Vector3(1.2, 0.2, 1.2)
	var tween := node.create_tween()
	tween.tween_interval(0.35)
	tween.tween_property(node, "scale", Vector3(1.4, 0.01, 1.4), 0.15)
	tween.tween_callback(node.hide)


## A checkpoint's flag swings round to face him, and he comes back here from now on.
func _reach(checkpoint: Dictionary) -> void:
	checkpoint["reached"] = true
	var cell: Vector2i = checkpoint["cell"]
	_respawn = Vector2(cell.x + 0.5, cell.y)
	_play("coin", 0.7)
	_kick_up(_respawn + Vector2(0.0, 1.2), GOLD, 20, 4.0)
	var pole := checkpoint["node"] as Node3D
	var tween := pole.create_tween()
	tween.tween_property(pole, "rotation:y", TAU + FLAG_OUT, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A few bits flung up from a place on his plane: dust at his feet, sparks off a coin.
func _kick_up(at: Vector2, colour: Color, many: int, speed: float) -> void:
	if _world == null or not _world.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = 0.11
	bit.height = 0.22
	bit.radial_segments = 8
	bit.rings = 4
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	bit.material = paint
	p.mesh = bit
	p.one_shot = true
	p.amount = many
	p.lifetime = 0.45
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.05, 0.05)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.gravity = Vector3(0.0, -7.0, 0.0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = shrink
	p.position = Vector3(at.x, at.y + 0.08, 0.45)
	_world.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _win() -> void:
	MinigameLink.went("great" if tumbles == 0 else "won", tumbles)
	state = State.WON
	_state_time = 0.0
	var tenths := maxi(1, roundi(time_played * 10.0))
	var best := roundi(_best_of(level.meta) * 10.0)
	if best == 0 or tenths < best:
		GameState.set_flag(BEST_FLAG + str(level.meta.get("id", "")), tenths)
	GameState.set_flag(DONE_FLAG)
	Feel.rumble(&"heavy")
	WinFlourish.throw(self, false)
	var tween := create_tween()
	for pitch: float in [1.0, 1.25, 1.5, 2.0]:
		tween.tween_callback(_play.bind("coin", pitch))
		tween.tween_interval(0.13)
	_refresh_card()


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
	_world.add_child(root)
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
	tumbles += 1
	MinigameLink.went("close" if pos.x >= level.width * 0.6 else "low", tumbles)
	state = State.DEAD
	_state_time = 0.0
	_play("fall")
	PipVoice.now(self, ["move_fall"])
	Feel.rumble(&"hit")
	_refresh_card()


func _step_walkers(delta: float, active: bool) -> void:
	_walker_time += delta
	for walker in _walkers:
		var node := walker["node"] as Node3D
		if not walker["alive"]:
			continue
		if not active:
			continue
		var wpos: Vector2 = walker["pos"]
		var dir: float = walker["dir"]
		var nx := wpos.x + dir * WALKER_SPEED * (EASY_WALKERS if MinigameAssist.easy() else 1.0) * delta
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
		_move_walker(node, walker["dir"], delta)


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
	_rig.visible = state != State.PLAYING or _invulnerable < 0.3 or tumbles == 0 or fmod(_state_time, 0.2) < 0.13
	if state == State.DEAD:
		# Up, over and off the bottom of the screen.
		_rig.position += Vector3(0.0, 11.0 * _state_time - 22.0 * _state_time * _state_time, 0.6)
		_rig.rotation.z = -facing * _state_time * 5.0
	elif state == State.WON and grounded:
		_rig.position.y += absf(sin(_state_time * 7.0)) * 0.55
	_rig.scale = _rig.scale.lerp(Vector3.ONE, minf(delta * 12.0, 1.0))
	if _flag != null:
		_flag.rotation.y = FLAG_OUT + sin(_state_time * 2.0) * 0.25
	if _secret != null:
		_secret.rotation.y += delta * 1.5
	# The false wall melts away while he's in it, and stays thin once he has been.
	if _false_wall != null:
		if not _wall_open and level.at(floori(pos.x), floori(pos.y + 0.1)) == PlatformerLevel.FALSE_WALL:
			_wall_open = true
			_false_wall.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_play("land", 0.7)
		if _wall_open:
			_false_wall.albedo_color.a = move_toward(_false_wall.albedo_color.a, 0.22, delta * 3.0)
	for coin: Node3D in _coin_nodes.values():
		coin.rotation.y += delta * 3.0


func _place_camera(delta: float) -> void:
	var half_h := _half_h()
	var aspect := 16.0 / 9.0
	var size := get_viewport().get_visible_rect().size
	if size.y > 0.0:
		aspect = size.x / size.y
	var half_w := half_h * aspect
	var want := Vector2(pos.x + facing * CAM_LOOK_AHEAD * clampf(absf(vel.x) / RUN_SPEED, 0.0, 1.0), pos.y)
	_cam_pos = _cam_pos.lerp(want, minf(delta * 5.0, 1.0))
	var x := _cam_pos.x
	var y := _cam_pos.y + CAM_LIFT
	# Until he goes left past the start, the view stops there and gives nothing away.
	var edge := 0.0 if pos.x < level.left_room + 0.8 else float(level.left_room)
	_left_edge = lerpf(_left_edge, edge, minf(delta * 4.0, 1.0))
	if level.width > half_w * 2.0:
		x = clampf(x, _left_edge + half_w, level.width - half_w)
	else:
		x = level.width * 0.5
	y = clampf(y, half_h - 0.8, maxf(level.height - half_h, half_h - 0.8))
	_camera.position = Vector3(x, y, CAM_DISTANCE)
	_camera.look_at(Vector3(x, y - 1.0, 0.0), Vector3.UP)
	_backdrop.follow(_camera, delta)


func _play(sound: String, pitch := 1.0) -> void:
	var player := _sounds.get(sound) as AudioStreamPlayer
	if player:
		player.pitch_scale = pitch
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
