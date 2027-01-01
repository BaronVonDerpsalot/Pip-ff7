class_name SneakTest
extends StageGame3D
## A rough grey test of the Cypress Banks sneak (THE-405, docs/plans/tidesend-districts.md): is it fun, before anything is built?
## Three levels up a bank, each a scene of its own under a camera that never moves (SneakLevels has the layouts).
##
## The rules, all of them:
##   - A pool of light or a person's gaze fills the ring over Pip's head. Full, he is caught. Out of sight it stays as it is for a
##     moment, then empties. Any part of a gaze is enough to catch somebody who runs through it, its far edge too.
##   - Somebody who has half seen him (GLIMPSE) says so, and comes to look where he was, with their eyes open.
##   - Running is heard: STEPS metres off, whichever way they face. Creeping (the stick half way, or the creep key) only BESIDE.
##   - In a doorway the door shuts behind him, and nobody can see him.
##   - A noise (his fart, a board with bells, a pebble where it lands) makes everybody within its reach go and look where it was
##     made, then go back. A whistle brings the nearest person only, to where he whistled. Lights only follow the bells.
##   - Caught, he is carried off under somebody's arm and locked in the wash house, and what he picked up on this level goes back.
##     Whoever locked him in stands outside. Any noise in there and they open up to see what it was, and then the door is open.
##     Out, he is back at the start of the level he was caught on. From the third time (EASY_AFTER) nobody bothers to lock it.
## Lights and people are dictionaries moved by functions that touch nothing else (`_tick_light`, `_tick_guard`), so the autopilot
## can run copies of them ahead to see whether a dash would work; that is also how the test knows every level can be done.
##   godot --headless --path . res://tests/run_tests.tscn -- only=sneak
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://scenes/grey/cypress_sneak.tscn -- --shot=<dir>

const PIP_TALL := 1.1
const SIGHT := 6.0                 ## metres a person can see
const BESIDE := 1.5               ## metres at which they notice him without looking, when he creeps
const STEPS := 3.2                 ## and when he runs: how far his feet are heard
const QUIET := 3.2                 ## metres a second he can go and not be heard
const CREEP := 0.5                 ## how much of his speed is left when he creeps
const GLIMPSE := 0.3               ## how full the ring is when somebody comes to see what that was
const HOLDS := 0.5                 ## seconds out of sight before the ring starts to empty
const SIGHT_HALF := 0.5            ## radians either side of where they look (somebody who guards one spot sees wider)
const HEAR := {FartMoves.Level.TOOT: 5.0, FartMoves.Level.BLAST: 10.5, FartMoves.Level.MEGA: 40.0}
const BELL_REACH := 9.0
const WHISTLE_REACH := 8.0
const PEBBLE_REACH := 6.5
const THROW := 9.5                 ## metres he can throw
const PEBBLES := 3                 ## to a level
const BEGIN := "cypress_begin"      ## the flag a review item sets to begin somewhere else: see `_begin`
const WHISTLE := &"sneak_whistle"
const PEBBLE := &"sneak_pebble"
const LAMP := Vector3(0, 13.0, -13.5)
const CARRIER_TALL := 1.7
const NIGHT := Color(0.07, 0.1, 0.17)
const DECK := [Color(0.5, 0.5, 0.54), Color(0.57, 0.57, 0.6), Color(0.64, 0.64, 0.67)]
const HOUSE := Color(0.42, 0.43, 0.48)
const DARK := Color(0.13, 0.13, 0.17)
const LIT := Color(1.0, 0.86, 0.5)
const IRON := Color(0.34, 0.36, 0.42)
const WATCH := Color(1.0, 0.42, 0.3)
const HUNTING := Color(1.0, 0.16, 0.2)
const HID := Color(0.6, 0.85, 1.0)
const CAUGHT_WORDS := ["I'll take that, sir. That being you.", "Down we go, sir.", "Evening, sir. Wrong floor.", "Up you come. And down you go.", "He did say nobody, sir."]
const LOCKED_WORDS := ["There. Have a think about it.", "The laundry's very peaceful, sir.", "Mind the soap.", "Don't touch the smalls."]
const AIR_WORDS := ["What ARE you doing in there?", "That door's coming open. For the smell.", "Right, what was that?"]
const EMPTY_WORDS := ["...Sir? SIR?", "He was here a minute ago.", "Oh, he'll have my legs for this."]
const EASY_AFTER := 3              ## caught this often, he isn't locked in any more
const EASY_WORDS := ["I'm not locking it. My supper's going cold.", "You know where the door is, sir.", "Same time tomorrow, sir?"]
const GLIMPSE_WORDS := ["Hm?", "Who's that?", "I saw that.", "Hello?", "You there!"]
const NOBODY_WORDS := ["Must have been the cat.", "We haven't got a cat.", "Nobody. Good.", "I need a sit down."]
const GHOST_WORDS := ["Not a soul saw him.", "Like he was never there.", "Silky."]
const HUH_WORDS := ["What was THAT?", "Who's there?", "Good heavens.", "Was that a duck?"]
const SNIFF_WORDS := {
	"fart": ["Oh, that's foul.", "Nobody. Just... that.", "My eyes.", "Must be the drains."],
	"glimpse": NOBODY_WORDS,
	"bells": ["Who rang?", "Nobody. The wind, then.", "Bells don't ring themselves. Do they?"],
	"pebble": ["A pebble. Hm.", "It's just a little stone.", "Where did YOU come from?"],
	"whistle": ["I could have sworn...", "Nice tune, whoever you are.", "Hello? ...Bird, probably."],
	"box": ["It's just a box.", "Hm. Box.", "I don't remember a box."],
	"pipe": ["The PIPES. Again.", "It's coming out of the wall!", "Something's died in there."],
	"squeak": ["That's just the floor. Is it?", "It only squeaks for people.", "Old house. Old floor."],
	"scream": ["Fainted. Again.", "What did you SEE?", "Somebody fetch the salts."],
	"newt": ["What have you found, boy?", "He only honks at SMELLS.", "Good boy. Where?"],
}

@export var pip_speed := 5.4
## Seconds in the middle of a light, or right under somebody's nose, before he is caught.
@export var light_seconds := 0.45
@export var gaze_near := 0.2
## And at the far end of their gaze. Running across its edge has to take longer than this.
@export var gaze_far := 0.45
## Seconds for a full ring to empty.
@export var calm_seconds := 1.4
## How fast lights and people go against the numbers in SneakLevels.
@export var pace := 1.0
## Seconds they spend looking at where a noise was.
@export var look_seconds := 3.5
@export var gas_refill := 6.0

var level := 0
var lights: Array[Dictionary] = []
var guards: Array[Dictionary] = []
var hidden := false
var seen := 0.0
var carried_down := 0
var loot_got := {}                 ## "level:index" of everything banked
var _spec: Dictionary
var _pieces: Array[Dictionary] = []
var _grid := AStarGrid2D.new()
var _region := Rect2i(-24, -20, 49, 37)   ## what the grid covers, in half metres
var _set: Node3D
var _loot: Array[Dictionary] = []   ## {at, node, held}
var _bells: Array[Dictionary] = []  ## {rect, node, on}
var _house_in := -1
var _meter := GasMeter.new()
var _gauge: GasGauge
var _label: Label
var _charging := false
var _held := 0.0
var _fart_time := 10.0
var _time := 0.0
var _safe := 0.0                   ## seconds nobody can catch him
var _dark := 1.0                   ## the fade: 1 black
var _busy := false                 ## a fade or the carrying is on
var _carrier: KitCreature
var _doors: Array[Node3D] = []     ## one to a house, shut while he is behind it
var _under_arm := false
var in_cell := false               ## locked in the wash house, or on his way out of it
var creeping := false              ## the autopilot is going quietly
var glimpsed := 0                  ## times somebody has half seen him in this go
var _room_glimpsed := 0            ## and how many there had been when he came into this room
var _held_seen := 0.0              ## seconds the ring has still to stay as it is
var _loud := false                 ## he is running, and can be heard
var _step_ring: MeshInstance3D
var _music: SneakMusic
var _cell_door: Node3D
var _door_open := false
var _pip_ring: Node3D
var _here := 0.0                    ## seconds on this level, for its hint
var _reach_ring: MeshInstance3D
var _reach_mat: StandardMaterial3D
var _bot_i := 0
var _bot_path: PackedVector2Array
var _bot_wait := 0.0
var _bot_fart := -1
var pebbles := PEBBLES
var _solids: Array[Rect2] = []     ## what stands in the way, and in the way of seeing
var _aiming := false
var _aim := Vector2.ZERO           ## where a pebble would land
var _aim_ring: MeshInstance3D
var _whistled := 0.0               ## seconds till he can again


# --- The set ------------------------------------------------------------------------------------------------------------------

func _view() -> Dictionary:
	if in_cell:
		return {"position": Vector3(1.5, 12.0, 11.0), "look_at": Vector3(1.5, 0.3, -0.3), "fov": 36.0, "glide": 1.2}
	return {"position": Vector3(0, 18.5, 22.5), "look_at": Vector3(0, 1.9, -0.6), "fov": 36.0, "glide": 1.2}


func _build() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shots.call_deferred(a.trim_prefix("--shot="))
	_done_flag = _flag()
	_add_actions()
	var env := host.get("environment") as Environment
	if env != null:
		env.background_mode = Environment.BG_COLOR
		env.background_color = NIGHT
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.68, 0.74, 0.92)
		env.ambient_light_energy = 0.7
	for n in host.get_children():
		if n is DirectionalLight3D:
			(n as DirectionalLight3D).light_energy = 0.3
			(n as DirectionalLight3D).light_color = Color(0.7, 0.8, 1.0)
	_reach_mat = _glow(Color.WHITE, true)
	_reach_ring = _part(self, _ring_mesh(1.0, 0.03), Vector3.ZERO, _reach_mat)
	_reach_ring.visible = false
	_pip_ring = _part(pip, _ring_mesh(0.5 / PIP_SCALE, 0.07 / PIP_SCALE), Vector3(0, 0.12, 0), _glow(GOLD))
	_step_ring = _part(self, _ring_mesh(STEPS, 0.05), Vector3.ZERO, _glow(Color(1, 1, 1, 0.3), true))
	_step_ring.visible = false
	_music = SneakMusic.new(self)
	_carrier = _creature("frog", "spawnbury", CARRIER_TALL, Vector3.ZERO, 0.0, func(f: KitCreature) -> void:
		f.action = "walk"
		f.walking = true
		f.hue_turn = 0.12)
	_carrier.visible = false
	_label = _make_label(38, 12)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label.position = Vector2(48, 30)
	_hud_layer.add_child(_label)
	_gauge = GasGauge.new()
	_gauge.meter = _meter
	_gauge.custom_minimum_size = Vector2(420, 58)
	_hud_layer.add_child(_gauge)
	_gauge.position = Vector2(48, 96)
	_aim_ring = _part(self, _ring_mesh(0.45, 0.1), Vector3.ZERO, _glow(HID))
	_aim_ring.visible = false
	open_level(0)
	_say(_title())


func _flag() -> String:
	return "cypress_sneak_done"


func _title() -> String:
	return "The Cypress Banks sneak"


func _levels() -> Array[Dictionary]:
	return SneakLevels.LEVELS


## Whistling and throwing have no action of their own in the project yet, so the tests bring theirs.
static func _add_actions() -> void:
	for a: Array in [[WHISTLE, JOY_BUTTON_Y, KEY_R], [PEBBLE, JOY_BUTTON_RIGHT_SHOULDER, KEY_T]]:
		if InputMap.has_action(a[0]):
			continue
		InputMap.add_action(a[0], 0.5)
		var pad := InputEventJoypadButton.new()
		pad.button_index = a[1]
		pad.device = -1
		InputMap.action_add_event(a[0], pad)
		var key := InputEventKey.new()
		key.physical_keycode = a[2]
		InputMap.action_add_event(a[0], key)


## Builds level `n` and stands Pip at its start.
func open_level(n: int) -> void:
	level = n
	in_cell = false
	_room_glimpsed = glimpsed
	_open_spec(_levels()[n])


func exit() -> Dictionary:
	_music.stop()
	return super()


func _open_spec(spec: Dictionary) -> void:
	_here = 0.0
	_spec = spec
	pebbles = PEBBLES
	_aiming = false
	if _set != null:
		_set.queue_free()
	for g in guards:
		(g.body as Node).queue_free()
	_set = Node3D.new()
	add_child(_set)
	_solids.clear()
	_build_place()
	_make_grid()
	_place_things()
	lights.clear()
	guards.clear()
	for l: Dictionary in _spec.lights:
		_add_light(l)
	for g: Dictionary in _spec.guards:
		_add_guard(g)
	pip_at = _on_walk(_spec.start)
	pip_yaw = PI / 2
	seen = 0.0
	_held_seen = 0.0
	creeping = false
	_charging = false
	_meter.fill()
	_house_in = -1
	_bot_i = 0
	_bot_path = PackedVector2Array()
	_bot_wait = 0.3


## The walks and what stands on them: fills `_pieces` and `_solids`, and builds what is seen of them.
func _build_place() -> void:
	if in_cell:
		_build_cell()
		return
	_pieces = SneakLevels.pieces(_spec)
	for c: Array in _spec.crates:
		_solids.append(Rect2(c[0] - 0.55, c[1] - 0.55, 1.1, 1.1))
	_build_walks()
	_doors.clear()
	_build_houses()


func _lit(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 1.0
	return mat


func _build_walks() -> void:
	for t in 3:
		var z: Array = SneakLevels.TIER_Z[t]
		var y: float = SneakLevels.TIER_Y[t]
		_deck(Rect2(-SneakLevels.HALF - 0.4, z[0], SneakLevels.HALF * 2.0 + 0.8, z[1] - z[0] + 0.3), y, DECK[t])
		for k in 7:
			_box(_set, Vector3(0.3, y + 6.0, 0.3), Vector3(-12.0 + k * 4.0, y - 0.3 - (y + 6.0) * 0.5, z[1] - 0.1), _lit(HOUSE))
	for t in 2:   # stairs
		var from: float = SneakLevels.TIER_Z[t][0]
		var to: float = SneakLevels.TIER_Z[t + 1][1]
		for k in 8:
			var share := (k + 0.5) / 8.0
			_box(_set, Vector3(SneakLevels.STAIR * 2.0 + 0.3, 0.3, (from - to) / 8.0 + 0.02),
					Vector3(_spec.stairs[t], lerpf(SneakLevels.TIER_Y[t], SneakLevels.TIER_Y[t + 1], share) - 0.1, lerpf(from, to, share)), _lit(DECK[t + 1].lightened(0.18)))
	for b: Array in _spec.balconies:
		_deck(Rect2(float(b[1]) - 1.2, float(SneakLevels.TIER_Z[b[0]][1]), 2.4, 2.3), SneakLevels.TIER_Y[b[0]], DECK[b[0]].lightened(0.12))
	for c: Array in _spec.crates:
		_box(_set, Vector3(1.1, 1.3, 1.1), Vector3(c[0], walk_y(c[0], c[1]) + 0.65, c[1]), _lit(Color(0.45, 0.4, 0.36)))
	for x: float in [-13.5, -7.5, 0.5, 7.0, 13.5]:   # the trees it all hangs on
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.7
		trunk.bottom_radius = 1.3
		trunk.height = 26.0
		_part(_set, trunk, Vector3(x, 4.0, -13.0 - absf(x) * 0.1), _lit(Color(0.3, 0.3, 0.36)))
	var way := _part(_set, _ring_mesh(0.8, 0.14), _on_walk(_spec.goal) + Vector3(0, 0.06, 0), _glow(GOLD))
	way.name = "Goal"
	if level == _levels().size() - 1:
		_box(_set, Vector3(0.9, 0.6, 0.6), _on_walk(_spec.goal) + Vector3(0.1, 0.3, 0), _glow(GOLD))


func _deck(r: Rect2, y: float, colour: Color) -> void:
	_box(_set, Vector3(r.size.x, 0.3, r.size.y), Vector3(r.get_center().x, y - 0.15, r.get_center().y), _lit(colour))


## Grey boxes with a dark doorway to step into.
func _build_houses() -> void:
	for h: Array in _spec.houses:
		var y: float = SneakLevels.TIER_Y[h[0]]
		var z: float = SneakLevels.TIER_Z[h[0]][0]
		var x: float = h[1]
		var wall := _lit(HOUSE.lightened(0.12))
		for side: float in [-1.0, 1.0]:
			_box(_set, Vector3(0.75, 2.0, 1.9), Vector3(x + side * (SneakLevels.DOOR + 0.5), y + 1.0, z - 1.05), wall)
			_box(_set, Vector3(0.36, 0.42, 0.04), Vector3(x + side * (SneakLevels.DOOR + 0.52), y + 1.2, z - 0.08), _glow(LIT.darkened(0.15)))
		_box(_set, Vector3(SneakLevels.DOOR * 2.0 + 0.3, 2.0, 0.5), Vector3(x, y + 1.0, z - 1.75), _glow(DARK))
		_box(_set, Vector3(SneakLevels.DOOR * 2.0 + 0.2, 0.02, 1.5), Vector3(x, y + 0.02, z - 0.8), _glow(DARK.lightened(0.08)))
		_box(_set, Vector3(SneakLevels.DOOR * 2.0 + 2.2, 0.16, 0.9), Vector3(x, y + 2.08, z - 1.6), _lit(HOUSE.darkened(0.2)))
		_box(_set, Vector3(SneakLevels.DOOR * 2.0, 0.03, 0.14), Vector3(x, y + 0.03, z + 0.05), _glow(HID))
		var door := _box(_set, Vector3(SneakLevels.DOOR * 2.0 + 0.1, 2.0, 0.1), Vector3(x, y + 1.0, z - 0.12), _lit(Color(0.5, 0.36, 0.27)))
		_box(door, Vector3(0.5, 0.2, 0.04), Vector3(0, 0.02, 0.05), _glow(DARK))   # a slot, and him looking out of it
		for side: float in [-0.11, 0.11]:
			_box(door, Vector3(0.09, 0.11, 0.02), Vector3(side, 0.02, 0.08), _glow(Color.WHITE))
		door.visible = false
		_doors.append(door)


func _place_things() -> void:
	_loot.clear()
	_bells.clear()
	for i in (_spec.loot as Array).size():
		if loot_got.has("%d:%d" % [level, i]):
			continue
		var gem := SphereMesh.new()
		gem.radius = 0.24
		gem.height = 0.48
		gem.radial_segments = 6
		gem.rings = 2
		var at := _on_walk(_spec.loot[i])
		_loot.append({"i": i, "at": at, "held": false, "node": _part(_set, gem, at + Vector3(0, 0.6, 0), _glow(Color(0.5, 1.0, 0.75)))})
	for b: Array in _spec.bells:
		var y := walk_y(b[0], b[1])
		var board := _box(_set, Vector3(b[2], 0.06, b[3]), Vector3(b[0], y + 0.03, b[1]), _lit(Color(0.75, 0.42, 0.3)))
		for sx: float in [-0.4, 0.4]:
			for sz: float in [-0.4, 0.4]:
				var bell := SphereMesh.new()
				bell.radius = 0.12
				bell.height = 0.24
				_part(board, bell, Vector3(sx * b[2], 0.1, sz * b[3]), _glow(GOLD))
		_bells.append({"rect": Rect2(b[0] - b[2] * 0.5, b[1] - b[3] * 0.5, b[2], b[3]), "node": board, "on": false})


# --- Where he can walk --------------------------------------------------------------------------------------------------------

## The height of the walk at a point, NAN where there is none (or a crate stands on it).
func walk_y(x: float, z: float) -> float:
	for p in _pieces:
		var r: Rect2 = p.rect
		if r.grow(0.03).has_point(Vector2(x, z)):   # a hair over, or he sticks in the seam between two pieces
			return lerpf(p.back, p.front, clampf((z - r.position.y) / r.size.y, 0.0, 1.0))
	return NAN


func can_stand(x: float, z: float) -> bool:
	for r in _solids:
		if r.grow(0.3).has_point(Vector2(x, z)):
			return false
	return not is_nan(walk_y(x, z))


func _on_walk(p: Array) -> Vector3:
	return Vector3(p[0], walk_y(p[0], p[1]), p[1])


func _make_grid() -> void:
	_grid.clear()
	_grid.region = _region
	_grid.cell_size = Vector2(0.5, 0.5)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(_region.position.x, _region.end.x):
		for z in range(_region.position.y, _region.end.y):
			var id := Vector2i(x, z)
			_grid.set_point_solid(id, not can_stand(x * 0.5, z * 0.5))
			for b: Array in _spec.bells:   # everyone who lives here steps round the bells
				if absf(x * 0.5 - b[0]) < b[2] * 0.5 + 0.3 and absf(z * 0.5 - b[1]) < b[3] * 0.5 + 0.3:
					_grid.set_point_weight_scale(id, 30.0)


func route(from: Vector3, to: Vector3) -> PackedVector2Array:
	return _grid.get_point_path(_cell(from), _cell(to), true)


func _cell(p: Vector3) -> Vector2i:
	var best := Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0)).clamp(_region.position, _region.end - Vector2i.ONE)
	if not _grid.is_point_solid(best):
		return best
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var near := (best + Vector2i(dx, dz)).clamp(_region.position, _region.end - Vector2i.ONE)
			if not _grid.is_point_solid(near):
				return near
	return best


# --- Lights and people --------------------------------------------------------------------------------------------------------

func _add_light(l: Dictionary) -> void:
	var cone := MeshInstance3D.new()
	cone.mesh = ImmediateMesh.new()
	var mat := _glow(Color.WHITE, true)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = mat
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(cone)
	var at := _on_walk(l.path[0])
	lights.append({"path": l.path, "i": 0, "step": 1, "wait": float(l.hold), "speed": l.speed, "hold": l.hold, "r": l.r, "at": at, "state": "beat", "t": 0.0,
			"to": at, "ring": _part(_set, _ring_mesh(l.r, 0.07), at, _glow(LIT)), "cone": cone, "from": Vector3(at.x * 0.5, LAMP.y, LAMP.z)})


func _add_guard(g: Dictionary) -> void:
	var at := _on_walk(g.path[0])
	var body := _creature(g.get("kind", "frog"), g.skin, g.get("tall", 1.45), at, float(g.get("face", 0.0)), func(f: KitCreature) -> void:
		f.action = "idle"
		f.walking = true)
	var half: float = g.get("half", SIGHT_HALF)
	var fan := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		for v: Array in [[0.0, k], [SIGHT, k + 1], [SIGHT, k]]:
			var a := lerpf(-half, half, float(v[1]) / 10.0)
			im.surface_set_color(Color(1, 1, 1, 0.5 if v[0] == 0.0 else 0.16))
			im.surface_add_vertex(Vector3(sin(a) * float(v[0]), 0.09, cos(a) * float(v[0])))
	im.surface_end()
	fan.mesh = im
	var mat := _glow(WATCH, true)
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fan.material_override = mat
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(fan)
	guards.append({"path": g.path, "i": 0, "step": 1, "wait": float(g.hold), "speed": g.speed, "hold": g.hold, "at": at, "yaw": float(g.get("face", 0.0)), "half": half,
			"face": g.get("face", 0.0), "state": "beat", "t": 0.0, "to": at, "way": PackedVector2Array(), "body": body, "fan": fan, "mat": mat, "clip": "", "skin": g.skin, "who": g.get("who", "")})


## One step of a light: along its path, or to a noise and back. Changes only `l`.
func _tick_light(l: Dictionary, delta: float) -> void:
	l.t += delta
	match String(l.state):
		"hear":   # a moment before it swings round, so whoever made the noise can get clear
			if l.t >= 0.6:
				l.state = "go"
		"go":
			if _slide(l, l.to, 7.0 * delta):
				l.state = "look"
				l.t = 0.0
		"look":
			if l.t >= look_seconds:
				l.state = "beat"
				l.wait = 0.0
		"beat":
			if l.wait > 0.0:
				l.wait -= delta * pace
			elif _slide(l, _on_walk(l.path[l.i]), float(l.speed) * pace * delta):
				_next_point(l)


func _slide(l: Dictionary, to: Vector3, step: float) -> bool:
	var flat := Vector2(l.at.x, l.at.z).move_toward(Vector2(to.x, to.z), step)
	var y := walk_y(flat.x, flat.y)
	l.at = Vector3(flat.x, move_toward(l.at.y, to.y if is_nan(y) else y, step * 2.0), flat.y)
	return flat.distance_to(Vector2(to.x, to.z)) < 0.02


## There and back along the path.
func _next_point(m: Dictionary) -> void:
	m.wait = float(m.hold)
	var n: int = (m.path as Array).size()
	if n < 2:
		return
	if m.i + m.step < 0 or m.i + m.step >= n:
		m.step = -m.step
	m.i += m.step


## One step of a person: the same, on foot. Changes only `g`.
func _tick_guard(g: Dictionary, delta: float) -> void:
	g.t += delta
	match String(g.state):
		"hear":
			_turn(g, g.to, delta)
			if g.t >= 0.8:
				g.state = "go"
				g.way = route(g.at, g.to)
				g.going = g.to
		"go":
			if (g.to as Vector3).distance_to(g.going) > 0.8:   # he has seen him again, further on
				g.way = route(g.at, g.to)
				g.going = g.to
			if _walk(g, delta * 1.25):
				g.state = "look"
				g.t = 0.0
				g.base = g.yaw
		"look":   # nose down over it; or, if it was Pip they half saw, a good look both ways
			if g.what == "glimpse":
				g.yaw = float(g.get("base", g.yaw)) + 1.1 * sin(g.t * 2.0)
			if g.t >= look_seconds:
				g.state = "beat"
				g.wait = 0.0
				g.way = PackedVector2Array()
		"beat":
			var to := _on_walk(g.path[g.i])
			if Vector2(g.at.x - to.x, g.at.z - to.z).length() < 0.35:
				if (g.path as Array).size() == 1:
					g.yaw = rotate_toward(g.yaw, float(g.face), 4.0 * delta)
				elif g.wait > 0.0:
					g.wait -= delta * pace
				else:
					_next_point(g)
					g.way = PackedVector2Array()
			else:
				if (g.way as PackedVector2Array).is_empty():
					g.way = route(g.at, to)
				_walk(g, delta)


## Nose down over a noise, they see nothing.
func _blind(g: Dictionary) -> bool:
	return g.state == "gone" or (g.state == "look" and g.what != "glimpse")


func _walk(g: Dictionary, delta: float) -> bool:
	var way: PackedVector2Array = g.way
	if way.is_empty():
		return true
	var next := way[0]
	var here := Vector2(g.at.x, g.at.z)
	_turn(g, Vector3(next.x, 0, next.y), delta)
	here = here.move_toward(next, float(g.speed) * pace * delta)
	var y := walk_y(here.x, here.y)
	g.at = Vector3(here.x, g.at.y if is_nan(y) else y, here.y)
	if here.distance_to(next) < 0.05:
		way.remove_at(0)
		g.way = way
	return way.is_empty()


func _turn(g: Dictionary, to: Vector3, delta: float) -> void:
	var d := Vector2(to.x - g.at.x, to.z - g.at.z)
	if d.length() > 0.05:
		g.yaw = rotate_toward(g.yaw, atan2(d.x, d.y), 6.0 * delta)


## How fast the ring fills for somebody standing at `at`, in rings a second (0: nobody sees him). `_loud` says if he is running.
func sight_of(at: Vector3, of_lights: Array[Dictionary], of_guards: Array[Dictionary]) -> float:
	if _unseen(at):
		return 0.0
	var rate := 0.0
	for l in of_lights:
		if absf(l.at.y - at.y) < 1.2 and Vector2(l.at.x - at.x, l.at.z - at.z).length() < float(l.r):
			rate = maxf(rate, 1.0 / light_seconds)
	var heard := STEPS if _loud else BESIDE
	for g in of_guards:
		if absf(g.at.y - at.y) > 1.0 or g.state == "gone":
			continue
		var d := Vector2(at.x - g.at.x, at.z - g.at.z)
		var gap := d.length()
		if gap < 0.7:   # he walked into them
			rate = maxf(rate, 1.0 / gaze_near)
			continue
		if _blind(g) or gap > SIGHT or _behind_crate(g.at, at):
			continue
		if gap < heard:
			rate = maxf(rate, lerpf(4.0, 0.9, clampf((gap - 0.7) / (heard - 0.7), 0.0, 1.0)))
		if absf(angle_difference(g.yaw, atan2(d.x, d.y))) <= float(g.half):
			rate = maxf(rate, 1.0 / lerpf(gaze_near, gaze_far, gap / SIGHT))
	return rate


## The ring after `delta` seconds at `rate`, and how long it still holds before it empties: [ring, hold].
func _ring_after(ring: float, hold: float, rate: float, delta: float) -> Array:
	if rate > 0.0:
		return [minf(ring + rate * delta, 1.0), HOLDS]
	if hold > 0.0:
		return [ring, hold - delta]
	return [maxf(ring - delta / calm_seconds, 0.0), 0.0]


## Whoever has half seen him comes to look where he was, and goes on after him while they can still see him. Returns who has just begun to.
func _notice(of_guards: Array[Dictionary], at: Vector3) -> Array[Dictionary]:
	var new: Array[Dictionary] = []
	var none: Array[Dictionary] = []
	for g in of_guards:
		var after: bool = g.state in ["hear", "go", "look"] and g.get("what", "") == "glimpse"
		if not after and g.state != "beat":
			continue
		if sight_of(at, none, [g] as Array[Dictionary]) <= 0.0:
			continue
		if after and g.state != "look":
			g.to = at
			continue
		g.state = "hear"
		g.t = 0.0 if not after else 0.5
		g.to = at
		g.what = "glimpse"
		if not after:
			new.append(g)
	return new


func _unseen(at: Vector3) -> bool:
	if _locked_in(at):   # they know he's in there
		return true
	return _in_house(at) >= 0


func _behind_crate(from: Vector3, to: Vector3) -> bool:
	for box in _solids:
		for k in range(1, 24):
			var p := from.lerp(to, k / 24.0)
			if box.has_point(Vector2(p.x, p.z)):
				return true
	return false


func _in_house(at: Vector3) -> int:
	for i in (_spec.get("houses", []) as Array).size():
		var h: Array = _spec.houses[i]
		if SneakLevels.nook(h).grow(0.05).has_point(Vector2(at.x, at.z)) and at.z < float(SneakLevels.TIER_Z[h[0]][0]) - 0.15:
			return i
	return -1


## Everything within `reach` goes to look at `at`. Returns how many heard.
func noise(at: Vector3, reach: float, of_lights: Array[Dictionary], of_guards: Array[Dictionary], what := "fart") -> int:
	var heard := 0
	for m: Dictionary in of_lights + of_guards:
		if m.has("cone") and what != "bells" or m.state == "gone":
			continue
		# whoever stands outside the wash house hears anything made in it, however small
		if (m.at as Vector3).distance_to(at) <= reach or (in_cell and _locked_in(at) and not of_guards.is_empty() and is_same(m, of_guards[0])):
			m.state = "hear"
			m.t = 0.0
			m.to = at
			m.what = what
			heard += 1
	return heard


## Nothing leads here but the review list and the debug menu, so the pause menu is the way out.
func opens_menu() -> bool:
	return true


# --- Playing ------------------------------------------------------------------------------------------------------------------

func _talk() -> void:
	match _state:
		"idle":
			_state = "playing"
			_say("")
			_begin(String(GameState.get_flag(BEGIN, "")))
		"playing":
			if not _busy:
				_use()
		"won":
			carried_down = 0
			glimpsed = 0
			_time = 0.0
			loot_got.clear()
			_state = "playing"
			_say("")
			open_level(0)
			_begin(String(GameState.get_flag(BEGIN, "")))


## Begins at "room:2" (the second one) or "cell:2" (just caught there), so a review item can go straight to it.
func _begin(at: String) -> void:
	if at == "":
		return
	open_level(clampi(int(at.get_slice(":", 1)) - 1, 0, _levels().size() - 1))
	if at.begins_with("cell"):
		_busy = true
		_dark = 1.0
		_carrier.visible = true
		await _lock_in()


func _press_event(event: InputEvent) -> void:
	if event.is_action_pressed("fart") and _state == "playing" and not _busy:
		_charging = true
		_held = 0.0
	elif event.is_action_pressed(WHISTLE) and _state == "playing" and not _busy:
		whistle()
	elif event.is_action_pressed(PEBBLE) and _state == "playing" and not _busy:
		_start_aim()


## Talk, while playing: whatever is beside him.
func _use() -> void:
	pass


## The nearest person in earshot comes to where he stands. Lights don't listen to whistling.
func whistle() -> void:
	if _whistled > 0.0:
		return
	_whistled = 1.0
	_play(preload("res://assets/devlog/audio/sfx_whistle.ogg"), 1.0, -6.0)
	_popup("whistle", over_pip(1.7), HID)
	_shockwave(pip_at + Vector3(0, 0.12, 0), HID, WHISTLE_REACH, 0.5)
	var who := {}
	for g in guards:
		if (g.at as Vector3).distance_to(pip_at) <= WHISTLE_REACH and (who.is_empty() or g.at.distance_to(pip_at) < who.at.distance_to(pip_at)):
			who = g
	if not who.is_empty():
		var one: Array[Dictionary] = [who]
		_heard(noise(pip_at, INF, [], one, "whistle"))


func _start_aim() -> void:
	if pebbles <= 0:
		_popup("no pebbles left", over_pip(1.7), Color(0.8, 0.8, 0.8))
		return
	_aiming = true
	_charging = false
	_gauge.preview_cost = 0.0
	_aim = Vector2(pip_at.x + sin(pip_yaw) * 3.5, pip_at.z + cos(pip_yaw) * 3.5)


## Holding the button, the stick moves where it would land; letting go throws.
func _step_aim(delta: float) -> void:
	var here := Vector2(pip_at.x, pip_at.z)
	_aim += Input.get_vector("move_left", "move_right", "move_up", "move_down") * 9.0 * delta
	_aim = here + (_aim - here).limit_length(THROW)
	if (_aim - here).length() > 0.2:
		pip_yaw = atan2(_aim.x - here.x, _aim.y - here.y)
	if not autopilot and not Input.is_action_pressed(PEBBLE):
		_aiming = false
		throw_pebble(_aim)


## A pebble over to `to`. It makes its noise where it lands.
func throw_pebble(to: Vector2) -> void:
	pebbles -= 1
	pip_yaw = atan2(to.x - pip_at.x, to.y - pip_at.z)
	_play(preload("res://assets/audio/skim/throw.ogg"), 1.2, -4.0)
	var stone := SphereMesh.new()
	stone.radius = 0.14
	stone.height = 0.28
	var from := pip_at + Vector3(0, 1.0, 0)
	var y := walk_y(to.x, to.y)
	var end := Vector3(to.x, pip_at.y if is_nan(y) else y, to.y)
	var node := _part(_set, stone, from, _glow(Color(0.9, 0.92, 1.0)))
	var tw := node.create_tween()   # goes with the level, so it never lands in the next one
	tw.tween_method(func(k: float) -> void: node.position = from.lerp(end, k) + Vector3(0, sin(PI * k) * 2.2, 0), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		node.queue_free()
		_play(preload("res://assets/audio/rooms/knock.ogg"), 1.5, -4.0)
		_shockwave(end + Vector3(0, 0.12, 0), HID, PEBBLE_REACH, 0.4)
		_popup("tock", end + Vector3(0, 0.8, 0), HID)
		_heard(noise(end, PEBBLE_REACH, lights, guards, "pebble")))


func _step(delta: float) -> void:
	delta = minf(delta, 0.1)
	_meter.refill_per_second = gas_refill
	if not _busy:
		_dark = move_toward(_dark, 0.0, delta * 2.5)
	var on := _state == "playing" and not _busy
	if _state in ["idle", "playing"]:
		for l in lights:
			_tick_light(l, delta)
		for g in guards:
			_tick_guard(g, delta)
	if on and in_cell:
		_step_cell()
	if on:
		_time += delta
		_here += delta
		_safe = maxf(0.0, _safe - delta)
		_whistled = maxf(0.0, _whistled - delta)
		if _aiming:
			_step_aim(delta)
		if _charging:
			_held += delta
			_gauge.preview_cost = FartMoves.cost(FartMoves.affordable(FartMoves.level_for_hold(_held), _meter))
			if not autopilot and not Input.is_action_pressed("fart"):
				_release()
		else:
			_meter.tick(delta)
	_move_pip(delta, on)
	if on:
		_touch_things()
		var rate := 0.0 if _safe > 0.0 else sight_of(pip_at, lights, guards)
		var ring := _ring_after(seen, _held_seen, rate, delta)
		seen = ring[0]
		_held_seen = ring[1]
		if rate > 0.0 and seen >= GLIMPSE and not in_cell:
			for g in _notice(guards, pip_at):
				glimpsed += 1
				_popup(GLIMPSE_WORDS[_rng.randi() % GLIMPSE_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.4)
				_music.sting("danger")
		if seen >= 1.0:
			_caught()
		elif _spec.has("goal") and Vector2(pip_at.x - _spec.goal[0], pip_at.z - _spec.goal[1]).length() < 0.8:
			_up()
	_music.step()
	_show(delta)


func _move_pip(delta: float, on: bool) -> void:
	_fart_time += delta
	if _under_arm:
		pip_play("pip_run", 0.8)
		return
	var push := Vector2.ZERO
	if on and not _aiming and (autopilot or _can_move()):   # the autopilot also presses Talk to get out of things
		push = _bot(delta) if autopilot else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running := push.length() > 0.15
	var speed := minf(push.length(), 1.0) * _pace_now() * (CREEP if _creeps() else 1.0) if running else 0.0
	_loud = speed > QUIET
	if running:
		var step := push.normalized() * speed * delta
		if can_stand(pip_at.x + step.x, pip_at.z):
			pip_at.x += step.x
		if can_stand(pip_at.x, pip_at.z + step.y):
			pip_at.z += step.y
		pip_at.y = walk_y(pip_at.x, pip_at.z)
		pip_yaw = atan2(push.x, push.y)
	if _fart_time < (0.2 if running else 0.9):
		pip_play("pip_fart", 1.3)
	elif running:
		pip_play("pip_run" if _loud or _pace_now() * push.length() > QUIET and not _creeps() else "pip_creep", 0.6 if _charging else 1.1)
	else:
		pip_play("pip_idle")
	var k := clampf(_held / float(FartMoves.INFO[FartMoves.Level.MEGA].hold), 0.0, 1.0) if _charging else 0.0
	pip_tall = 1.0 - 0.14 * k
	pip_lean = _rng.randf_range(-1, 1) * (0.015 + 0.05 * k) if _charging else 0.0


func _creeps() -> bool:
	return creeping if autopilot else Input.is_action_pressed("creep")


func _can_move() -> bool:
	return true


func _pace_now() -> float:
	return pip_speed * (0.35 if _charging else 1.0)


func _touch_things() -> void:
	var inside := _in_house(pip_at)
	hidden = inside >= 0
	if inside >= 0 and inside != _house_in:
		_popup(_spec.houses[inside][2], pip_at + Vector3(0, 2.6, 0), HID, 2.2)
	_house_in = inside
	for g in _loot:
		if not g.held and (g.at as Vector3).distance_to(pip_at) < 0.8:
			g.held = true
			(g.node as Node3D).visible = false
			_burst(pip_at + Vector3(0, 0.8, 0), Color(0.5, 1.0, 0.75))
			_popup("Shiny!", over_pip(1.7), Color(0.5, 1.0, 0.75))
	for b in _bells:
		var on := (b.rect as Rect2).has_point(Vector2(pip_at.x, pip_at.z)) and absf(pip_at.y - (b.node as Node3D).position.y) < 0.5
		if on and not b.on:
			_play(preload("res://assets/minigames/hello_snap/hellsbells.ogg"), 1.6, -8.0, 0.0, 0.9)
			_shockwave(pip_at + Vector3(0, 0.12, 0), GOLD, BELL_REACH, 0.5)
			_popup("JINGLE!", over_pip(1.7), GOLD)
			_heard(noise(pip_at, BELL_REACH, lights, guards, "bells"))
		b.on = on


func _release() -> void:
	_charging = false
	_gauge.preview_cost = 0.0
	var how := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter)
	if how == FartMoves.Level.DUD:
		_gauge.flash_dry()
		_popup("pfft...", over_pip(), FartMoves.colour(how))
		return
	_meter.spend(FartMoves.cost(how))
	var power := FartMoves.power(how)
	_fart_time = 0.0
	pip_fart_again()
	var behind := Vector3(-sin(pip_yaw), 0, -cos(pip_yaw))
	_puff(pip_at + Vector3(0, 0.45, 0) + behind * 0.25, behind, power)
	_shockwave(pip_at + Vector3(0, 0.12, 0), FartMoves.colour(how), HEAR[how], 0.35 + 0.3 * power)
	_fart_sound(lerpf(1.3, 0.75, power) * _rng.randf_range(0.95, 1.05), lerpf(-8.0, 2.0, power))
	if rumble > 0.0:
		Feel.vibrate(0.5 * rumble * power, rumble * power, 0.1 + 0.3 * power)
	_popup(FartMoves.fart_name(how) + "!", over_pip(1.7), FartMoves.colour(how))
	_fart_heard(how)


func _fart_heard(how: FartMoves.Level) -> void:
	_heard(noise(pip_at, HEAR[how], lights, guards))


# --- The wash house -----------------------------------------------------------------------------------------------------------

## What he is locked in.
func _cell_spec() -> Dictionary:
	return SneakLevels.CELL


func _build_cell() -> void:
	_doors.clear()
	_pieces.clear()
	var ground: Rect2 = _spec.floor
	var room: Rect2 = _spec.room
	var gap: Rect2 = _spec.door
	_pieces.append({"rect": ground, "front": 0.0, "back": 0.0})
	_deck(ground.grow(0.4), 0.0, DECK[0])
	_box(_set, Vector3(room.size.x, 0.02, room.size.y), Vector3(room.get_center().x, 0.01, room.get_center().y), _lit(DECK[0].darkened(0.3)))
	var wall := _lit(HOUSE.lightened(0.1))
	var x := gap.position.x
	var bars: bool = _spec.get("bars", false)
	for r: Rect2 in [Rect2(x, room.position.y, 0.2, gap.position.y - room.position.y), Rect2(x, gap.end.y, 0.2, room.end.y - gap.end.y)]:
		_solids.append(r)
		if not bars:
			_box(_set, Vector3(0.2, 1.5, r.size.y), Vector3(x + 0.1, 0.75, r.get_center().y), wall)
			continue
		_box(_set, Vector3(0.12, 0.1, r.size.y), Vector3(x + 0.1, 1.5, r.get_center().y), _lit(IRON))
		for k in floori(r.size.y / 0.3) + 1:
			_box(_set, Vector3(0.07, 1.5, 0.07), Vector3(x + 0.1, 0.75, r.position.y + 0.05 + k * 0.3), _lit(IRON))
	_box(_set, Vector3(room.size.x + 0.4, 2.2, 0.2), Vector3(room.get_center().x, 1.1, room.position.y - 0.1), wall)
	_box(_set, Vector3(0.2, 1.5, room.size.y), Vector3(room.position.x - 0.1, 0.75, room.get_center().y), wall)
	_box(_set, Vector3(room.size.x + 0.4, 0.3, 0.2), Vector3(room.get_center().x, 0.15, room.end.y + 0.1), wall)   # cut away, to see in
	for t: Array in _spec.tubs:
		var tub := CylinderMesh.new()
		tub.top_radius = float(t[2]) * 0.5
		tub.bottom_radius = float(t[2]) * 0.4
		tub.height = 0.7
		_part(_set, tub, Vector3(t[0], 0.35, t[1]), _lit(Color(0.55, 0.42, 0.33)))
		var suds := SphereMesh.new()
		suds.radius = float(t[2]) * 0.42
		suds.height = 0.4
		_part(_set, suds, Vector3(t[0], 0.7, t[1]), _lit(Color(0.92, 0.95, 1.0)))
		_solids.append(Rect2(float(t[0]) - float(t[2]) * 0.4, float(t[1]) - float(t[2]) * 0.4, float(t[2]) * 0.8, float(t[2]) * 0.8))
	for c: Array in _spec.get("coal", []):
		for k in 9:
			var lump := SphereMesh.new()
			lump.radius = float(c[2]) * (0.34 - 0.018 * k)
			lump.height = lump.radius * 1.5
			lump.radial_segments = 6
			lump.rings = 2
			var a := k * 2.4
			_part(_set, lump, Vector3(c[0] + sin(a) * float(c[2]) * 0.045 * k, 0.12 + 0.07 * k, c[1] + cos(a) * float(c[2]) * 0.045 * k), _lit(Color(0.16, 0.16, 0.2).lightened(0.05 * (k % 3))))
		_solids.append(Rect2(float(c[0]) - float(c[2]) * 0.4, float(c[1]) - float(c[2]) * 0.4, float(c[2]) * 0.8, float(c[2]) * 0.8))
	if _spec.has("grate"):
		_box(_set, Vector3(1.1, 0.02, 1.1), Vector3(_spec.grate[0], 0.03, _spec.grate[1]), _glow(DARK))
		for k in 5:
			_box(_set, Vector3(0.09, 0.06, 1.1), Vector3(_spec.grate[0] - 0.44 + k * 0.22, 0.05, _spec.grate[1]), _lit(IRON))
		_part(_set, _ring_mesh(0.85, 0.07), Vector3(_spec.grate[0], 0.07, _spec.grate[1]), _glow(HID))
	if not (_spec.tubs as Array).is_empty():   # the line, and the smalls on it
		_box(_set, Vector3(5.4, 0.04, 0.04), Vector3(-2.0, 1.95, -2.7), _lit(DARK))
	for k in 0 if (_spec.tubs as Array).is_empty() else 5:
		_box(_set, Vector3(0.55, 0.5 + 0.15 * (k % 2), 0.03), Vector3(-4.0 + k, 1.65, -2.68), _lit([Color(0.9, 0.88, 0.82), Color(0.72, 0.5, 0.52), Color(0.55, 0.65, 0.75)][k % 3]))
	_cell_door = Node3D.new()   # hinged at its far end
	_set.add_child(_cell_door)
	_cell_door.position = Vector3(x + 0.1, 0, gap.position.y)
	if bars:
		for k in 6:
			_box(_cell_door, Vector3(0.08, 1.45, 0.08), Vector3(0, 0.73, 0.05 + k * (gap.size.y - 0.1) / 5.0), _lit(IRON.lightened(0.2)))
		for y: float in [0.3, 1.2]:
			_box(_cell_door, Vector3(0.08, 0.1, gap.size.y), Vector3(0, y, gap.size.y * 0.5), _lit(IRON.lightened(0.2)))
	else:
		_box(_cell_door, Vector3(0.12, 1.45, gap.size.y), Vector3(0, 0.73, gap.size.y * 0.5), _lit(Color(0.5, 0.36, 0.27)))
	_door_open = true
	_cell_door.rotation.y = PI * 0.55
	_part(_set, _ring_mesh(0.8, 0.14), _on_walk(_spec.goal) + Vector3(0, 0.06, 0), _glow(GOLD))


func _locked_in(at: Vector3) -> bool:
	return in_cell and at.x < (_spec.door as Rect2).position.x


## Opens or shuts it, for walking, for seeing through and to look at.
func _swing_door(open: bool) -> void:
	if open == _door_open:
		return
	_door_open = open
	if open:
		_solids.erase(_spec.door)
	else:
		_solids.append(_spec.door)
	_make_grid()
	_play(preload("res://assets/audio/rooms/creak.ogg") if open else preload("res://assets/audio/rooms/knock.ogg"), 1.0, -4.0)
	_cell_door.create_tween().tween_property(_cell_door, "rotation:y", PI * 0.55 if open else 0.0, 0.25)


## Carried in through the door, put down, bowed to, and locked in. The one who does it is then the one who stands outside.
func _lock_in() -> void:
	in_cell = true
	_open_spec(_cell_spec())
	var easy := carried_down >= EASY_AFTER
	var post: Dictionary = guards[0]
	post.taken = true
	(post.body as KitCreature).skin = _carrier.skin
	(post.body as KitCreature).hue_turn = _carrier.hue_turn
	(post.body as Node3D).visible = false
	var there := pip_at
	seen = 0.0
	_safe = 60.0
	await _carry(3.6, there.x, there.y, 0.0, false)
	if _state == "leaving":
		return
	_under_arm = false
	pip_at = there
	pip_yaw = PI / 2
	_carrier.position = Vector3(there.x + 1.0, 0, 0)
	_carrier.rotation.y = -PI / 2
	_carrier.play_clip("bow", 1.4)
	var words: Array = EASY_WORDS if easy else LOCKED_WORDS
	var says: String = words[_rng.randi() % words.size()]
	_popup(says, there + Vector3(0.5, 2.7, 0), Color.WHITE, 2.4)
	_voice.say("frog", says)
	await get_tree().create_timer(1.0).timeout
	_carrier.rotation.y = PI / 2
	_carrier.play_clip("walk", 1.6)
	var tw := create_tween()
	tw.tween_property(_carrier, "position", post.at, 1.1)
	if easy:   # and off he goes
		tw.tween_property(_carrier, "position", _on_walk(_spec.goal) + Vector3(0.6, 0, 0), 1.0)
		tw.parallel().tween_property(_carrier, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.7)
	await tw.finished
	if _state == "leaving":
		return
	_carrier.visible = false
	_carrier.scale = Vector3.ONE
	post.taken = false
	if easy:
		post.state = "gone"
	else:
		_swing_door(false)
		post.state = "beat"
		(post.body as Node3D).visible = true
	_safe = 0.0
	_here = 0.0
	_busy = false


## A noise in there brings them to the door first; then it is open, and stays so till they've had their look and are back out.
func _step_cell() -> void:
	var g: Dictionary = guards[0]
	if g.state == "gone":
		return
	if not _door_open:
		if g.state == "hear" and _locked_in(g.to):
			g.inner = g.to
			g.to = _on_walk(_spec.step)
		elif g.state == "look" and g.has("inner"):
			_swing_door(true)
			_popup(AIR_WORDS[_rng.randi() % AIR_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.8)
			g.to = g.inner
			g.erase("inner")
			g.state = "go"
			g.way = route(g.at, g.to)
			g.going = g.to
	elif g.state == "beat" and g.at.x > float(_spec.step[0]):
		if _locked_in(pip_at):
			# Never shut on top of him: stood in the doorway, he is nudged back in first, or he could hold it open for good.
			pip_at.x = minf(pip_at.x, (_spec.door as Rect2).position.x - 0.45)
			_swing_door(false)
		elif not g.get("missed", false):
			g.missed = true
			_popup(EMPTY_WORDS[_rng.randi() % EMPTY_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 2.0)


## Whoever is on foot and heard says so.
func _heard(_count: int) -> void:
	for g in guards:
		if g.state == "hear" and g.t == 0.0:
			_popup(HUH_WORDS[_rng.randi() % HUH_WORDS.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 1.6)


# --- Up a level, and down one -------------------------------------------------------------------------------------------------

func _up() -> void:
	if in_cell:   # out, and back to where he was caught
		_busy = true
		_charging = false
		await _fade(1.0)
		if _state == "leaving":
			return
		open_level(level)
		_safe = 1.8
		_popup("Where were we?", pip_at + Vector3(0, 2.7, 0), GOLD, 2.2)
		_busy = false
		return
	for g in _loot:
		if g.held:
			loot_got["%d:%d" % [level, g.i]] = true
	if level == _levels().size() - 1:
		_state = "won"
		_charging = false
		GameState.set_flag(_done_flag)
		_burst(over_pip(1.0), GOLD, 40, 6.0)
		_say("The stash!")
		return
	_busy = true
	_charging = false
	var ghost := glimpsed == _room_glimpsed
	await _fade(1.0)
	if _state == "leaving":
		return
	open_level(level + 1)
	_busy = false
	if ghost:
		_praise()


## He got through that room and nobody so much as said "Hm?".
func _praise() -> void:
	_popup(GHOST_WORDS[_rng.randi() % GHOST_WORDS.size()], pip_at + Vector3(0, 2.7, 0), GOLD, 2.4)
	_music.sting("ghost")


func _fade(to: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "_dark", to, 0.35)
	await tw.finished


## Under somebody's arm, politely, to the wash house; he comes out of it where this level starts.
func _caught() -> void:
	_busy = true
	_charging = false
	_gauge.preview_cost = 0.0
	carried_down += 1
	_music.sting("caught")
	Feel.vibrate(0.3 * rumble, 0.5 * rumble, 0.2)
	_shockwave(pip_at + Vector3(0, 0.12, 0), WATCH, 2.0, 0.4)
	var side := 1.0 if pip_at.x < 0.0 else -1.0
	var who := _catcher()
	if not who.is_empty():
		side = 1.0 if who.at.x > pip_at.x else -1.0
	pip_yaw = side * PI / 2
	_carrier.scale = Vector3.ONE
	_carrier.visible = true
	_carrier.position = pip_at + Vector3(side * 1.0, 0, 0)
	_carrier.rotation.y = -side * PI / 2
	if not who.is_empty():
		await _come_over(who, _carrier.position)
		if _state == "leaving":
			return
	_carrier.play_clip("bow", 1.6)
	var says: String = CAUGHT_WORDS[_rng.randi() % CAUGHT_WORDS.size()]
	_popup(says, pip_at + Vector3(0, 2.7, 0), Color.WHITE, 2.4)
	_voice.say("frog", says)
	await get_tree().create_timer(1.1).timeout
	_under_arm = true
	_carrier.play_clip("walk", 1.3)
	await _carry(pip_at.x - side * 0.4, pip_at.x - side * 0.4 + side * 4.0, pip_at.y, pip_at.z, true)
	if _state == "leaving":
		return
	await _lock_in()


## Whoever it is that has him: the nearest person on this walk, {} if a light found him with nobody by.
func _catcher() -> Dictionary:
	var best := {}
	for g in guards:
		if g.state not in ["out", "gone"] and absf(g.at.y - pip_at.y) < 1.2 and (best.is_empty() or (g.at as Vector3).distance_to(pip_at) < (best.at as Vector3).distance_to(pip_at)):
			best = g
	return best


## The very one who saw him comes and gets him, and is the one who carries him off.
func _come_over(who: Dictionary, to: Vector3) -> void:
	who.taken = true
	(who.body as Node3D).visible = false
	_carrier.skin = who.skin
	_carrier.hue_turn = 0.0
	var from: Vector3 = who.at
	var way := Vector2(to.x - from.x, to.z - from.z)
	if way.length() < 0.3:
		return
	_carrier.position = from
	_carrier.rotation.y = atan2(way.x, way.y)
	_carrier.play_clip("walk", 2.0)
	var tw := create_tween()
	tw.tween_property(_carrier, "position", to, clampf(way.length() / 9.0, 0.15, 1.2))
	await tw.finished
	var look := pip_at - to
	_carrier.rotation.y = atan2(look.x, look.z)


## Walks him along x with Pip under the arm, fading out at the end or in at the start.
func _carry(from: float, to: float, y: float, z: float, out: bool) -> void:
	var seconds := 1.4
	var yaw := PI / 2 if to > from else -PI / 2
	_carrier.rotation.y = yaw
	var tw := create_tween().set_parallel()
	tw.tween_method(func(k: float) -> void:
		var x := clampf(lerpf(from, to, k), _region.position.x * 0.5, _region.end.x * 0.5)
		_carrier.position = Vector3(x, y, z)
		pip_yaw = yaw
		pip_at = Vector3(x, y, z), 0.0, 1.0, seconds)
	if out:
		tw.tween_property(self, "_dark", 1.0, 0.45).set_delay(seconds - 0.45)
	else:
		tw.tween_property(self, "_dark", 0.0, 0.45)
	await tw.finished


func _pose_pip(delta: float) -> void:
	if not _under_arm:
		super(delta)
		return
	var ahead := Vector3(sin(pip_yaw), 0, cos(pip_yaw))
	var arm := pip_at + Vector3(0, 0.8 + 0.05 * sin(_clock * 11.0), 0) - ahead * PIP_TALL * 0.5 + Vector3(0, 0, 0.42)
	pip.global_position = to_global(arm)
	pip.global_basis = global_basis * Basis(Vector3.UP, pip_yaw) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(_pip_size)


# --- What is seen -------------------------------------------------------------------------------------------------------------

func _show(_delta: float) -> void:
	for l in lights:
		(l.ring as Node3D).position = l.at + Vector3(0, 0.12, 0)
		_draw_cone(l)
	for g in guards:
		var body: KitCreature = g.body
		var bent: float = 0.35 if _blind(g) else 0.0
		var moved := body.position.distance_to(g.at) > 0.002
		body.position = g.at
		body.rotation = Vector3(bent, g.yaw, 0)
		var clip := _clip_for(g, moved)
		if clip != g.clip:
			g.clip = clip
			body.play_clip(clip)
		if g.state == "look" and not g.get("sniffed", false):
			var words: Array = SNIFF_WORDS[g.get("what", "fart")]
			_popup(words[_rng.randi() % words.size()], g.at + Vector3(0, 2.2, 0), WATCH.lightened(0.5), 2.0)
		g.sniffed = g.state == "look"
		var fan: MeshInstance3D = g.fan
		fan.position = g.at
		fan.rotation.y = g.yaw
		fan.visible = not _blind(g) and g.state != "out" and not g.get("taken", false)
		(g.mat as StandardMaterial3D).albedo_color = HUNTING if g.get("what", "") == "glimpse" and g.state != "beat" else WATCH
	for x in _loot:
		(x.node as Node3D).rotation.y = _clock * 2.0
	_pip_ring.visible = not _under_arm
	_step_ring.visible = _loud and not _busy and _state == "playing" and not in_cell
	_step_ring.position = pip_at + Vector3(0, 0.1, 0)
	pip.visible = _under_arm or _house_in < 0
	for i in _doors.size():
		_doors[i].visible = i == _house_in and not _under_arm
	_reach_ring.visible = _charging and not _busy
	if _reach_ring.visible:
		var how := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter)
		var r: float = HEAR.get(how, 0.6)
		_reach_ring.position = pip_at + Vector3(0, 0.12, 0)
		_reach_ring.scale = Vector3(r, 0.5, r)
		_reach_mat.albedo_color = Color(FartMoves.colour(how), 0.8)
	_aim_ring.visible = _aiming and not _busy
	if _aiming:
		var y := walk_y(_aim.x, _aim.y)
		_aim_ring.position = Vector3(_aim.x, (pip_at.y if is_nan(y) else y) + 0.13, _aim.y)
	var held := _loot.filter(func(g: Dictionary) -> bool: return g.held).size()
	_label.text = "%s    Shiny: %d%s    Pebbles: %d    Caught: %d" % [_where(), loot_got.size(), " + %d" % held if held > 0 else "", pebbles, carried_down]


func _clip_for(g: Dictionary, moved: bool) -> String:
	return "walk" if moved else ("look_about" if g.state == "hear" else "idle")


func _where() -> String:
	if in_cell:
		return _spec.name
	return "Level %d of %d" % [level + 1, _levels().size()]


## The beam, from the lamp in the trees to the pool.
func _draw_cone(l: Dictionary) -> void:
	var im := (l.cone as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var at: Vector3 = l.at + Vector3(0, 0.11, 0)
	for k in 28:
		var a := Vector3(cos(TAU * k / 28.0), 0, sin(TAU * k / 28.0)) * float(l.r)
		var b := Vector3(cos(TAU * (k + 1) / 28.0), 0, sin(TAU * (k + 1) / 28.0)) * float(l.r)
		im.surface_set_color(Color(LIT, 0.16))
		im.surface_add_vertex(l.from)
		im.surface_set_color(Color(LIT, 0.03))
		im.surface_add_vertex(at + a)
		im.surface_add_vertex(at + b)
		im.surface_set_color(Color(LIT, 0.6))   # the pool, bright whatever it falls on
		im.surface_add_vertex(at)
		im.surface_add_vertex(at + a)
		im.surface_add_vertex(at + b)
	im.surface_end()


func _words() -> String:
	var move := "the stick or D-pad" if _pad else "the arrow keys"
	match _state:
		"idle":
			return _card(move)
		"playing":
			return _spec.hint if _here < 12.0 else ""
		"won":
			return "%d:%02d, caught %s, half seen %s, %d of %d shiny things.\n(In the real thing it's every letter Spawnbury ever sent him, kept in order.)\n%s: again%s" \
					% [int(_time) / 60, int(_time) % 60, "once" if carried_down == 1 else _count(carried_down, "time"), _times_seen(), loot_got.size(), _all_loot(), _button(&"talk"), _leave_words()]
	return ""


func _times_seen() -> String:
	return "never" if glimpsed == 0 else "once" if glimpsed == 1 else _count(glimpsed, "time")


func _all_loot() -> int:
	var all := 0
	for l in _levels():
		all += (l.loot as Array).size()
	return all


func _card(move: String) -> String:
	return "A rough grey test: is sneaking fun? Get to the gold ring at the top of each level.\nMove with %s. Running is heard: %s to creep. Doorways hide you.\nHold %s and let go to fart: everybody goes to look where it was.\n%s: whistle, and the nearest one comes. Hold %s, aim, let go: throw a pebble.\nIf they half see you, they come looking. So don't be there.\n%s: start%s" \
			% [move, _how_to_creep(), _button(&"fart"), _button(WHISTLE), _button(PEBBLE), _button(&"talk"), _leave_words()]


func _how_to_creep() -> String:
	return "push the stick half way" if _pad else "hold C"


func _draw_hud() -> void:
	if _label == null:
		return
	_refresh()
	_draw_plate(Rect2(24.0, 18.0, maxf(580.0, _label.get_minimum_size().x + 48.0), 142.0))
	if _state == "playing" and not _busy:
		var at := on_screen(over_pip(1.6))
		if hidden:
			_draw_words("hidden", at, 30, HID)
		elif seen > 0.0:
			_hud.draw_arc(at, 30.0, 0.0, TAU, 32, INK, 16.0)
			_hud.draw_arc(at, 30.0, -PI / 2, -PI / 2 + TAU * seen, 32, GOLD.lerp(WATCH, seen), 10.0)
			_draw_words("!", at + Vector2(0, 13), 38, GOLD.lerp(WATCH, seen))
		if _charging:
			var k := clampf(_held / float(FartMoves.INFO[FartMoves.Level.MEGA].hold), 0.0, 1.0)
			var how := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter)
			_hud.draw_arc(at, 44.0, -PI / 2, -PI / 2 + TAU * k, 32, FartMoves.colour(how), 8.0)
		for m: Dictionary in lights + guards:
			if m.state in ["hear", "go"]:
				var him: bool = m.what == "glimpse"
				_draw_words("!" if him else "?", on_screen(m.at + Vector3(0, 2.0, 0)), 54, HUNTING if him else GOLD)
	if _dark > 0.0:
		_hud.draw_rect(Rect2(-200, -200, SIZE.x + 400, SIZE.y + 400), Color(0.03, 0.04, 0.07, _dark))


# --- The autopilot ------------------------------------------------------------------------------------------------------------

func _stops() -> Array:
	return _spec.bot


## Waits somewhere safe until a dash to the next safe place would work, then makes it.
func _bot(delta: float) -> Vector2:
	if _charging:
		if _held >= float(FartMoves.INFO[_bot_fart].hold) + 0.05:
			_release()
		return Vector2.ZERO
	if not _bot_path.is_empty():
		var d := _bot_path[0] - Vector2(pip_at.x, pip_at.z)
		if d.length() < 0.16:
			_bot_path.remove_at(0)
			return Vector2.ZERO if _bot_path.is_empty() else _bot(delta)
		return d.normalized() * minf(1.0, d.length() / (pip_speed * (CREEP if creeping else 1.0) * delta))
	_bot_wait -= delta
	if _bot_wait > 0.0 or _bot_i >= _stops().size():
		return Vector2.ZERO
	var stop: Array = _stops()[_bot_i]
	if stop[0] is String and stop[0] == "fart":
		_bot_fart = stop[1]
		_bot_i += 1
		_charging = true
		_held = 0.0
		return Vector2.ZERO
	if stop[0] is String and stop[0] in ["use", "whistle", "pebble", "wait"]:
		_bot_i += 1
		_bot_wait = 0.4
		match String(stop[0]):
			"use":
				_use()
			"whistle":
				whistle()
			"pebble":
				throw_pebble(Vector2(stop[1], stop[2]))
			"wait":
				_bot_wait = stop[1]
		return Vector2.ZERO
	var path := _way_to(stop)
	if _can_dash(path):
		_bot_path = path
		_bot_i += 1
	else:
		_bot_wait = 0.15
	return Vector2.ZERO


## The way to a stop: [x, z], or [x, z, x, z] to go round by the first.
func _way_to(stop: Array) -> PackedVector2Array:
	var to := Vector3(stop[-2], 0, stop[-1])
	if stop.size() < 4:
		return route(pip_at, to)
	var via := Vector3(stop[0], 0, stop[1])
	var path := route(pip_at, via)
	path.append_array(route(via, to))
	return path


## Would `path` work, running or else creeping (which `creeping` then says), with a little to spare?
func _can_dash(path: PackedVector2Array) -> bool:
	for quietly: bool in [false, true]:
		creeping = quietly
		if dash_works(path, GLIMPSE * 0.6) and dash_works(path, GLIMPSE * 0.6, 1.04):
			return true
	return false


## Runs copies of everybody ahead while he goes along `path`: would he get there, the ring never as full as `most`?
## As it stands that is without anybody so much as half seeing him. `share` is how much of his speed he keeps up,
## `stay` how long he stands there.
func dash_works(path: PackedVector2Array, most := GLIMPSE * 0.9, share := 0.95, stay := 0.4) -> bool:
	var ls: Array[Dictionary] = []
	var gs: Array[Dictionary] = []
	for l in lights:
		ls.append(l.duplicate())
	for g in guards:
		var copy := g.duplicate()
		copy.way = (g.way as PackedVector2Array).duplicate()
		gs.append(copy)
	var at := Vector2(pip_at.x, pip_at.z)
	var ring := [seen, _held_seen]
	var way := path.duplicate()
	var speed := _pace_now() * (CREEP if creeping else 1.0)
	var was_loud := _loud
	var extra := 0.0
	const STEP := 0.05
	while not way.is_empty() or extra < stay:
		if way.is_empty():
			extra += STEP
		var left := speed * STEP * share
		_loud = speed > QUIET and not way.is_empty()
		while left > 0.0 and not way.is_empty():
			var gap := at.distance_to(way[0])
			at = at.move_toward(way[0], left)
			left -= gap
			if left >= 0.0:
				way.remove_at(0)
		for l in ls:
			_tick_light(l, STEP)
		for g in gs:
			_tick_guard(g, STEP)
		var y := walk_y(at.x, at.y)
		var rate := sight_of(Vector3(at.x, y, at.y), ls, gs)
		ring = _ring_after(ring[0], ring[1], rate, STEP)
		if ring[0] >= most:
			_loud = was_loud
			return false
		if rate > 0.0 and ring[0] >= GLIMPSE:
			_notice(gs, Vector3(at.x, y, at.y))
	_loud = was_loud
	return true


# --- Pictures -----------------------------------------------------------------------------------------------------------------

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.5).timeout
	await _snap(dir, "card")
	_talk()
	for n in SneakLevels.LEVELS.size():
		open_level(n)
		await get_tree().create_timer(1.5).timeout
		_safe = 5.0
		await _snap(dir, "level_%d" % (n + 1))
	open_level(0)
	Input.action_press(&"move_right")
	await get_tree().create_timer(0.4).timeout
	await _snap(dir, "running")
	Input.action_release(&"move_right")
	open_level(1)
	pip_at = _on_walk([-7.5, 6.2])
	_heard(noise(pip_at, 10.5, lights, guards))
	_burst(pip_at, GOLD)
	await get_tree().create_timer(0.5).timeout
	await _snap(dir, "noise")
	pip_at = _on_walk([-5.5, 3.6])
	await get_tree().create_timer(2.8).timeout
	await _snap(dir, "hidden")
	open_level(1)
	_safe = 0.0
	pip_at = guards[0].at + Vector3(-3.0, 0, 0)
	await get_tree().create_timer(0.35).timeout
	await _snap(dir, "seen")
	while not _under_arm:
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	await _snap(dir, "carried")
	while _busy:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	await _snap(dir, "locked")
	_heard(noise(_on_walk([-3.8, 1.8]), 10.5, lights, guards))
	pip_at = _on_walk([0.2, -0.9])
	while guards[0].state != "look" or not _door_open:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await _snap(dir, "open")
	get_tree().quit()


func _snap(dir: String, title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, title])
