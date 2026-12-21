class_name StoneSkimming3D
extends Minigame3D
## Stone skimming in real 3D (THE-231, the pilot of docs/plans/minigames-3d.md). Two timing meters, power then angle,
## then the stone flies out over the lake and every skip leaves a ring. A flat throw at about 20 degrees with plenty
## of power goes furthest. The maths are the old 2D game's, already in metres; only the world is new: a lake plane
## with a ring shader, a far bank of cone trees, Pip from behind on the near bank, a stone mesh.
## Runs in the arena host (scenes/minigames/stone_skimming.tscn) and at Lantern Lake in Wickwater (MinigamePlace), where
## the lake, the land and Pip are the world's own. Controls: talk or fart (pad A or X, Space,
## Enter, Q) stops each meter; again to throw another.

const LAKE_SHADER := preload("res://scripts/minigames/stone_skim_lake.gdshader")
const INK := Color(0.16, 0.1, 0.09)
const BANK_Y := 0.12
const GRAVITY := 9.8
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
var _state := "power"   # power, angle, flying, done
var _meter := 0.0       # 0..1, sweeps back and forth
var _meter_t := 0.0
var _power := 0.0
var _angle := 0.0
var _best := 0
var _throws := 0
var _stone: Stone
var _stone_mesh: MeshInstance3D
var _blob: MeshInstance3D
var _lake_mat: ShaderMaterial
var _rings: Array[Vector4] = []
var _pip_root: Node3D
var _live: PipLive3D
var _hud: Control
var _label: Label
var _big: Label


func camera_mark() -> Dictionary:
	if place_pip != null:
		return {"position": Vector3(2.4, 2.6, 5.0), "look_at": Vector3(1.9, 0.7, -14.0), "fov": 46.0, "glide": 1.4}
	return {"position": Vector3(3.0, 2.7, 6.6), "look_at": Vector3(2.4, 0.7, -14.0), "fov": 42.0, "glide": 1.4}


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	super.enter(p_host, p_anchor)
	_rng.randomize()
	_build_world()
	_build_hud()
	_new_throw()


func exit() -> Dictionary:
	if place_pip != null:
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


## The stone and its blob shadow on the water.
func _build_stone() -> void:
	_stone_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.05
	sm.radial_segments = 10
	sm.rings = 4
	_stone_mesh.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.62, 0.6, 0.58)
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
	var layer := CanvasLayer.new()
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


func _new_throw() -> void:
	_state = "power"
	_meter_t = 0.0
	_stone = null
	_stone_mesh.visible = false
	_blob.visible = false
	_big.text = "Press A to set the power"
	_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not (event.is_action_pressed("talk") or event.is_action_pressed("fart")):
		return
	match _state:
		"power":
			_power = _meter
			_state = "angle"
			_meter_t = 0.0
			_big.text = "...and the angle"
		"angle":
			_angle = lerpf(min_angle, max_angle, _meter)
			_throw()
		"done":
			_new_throw()


func _throw() -> void:
	_state = "flying"
	_big.text = ""
	_throws += 1
	_stone = Stone.new()
	_stone.launch(_power, _angle, _rng.randf_range(-0.4, 0.4), sweet_angle)
	_stone_mesh.visible = true
	_blob.visible = true
	_hud.queue_redraw()
	var t := create_tween()  # a flick of the body
	t.tween_property(_pip_root, "rotation:z", 0.2, 0.1)
	t.tween_property(_pip_root, "rotation:z", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _live != null:
		_live.step(Vector2(0.15, -1.0), "idle", 1.0, delta)  # facing away from us, out over the lake
	if _state == "power" or _state == "angle":
		_meter_t += delta * (power_speed if _state == "power" else angle_speed)
		_meter = 1.0 - absf(fmod(_meter_t, 2.0) - 1.0)
		_hud.queue_redraw()
	elif _state == "flying":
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
	_stone_mesh.position = Vector3(p.x, p.y, -p.z)
	_blob.position = Vector3(p.x, 0.01, -p.z)
	if event == "skip":
		_add_ring(p, 1.0)
		_update_label()
	elif event == "plop":
		_add_ring(p, 1.4)
		_finish()


## A ring where the stone touched, in world metres (the water shaders draw in world space).
func _add_ring(p: Vector3, ring_scale: float) -> void:
	var w := to_global(Vector3(p.x, 0.0, -p.z))
	_rings.append(Vector4(w.x, w.z, 0.0, ring_scale))


func _finish() -> void:
	_state = "done"
	_stone_mesh.visible = false
	_blob.visible = false
	var skips := _stone.skips
	_best = maxi(_best, skips)
	_update_label()
	var line := "Plop." if skips == 0 else ("%d skip!" % skips if skips == 1 else "%d skips!" % skips)
	if skips > 0 and skips >= _best and skips >= 5:
		line += "  New best!"
	_big.text = line + "\n(A to throw again)"
	if rounds > 0 and _throws >= rounds:
		finished.emit({"best": _best, "throws": _throws})


func _draw_meters() -> void:
	if _state != "power" and _state != "angle":
		return
	var bar := Rect2(1280, 760, 520, 46)
	_hud.draw_rect(bar.grow(5), INK)
	_hud.draw_rect(bar, Color(1, 0.98, 0.92))
	var p := _meter if _state == "power" else _power
	_hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * p, bar.size.y)), Color(0.95, 0.55, 0.2).lerp(Color(0.85, 0.15, 0.1), p))
	_draw_text("POWER", bar.position + Vector2(0, -14))
	if _state == "angle":
		var centre := Vector2(1300, 1020)
		var radius := 170.0
		_hud.draw_arc(centre, radius, -deg_to_rad(max_angle), -deg_to_rad(min_angle), 24, INK, 6.0)
		_hud.draw_arc(centre, radius - 10.0, -deg_to_rad(sweet_angle + 6.0), -deg_to_rad(sweet_angle - 6.0), 8, Color(0.3, 0.7, 0.3), 16.0)
		var a := -deg_to_rad(lerpf(min_angle, max_angle, _meter))
		var tip := centre + Vector2(cos(a), sin(a)) * radius
		_hud.draw_line(centre, tip, INK, 8.0)
		_hud.draw_line(centre, tip, Color(1, 0.98, 0.92), 4.0)
		_hud.draw_circle(centre, 12.0, INK)
		_draw_text("ANGLE", centre + Vector2(radius + 20.0, -10.0))


func _draw_text(text: String, at: Vector2) -> void:
	var font := ThemeDB.fallback_font
	_hud.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 10, INK)
	_hud.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)


func _update_label() -> void:
	var now := _stone.skips if _stone != null else 0
	_label.text = "Skips: %d     Best: %d" % [now, maxi(_best, now)]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	return l
