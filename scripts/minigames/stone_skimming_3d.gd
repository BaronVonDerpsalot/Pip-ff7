class_name StoneSkimming3D
extends Minigame3D
## Stone skimming in real 3D (THE-231, the pilot of docs/plans/minigames-3d.md). Two timing meters, power then angle,
## then the stone flies out over the lake and every skip leaves a ring. A flat throw at about 20 degrees with plenty
## of power goes furthest. The maths are the old 2D game's, already in metres; only the world is new: a lake plane
## with a ring shader, a far bank of cone trees, Pip from behind on the near bank, a stone mesh.
## Runs in the arena host (scenes/minigames/stone_skimming.tscn) and at Lantern Lake in Wickwater (MinigamePlace), where
## the lake, the land and Pip are the world's own. Controls: talk or fart (pad A or X, Space,
## Enter, Q) stops each meter; again to throw another. Each throw winds up, whooshes, spins a flat stone out and
## plips higher with every skip, with a splash, a ring and a count where it touched. The best is kept in the save. The thing to beat
## is the donkey's own seven (DONKEY); after that it is Pip's own best, for as long as he likes.

const LAKE_SHADER := preload("res://scripts/minigames/stone_skim_lake.gdshader")
const INK := Color(0.16, 0.1, 0.09)
const CREAM := Color(1, 0.98, 0.92)
const BANK_Y := 0.12
## How far either side of the best angle the dial is green, in degrees.
const GREEN := 6.0
const SFX := "res://assets/audio/skim/"
const LAPPING := "res://assets/audio/ambience/lake_lapping.ogg"
## Seconds between the second press and the stone leaving Pip's hand.
const WINDUP := 0.28
## Where the stone waits in Pip's hand, in the game's space (the throw starts from Stone.pos).
const IN_HAND := Vector3(0.45, 0.85, -0.2)
const BEST_FLAG := "skim_best"
## The donkey's own best (he says so: lines/lantern_market.txt), and the flag set the first time Pip beats it.
const DONKEY := 7
## Skips that the donkey has special words for.
const GREAT_SKIPS := 11
const DONE_FLAG := "skim_done"
const GRAVITY := 9.8
## The camera keeps this far behind the stone, and goes no further out than FOLLOW_MOST (metres).
const FOLLOW_BEHIND := 7.0
const FOLLOW_MOST := 30.0
## Seconds the camera stays over the plop before it comes back to Pip.
const PLOP_WATCH := 1.6
## Seconds the result ignores the button, so a late press doesn't throw it away unread.
const CARD_GUARD := 0.35
## Where the meters are: a dark plate at the bottom right.
const PLATE := Rect2(1180, 640, 640, 370)
## A stone hitting the water steeper than this sinks. The 2D prototype had 28, which made its own green sweet spot
## (20 degrees) plop below full power; 34 makes the sweet spot the best throw (THE-231).
const MAX_IMPACT := 34.0

## Meter sweeps per second.
@export var power_speed := 1.1
@export var angle_speed := 0.9
## The best launch angle, in degrees: the further off it, the more speed each skip loses.
@export var sweet_angle := 20.0
@export var min_angle := 0.0
@export var max_angle := 50.0
## Throws before `finished` fires; 0 plays on until the player leaves.
@export var rounds := 0


## One stone in flight, in metres: x sideways, y up (water at 0), z forward from the bank. Used by the game and the tests.
class Stone extends RefCounted:
	var pos := Vector3(0.3, 1.1, 0.4)
	var vel := Vector3.ZERO
	var skips := 0
	var angle := 0.0
	var sweet := 20.0

	func launch(power: float, angle_deg: float, sideways: float, p_sweet: float) -> void:
		var speed := lerpf(4.0, 13.0, power)
		var a := deg_to_rad(angle_deg)
		angle = angle_deg
		sweet = p_sweet
		vel = Vector3(sideways, speed * sin(a), speed * cos(a))

	## Advances `dt` seconds in four sub-steps. Returns "" in flight, "skip" when it bounced, "plop" when it sank
	## (the event's position is `pos`).
	func step(dt: float) -> String:
		for k in 4:
			var h := dt / 4.0
			vel.y -= GRAVITY * h
			pos += vel * h
			if pos.y <= 0.0 and vel.y < 0.0:
				pos.y = 0.0
				var forward := Vector2(vel.x, vel.z).length()
				var impact := rad_to_deg(atan2(-vel.y, forward))
				if forward < 3.0 or impact > MAX_IMPACT:
					return "plop"
				skips += 1
				var keep := clampf(0.86 - absf(angle - sweet) / 120.0, 0.4, 0.9)
				vel.x *= keep
				vel.z *= keep
				vel.y = -vel.y * 0.55
				return "skip"
		return ""


var _rng := RandomNumberGenerator.new()
var _state := "power"   # power, angle, flying (windup included), done
var _meter := 0.0       # 0..1, sweeps back and forth
var _meter_t := 0.0
var _power := 0.0
var _angle := 0.0
var _best := 0
var _today := 0   # the best of this visit
var _pad := false       # whether the player last touched a pad: prompts follow
var _throws := 0
var _follow := 0.0      # how far out over the water the camera has gone after the stone, in metres
var _done_for := 0.0    # seconds since the stone sank
var _result := ""       # how the last throw went
var _windup := 0.0
var _pose: Tween
var _stone: Stone
var _stone_mesh: MeshInstance3D
var _blob: MeshInstance3D
var _lake_mat: ShaderMaterial
var _rings: Array[Vector4] = []
var _pip_root: Node3D
var _live: PipLive3D
var _hud: Control
var _plate: StyleBoxFlat
var _label: Label
var _big: Label
var _ticker: AudioStreamPlayer
var _notch := -1        # the last notch of the meter that clicked
var _tick_power: AudioStreamWAV
var _tick_angle: AudioStreamWAV
var _chime: AudioStreamWAV


## Behind Pip while he lines up; out over the water after the stone while it flies, or it is a speck by its third skip.
func camera_mark() -> Dictionary:
	var out := Vector3(0, 0, -_follow)
	if place_pip != null:
		return {"position": Vector3(2.4, 2.6, 5.0) + out, "look_at": Vector3(1.9, 0.7, -14.0) + out, "fov": 46.0, "glide": 1.4}
	return {"position": Vector3(3.0, 2.7, 6.6) + out, "look_at": Vector3(2.4, 0.7, -14.0) + out, "fov": 42.0, "glide": 1.4}


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	super.enter(p_host, p_anchor)
	_rng.randomize()
	_pad = not Input.get_connected_joypads().is_empty()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_build_world()
	_build_hud()
	_build_meter_sounds()
	_new_throw()


func exit() -> Dictionary:
	if place_pip != null:
		if _pose != null:
			_pose.kill()
		_pip_root.rotation.x = 0.0
		_pip_root.rotation.z = 0.0
		_lake_mat.set_shader_parameter("skip_count", 0)
	return {"best": _best, "throws": _throws}


func _build_world() -> void:
	if place_pip == null:
		_build_set()
	else:
		_lake_mat = place_water
		_pip_root = place_pip
	_build_stone()


## The arena's own lake, banks, trees and Pip.
func _build_set() -> void:
	# The lake: z from the bank (0) out to the far bank.
	var lake := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 70)
	lake.mesh = plane
	lake.position = Vector3(0, 0, -35)
	_lake_mat = ShaderMaterial.new()
	_lake_mat.shader = LAKE_SHADER
	lake.material_override = _lake_mat
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)
	# The near bank under Pip, with a plank jetty on its front edge.
	add_child(_box(Vector3(180, BANK_Y, 30), Vector3(0, BANK_Y / 2.0, 15), Color(0.45, 0.58, 0.3)))
	for i in 5:
		add_child(_box(Vector3(2.2, 0.08, 0.5), Vector3(0, BANK_Y + 0.04, 0.5 - i * 0.55), Color(0.55, 0.4, 0.26).darkened(0.04 * i)))
	# The far bank: a long green strip and cone trees, one MultiMesh.
	add_child(_box(Vector3(220, 1.6, 40), Vector3(0, 0.3, -90), Color(0.38, 0.52, 0.3)))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cone
	mm.instance_count = 90
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	var seed_rng := RandomNumberGenerator.new()
	seed_rng.seed = 77
	for i in mm.instance_count:
		var h := seed_rng.randf_range(4.0, 11.0)
		var w := h * seed_rng.randf_range(0.28, 0.4)
		var p := Vector3(seed_rng.randf_range(-100.0, 100.0), 1.1 + h * 0.5, seed_rng.randf_range(-76.0, -68.0))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(w, h, w)), p))
		mm.set_instance_color(i, Color(0.22, 0.4, 0.26).lerp(Color(0.36, 0.5, 0.28), seed_rng.randf()))
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = mm
	trees.material_override = mat
	trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trees)
	# Pip from behind, on the bank, looking out over the lake.
	var pip := Minigame3D.make_pip(self, 25.0)
	_live = pip["live"]
	_pip_root = pip["root"]
	_pip_root.position = Vector3(0, BANK_Y, 0)
	if ResourceLoader.exists(LAPPING):
		var water := AudioStreamPlayer.new()
		var stream := load(LAPPING) as AudioStreamOggVorbis
		stream.loop = true
		water.stream = stream
		water.volume_db = -12.0
		water.bus = GameSettings.bus("Effects")
		water.autoplay = true
		add_child(water)


## The stone and its blob shadow on the water.
func _build_stone() -> void:
	_stone_mesh = MeshInstance3D.new()
	_stone_mesh.mesh = _pebble_mesh()
	var smat := StandardMaterial3D.new()
	smat.vertex_color_use_as_albedo = true
	smat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	smat.roughness = 0.7
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = INK
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = 0.018
	smat.next_pass = ink
	_stone_mesh.material_override = smat
	_stone_mesh.visible = false
	add_child(_stone_mesh)
	_blob = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.12
	bm.bottom_radius = 0.12
	bm.height = 0.001
	bm.radial_segments = 12
	_blob.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(0, 0, 0, 0.3)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blob.material_override = bmat
	_blob.visible = false
	add_child(_blob)


## A flat, lumpy river pebble, a bit bigger than life so it reads against the water. Always the same shape.
static func _pebble_mesh() -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	sm.radial_segments = 14
	sm.rings = 7
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours := PackedColorArray()
	for i in verts.size():
		var v := verts[i]
		var lump := 1.0 + 0.16 * sin(v.x * 23.0 + 1.3) * sin(v.z * 19.0) + 0.08 * sin((v.x + v.z) * 41.0)
		verts[i] = Vector3(v.x * 1.15 * lump, v.y * 0.36, v.z * 0.9 * lump)
		normals[i] = Vector3(normals[i].x * 0.4, normals[i].y * 1.6, normals[i].z * 0.5).normalized()
		var speck := sin(v.x * 71.0) * sin(v.y * 53.0) * sin(v.z * 67.0)
		colours.append(Color(0.5, 0.47, 0.45).lerp(Color(0.74, 0.7, 0.64), clampf(0.5 + speck * 1.6, 0.0, 1.0)))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _box(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_hud() -> void:
	_plate = StyleBoxFlat.new()
	_plate.bg_color = Color(INK, 0.62)
	_plate.set_corner_radius_all(30)
	var layer := CanvasLayer.new()
	layer.layer = 20  # over the tilt-shift blur (1) and the paper (5), or the words come out smeared
	add_child(layer)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_meters)
	layer.add_child(_hud)
	_label = _make_label(48, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(68, 16)
	_big.position = Vector2(0, 200)
	_big.size = Vector2(1920, 300)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)


## The meters are heard as well as seen (LPR-18): the power climbs in soft woody knocks, higher the fuller it is, and the
## angle clicks like a ratchet and rings while it is in the green.
func _build_meter_sounds() -> void:
	_ticker = AudioStreamPlayer.new()
	_ticker.bus = GameSettings.bus("Effects")
	_ticker.volume_db = -11.0
	_ticker.max_polyphony = 3
	add_child(_ticker)
	_tick_power = _knock(330.0, 0.09, 0.25)
	_tick_angle = _knock(1250.0, 0.035, 0.6)
	_chime = _knock(1040.0, 0.16, 0.0)


## A short struck note of `hz`: `grit` (0 to 1) mixes in an off-key overtone, for wood and metal.
static func _knock(hz: float, length: float, grit: float) -> AudioStreamWAV:
	const RATE := 22050
	var data := PackedByteArray()
	data.resize(int(RATE * length) * 2)
	for n in data.size() >> 1:
		var t := float(n) / RATE
		var env := minf(1.0, t * 900.0) * exp(-t * 5.0 / length)
		var v := sin(TAU * hz * t) + grit * sin(TAU * hz * 2.76 * t)
		data.encode_s16(n * 2, int(clampf(v * env * 0.5, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _tick_meter() -> void:
	var notch := int(_meter * (10.0 if _state == "power" else 16.0))
	if notch == _notch:
		return
	_notch = notch
	if _state == "power":
		_ticker.stream = _tick_power
		_ticker.pitch_scale = lerpf(0.75, 1.7, _meter)
	else:
		var green := absf(lerpf(min_angle, max_angle, _meter) - sweet_angle) <= GREEN
		_ticker.stream = _chime if green else _tick_angle
		_ticker.pitch_scale = 1.0
	_ticker.play()


func _new_throw() -> void:
	_state = "power"
	_meter_t = 0.0
	_stone = null
	_notch = -1
	_stone_mesh.visible = true
	_stone_mesh.position = IN_HAND
	_stone_mesh.rotation = Vector3(0, 0, 0.15)
	_blob.visible = false
	_refresh_words()
	_update_label()


## An action's button or key, as the player has it set. Space is the easiest of talk's keys to find.
func _button(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


## The big words for where the throw is, naming whatever the player last touched.
func _refresh_words() -> void:
	match _state:
		"power":
			var goal := "" if _best > DONKEY else "Beat the donkey's %d skips!\n" % DONKEY
			_big.text = goal + "%s: set the power" % _button(&"talk")
		"angle":
			_big.text = "%s: set the angle (green is best)" % _button(&"talk")
		"done":
			_big.text = "%s\n%s: throw again%s" % [_result, _button(&"talk"),
					"     Hold %s: leave" % (GameSettings.pad_button_name(JOY_BUTTON_B) if _pad else "Esc") if MinigameLink.active() else ""]
		_:
			_big.text = ""


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh_words()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not (event.is_action_pressed("talk") or event.is_action_pressed("fart")):
		return
	match _state:
		"power":
			_power = _meter
			_state = "angle"
			_meter_t = 0.0
			_notch = -1
			Feel.vibrate(0.25, 0.0, 0.06)
			_refresh_words()
			_lean(-0.16, 0.25)
		"angle":
			_angle = lerpf(min_angle, max_angle, _meter)
			Feel.vibrate(0.25, 0.0, 0.06)
			_throw()
		"done":
			if _done_for > CARD_GUARD:
				_new_throw()


func _throw() -> void:
	_state = "flying"
	_big.text = ""
	_throws += 1
	PipVoice.now(self, ["game_throw"])
	_stone = Stone.new()
	_stone.launch(_power, _angle, _rng.randf_range(-0.4, 0.4), sweet_angle)
	_windup = WINDUP
	_hud.queue_redraw()
	# wind back, then whip forward and settle
	if _pose != null:
		_pose.kill()
	_pose = create_tween()
	_pose.tween_property(_pip_root, "rotation:x", -0.3 if place_pip != null else 0.0, WINDUP * 0.6).set_trans(Tween.TRANS_SINE)
	_pose.parallel().tween_property(_pip_root, "rotation:z", -0.22, WINDUP * 0.6)
	_pose.tween_property(_pip_root, "rotation:x", 0.32 if place_pip != null else 0.0, WINDUP * 0.4)
	_pose.parallel().tween_property(_pip_root, "rotation:z", 0.24, WINDUP * 0.4)
	_pose.tween_property(_pip_root, "rotation:x", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pose.parallel().tween_property(_pip_root, "rotation:z", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pip leans back as he lines up (the live district only; the arena's Pip is a flat sprite).
func _lean(to: float, seconds: float) -> void:
	if place_pip == null:
		return
	if _pose != null:
		_pose.kill()
	_pose = create_tween()
	_pose.tween_property(_pip_root, "rotation:x", to, seconds).set_trans(Tween.TRANS_SINE)


## Eases out after the stone, waits over the plop, and comes home for the next throw.
func _chase(delta: float) -> void:
	var want := 0.0
	if _stone != null and _windup <= 0.0 and not (_state == "done" and _done_for > PLOP_WATCH):
		want = clampf(_stone.pos.z - FOLLOW_BEHIND, 0.0, FOLLOW_MOST)
	_follow = lerpf(_follow, want, 1.0 - exp(-delta * (3.2 if want > _follow else 4.5)))


func _process(delta: float) -> void:
	_chase(delta)
	_done_for += delta
	if _live != null:
		_live.step(Vector2(0.15, -1.0), "idle", 1.0, delta)  # facing away from us, out over the lake
	if _state == "power" or _state == "angle":
		_meter_t += delta * (power_speed if _state == "power" else angle_speed)
		_meter = 1.0 - absf(fmod(_meter_t, 2.0) - 1.0)
		_tick_meter()
		_hud.queue_redraw()
	elif _state == "flying":
		if _windup > 0.0:
			_windup -= delta
			_stone_mesh.position = IN_HAND + Vector3(0, 0, 0.35 * sin((1.0 - _windup / WINDUP) * PI))
			if _windup <= 0.0:
				_blob.visible = true
				_sound("throw", -8.0, _rng.randf_range(0.9, 1.1) * lerpf(0.85, 1.15, _power))
		else:
			_fly(delta)
	for i in _rings.size():
		_rings[i].z += delta
	_rings = _rings.filter(func(r: Vector4) -> bool: return r.z < 3.6)
	var packed: Array[Vector4] = []
	for i in 16:
		packed.append(_rings[i] if i < _rings.size() else Vector4(0, 0, -1, 0))
	_lake_mat.set_shader_parameter("skips", packed)
	_lake_mat.set_shader_parameter("skip_count", mini(_rings.size(), 16))


func _fly(delta: float) -> void:
	var event := _stone.step(delta)
	var p := _stone.pos
	var at := Vector3(p.x, p.y, -p.z)
	_stone_mesh.position = at
	_stone_mesh.rotate_y(delta * 26.0)
	_blob.position = Vector3(p.x, 0.01, -p.z)
	# quieter further out; each skip plips a step higher than the last
	var far := -0.45 * p.z
	if event == "skip":
		_add_ring(p, 1.0)
		_splash(at, 1.0)
		_count(at, _stone.skips)
		# a knock in the hands for every skip, lighter as the stone tires
		Feel.vibrate(0.35, maxf(0.55 - 0.05 * _stone.skips, 0.15), 0.09)
		_sound("skip_1" if _stone.skips % 2 == 1 else "skip_2", far, 0.9 + 0.07 * _stone.skips)
		_update_label()
	elif event == "plop":
		_add_ring(p, 1.4)
		_splash(at, 1.8)
		Feel.vibrate(0.2, 0.7, 0.22)
		_sound("plop", maxf(far, -12.0), _rng.randf_range(0.92, 1.05))
		_finish()


func _sound(name_: String, volume_db: float, pitch: float) -> void:
	var path := SFX + name_ + ".ogg"
	if not ResourceLoader.exists(path):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = GameSettings.bus("Effects")
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## A crown of droplets where the stone touched.
func _splash(at: Vector3, size: float) -> void:
	var drops := CPUParticles3D.new()
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.amount = int(14 * size)
	drops.lifetime = 0.55
	drops.direction = Vector3.UP
	drops.spread = 38.0
	drops.initial_velocity_min = 1.2 * size
	drops.initial_velocity_max = 2.6 * size
	drops.gravity = Vector3(0, -GRAVITY, 0)
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.0
	var bead := SphereMesh.new()
	bead.radius = 0.045
	bead.height = 0.09
	bead.radial_segments = 6
	bead.rings = 3
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.94, 0.98, 1.0)
	bead.material = white
	drops.mesh = bead
	drops.position = Vector3(at.x, 0.02, at.z)
	drops.finished.connect(drops.queue_free)
	add_child(drops)
	drops.emitting = true


## The skip's number floats up from where it happened.
func _count(at: Vector3, n: int) -> void:
	var tag := Label3D.new()
	tag.text = str(n)
	tag.font = UIStyle.board_font()
	tag.font_size = 96
	tag.outline_size = 24
	tag.outline_modulate = INK
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY
	tag.outline_render_priority = Look3DAtmosphere.OVERLAY_PRIORITY - 1
	tag.pixel_size = 0.0032 * clampf(1.0 + -at.z / 9.0, 1.0, 4.0)  # stays readable far out
	tag.position = Vector3(at.x, 0.35, at.z)
	add_child(tag)
	var t := tag.create_tween()
	t.tween_property(tag, "position:y", 1.1, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(tag, "modulate:a", 0.0, 0.3).set_delay(0.5)
	t.parallel().tween_property(tag, "outline_modulate:a", 0.0, 0.3).set_delay(0.5)
	t.tween_callback(tag.queue_free)


## A ring where the stone touched, in world metres (the water shaders draw in world space).
func _add_ring(p: Vector3, ring_scale: float) -> void:
	var w := to_global(Vector3(p.x, 0.0, -p.z))
	_rings.append(Vector4(w.x, w.z, 0.0, ring_scale))


func _finish() -> void:
	_state = "done"
	_done_for = 0.0
	_stone_mesh.visible = false
	_blob.visible = false
	var skips := _stone.skips
	var before := _best
	_best = maxi(_best, skips)
	_today = maxi(_today, skips)
	MinigameLink.went_by(_today, DONKEY + 1, GREAT_SKIPS)
	var beaten: bool = _best > DONKEY and not GameState.get_flag(DONE_FLAG, false)
	if _best > int(GameState.get_flag(BEST_FLAG, 0)):
		GameState.set_flag(BEST_FLAG, _best)
	_update_label()
	var line := "Plop." if skips == 0 else "%d skip%s, %d m!" % [skips, "" if skips == 1 else "s", roundi(_stone.pos.z)]
	if beaten:
		GameState.set_flag(DONE_FLAG)
		line += "  You beat the donkey!"
		Feel.rumble(&"heavy")
		WinFlourish.throw(self)
	elif skips > before and before > 0:
		line += "  New best!"
	elif skips == DONKEY and before <= DONKEY:
		line += "  Level with the donkey!"
	elif skips == DONKEY - 1 and before <= DONKEY:
		line += "  So close!"
	_result = "%s\n%s" % [line, "One for the donkey to think about." if beaten else advice(_power, _angle - sweet_angle)]
	_refresh_words()
	if rounds > 0 and _throws >= rounds:
		finished.emit({"best": _best, "throws": _throws})


## One line on what to change next time.
static func advice(power: float, off_angle: float) -> String:
	if off_angle > 8.0:
		return "Too steep: throw flatter."
	if off_angle < -8.0:
		return "A bit flat: aim for the green."
	if power < 0.75:
		return "Good angle. Now throw harder."
	return "Lovely throw."


func _draw_meters() -> void:
	if _state != "power" and _state != "angle":
		return
	_hud.draw_style_box(_plate, PLATE)
	var bar := Rect2(PLATE.position + Vector2(50, 82), Vector2(PLATE.size.x - 100, 46))
	_hud.draw_rect(bar.grow(5), INK)
	_hud.draw_rect(bar, CREAM)
	var p := _meter if _state == "power" else _power
	_hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)), Color(0.95, 0.55, 0.2).lerp(Color(0.85, 0.15, 0.1), p))
	_draw_text("Power", bar.position + Vector2(0, -20))
	# The angle is a slice of a dial, with the good part of it green. It waits, faint, while the power is being set.
	var lit := 1.0 if _state == "angle" else 0.35
	var centre := PLATE.position + Vector2(300, 338)
	var radius := 168.0
	_draw_slice(centre, radius + 6.0, min_angle - 2.0, max_angle + 2.0, Color(INK, lit))
	_draw_slice(centre, radius, min_angle, max_angle, Color(CREAM, lit))
	_draw_slice(centre, radius, sweet_angle - GREEN, sweet_angle + GREEN, Color(0.3, 0.72, 0.3, lit))
	_draw_text("Angle", centre + Vector2(-250, -10), lit)
	if _state == "angle":
		var a := -deg_to_rad(lerpf(min_angle, max_angle, _meter))
		var tip := centre + Vector2(cos(a), sin(a)) * (radius + 16.0)
		_hud.draw_line(centre, tip, INK, 14.0)
		_hud.draw_line(centre, tip, Color(0.95, 0.45, 0.15), 7.0)
		_hud.draw_circle(centre, 14.0, INK)


## A slice of a circle, from one angle to another in degrees above level.
func _draw_slice(centre: Vector2, radius: float, from: float, to: float, colour: Color) -> void:
	var points := PackedVector2Array([centre])
	for i in 17:
		var a := -deg_to_rad(lerpf(from, to, i / 16.0))
		points.append(centre + Vector2(cos(a), sin(a)) * radius)
	_hud.draw_colored_polygon(points, colour)


func _draw_text(text: String, at: Vector2, alpha := 1.0) -> void:
	var font := UIStyle.menu_font()
	_hud.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 12, Color(INK, alpha))
	_hud.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(1, 1, 1, alpha))


func _update_label() -> void:
	var now := _stone.skips if _stone != null else 0
	_label.text = "Skips: %d     Best: %d     Donkey: %d" % [now, maxi(_best, now), DONKEY]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	return l
