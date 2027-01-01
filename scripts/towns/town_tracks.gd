class_name TownTracks
extends Node3D
## The ground and the sea remember where Pip has been (THE-454, docs/recipes/tracks.md). Every step on sand or mud is kept as a mark; a small
## picture of the marks from above is drawn again whenever there is a new one, and the ground's shader reads it as dents with depth
## (tracks.gdshaderinc). Steps in the shallows go into a second picture, of rings and, at night, the light they wake, which the water reads.
## A mark is a place, a time and a kind: nothing moves and nothing is counted for each of them while it lies there.

enum Kind { FOOT, TRENCH, BODY, SHOE }

const MARK := preload("res://scripts/towns/track_mark.gdshader")
const WAKE := preload("res://scripts/towns/wake_mark.gdshader")
const MANY := 900             ## marks at once; the oldest makes way
const WAKES := 64
const SPAN := 4.0             ## as in track_mark.gdshader
const FINE := 22.0            ## metres a side of the fine picture,
const WIDE := 88.0            ## and of the coarse one
const WAKE_WIDE := 44.0
const SNAP := 2.0             ## the pictures move with him in steps of this, so that nothing in them shimmers
const AGAIN := 0.2            ## seconds between two drawings of the same marks, for how they wear

const DOWN := 0.078           ## a toe lower than this over the ground is on it,
const UP := 0.105             ## and is off it again over this (in metres, at the size Pip has in a town)
const SPREAD := 0.055         ## his prints lie this much further apart than his feet: they would run into one another
const STRIDE := 0.28          ## the same foot has to have gone this far
const SHOE_STEP := 0.55
const SHOE_NEAR := 30.0
const DRY_LASTS := 420.0      ## seconds a print lasts up on dry sand,
const WET_LASTS := 200.0      ## on damp sand,
const EDGE_LASTS := 16.0      ## and with the sea right beside it
const BANK_LASTS := 120.0
const MUD_LASTS := 70.0       ## mud runs back together
const WASHED := 1.4           ## seconds the sea takes to wipe one out
const TROUGH := 0.2           ## metres between two pieces of a trench
const GLOW_LASTS := 9.0
const BLUE := Color(0.10, 0.62, 1.0)

## Picture sizes and how finely a hole is followed, by Quality.Tier (Low first).
const PIXELS: Array[int] = [1024, 1024, 2048, 2048]
const STEPS: Array[int] = [0, 8, 12, 16]

static var _holders: Array[WeakRef] = []   ## those with pictures, the newest last: there are never more than two

var town: Node3D
var prints := 0                ## so far, for the checks
var splashes := 0
var now := 0.0
var _ground: TownGround
var _sand_paint: ShaderMaterial
var _water_paint: ShaderMaterial
var _marks: MultiMesh
var _kept: Array[Dictionary] = []   ## {at, h, until, washed}, by place in `_marks`
var _next := 0
var _wakes: MultiMesh
var _next_wake := 0
var _glows_till := -1.0
var _last_till := -1.0         ## when the last mark there is will have gone
var _fine: SubViewport
var _far: SubViewport
var _sea: SubViewport
var _paints: Array[ShaderMaterial] = []
var _corner := Vector2.INF
var _due := true
var _since := 0.0
var _look := 0                 ## where the slow round of washing them out has got to
var _skeleton: Skeleton3D
var _toes: Array[int] = []
var _ankles: Array[int] = []
var _foot := [{}, {}]
var _trough := Vector2.INF
var _flat := false
var _drops: CPUParticles3D
var _drop_paint: StandardMaterial3D
var _sound := AudioStreamPlayer.new()
var _tier := -1
var _level := INF


func _init(of: Node3D) -> void:
	name = "Tracks"
	town = of
	_ground = of.get("ground")


func _ready() -> void:
	process_priority = 10   # after Pip and his clip have moved
	_sand_paint = town.get("_paint_ground") as ShaderMaterial
	if _sand_paint != null and (_sand_paint.shader == null or town.get("dressing") == null):   # a place still plain grey doesn't wear it
		_sand_paint = null
	_water_paint = (town.get("_water") as MeshInstance3D).material_override as ShaderMaterial
	_marks = _many(MANY, true)
	_wakes = _many(WAKES, false)
	_kept.resize(MANY)
	_sound.bus = GameSettings.bus("Effects")
	add_child(_sound)
	_build_drops()
	_learn_feet()
	if _sand_paint != null:
		TownEffects.add("tracks", _sand_paint, "tracks_on", 1.0)
		TownEffects.add("sea_glow", _sand_paint, "glow_on", 1.0)
		_sand_paint.set_shader_parameter("tracks_sun", TownEffects.sun_way)
	TownEffects.add("sea_glow", _water_paint, "glow_on", 1.0)


static func _many(n: int, colours: bool) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_2D
	m.use_custom_data = true
	m.use_colors = colours
	var quad := QuadMesh.new()
	m.mesh = quad
	m.instance_count = n
	for i in n:
		m.set_instance_transform_2d(i, Transform2D(0.0, Vector2(-9999, -9999)))
		m.set_instance_custom_data(i, Color(-1e4, 1.0, 0.0, 0.0))
	return m


func _learn_feet() -> void:
	var pip: TownWalker = town.get("pip")
	var found := pip.look.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_skeleton = found[0]
	for side: String in ["L", "R"]:
		_toes.append(_bone("toe", side))
		_ankles.append(_bone("foot", side))


func _bone(part: String, side: String) -> int:
	for called: String in ["%s.%s" % [part, side], "%s_%s" % [part, side]]:
		if _skeleton.find_bone(called) >= 0:
			return _skeleton.find_bone(called)
	return -1


# --- His feet -------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	now += delta
	var pip: TownWalker = town.get("pip")
	if not TownEffects.on["tracks"] and not TownEffects.on["sea_glow"]:
		_let_go()
		return
	if pip != null and not town.get("held") and pip.under != null:
		_watch(pip)
	else:
		_foot = [{}, {}]
	_others(pip.position)
	_wash()
	_draw(delta, pip.position)


func _watch(pip: TownWalker) -> void:
	if _skeleton == null or _toes.has(-1):
		return
	var on_land: bool = pip.under == town.get("_land")
	var at := Vector2(pip.position.x, pip.position.z)
	var mired: bool = on_land and _ground.soft(at)
	if mired:
		_in_mud(pip, at)
		return
	_trough = Vector2.INF
	_flat = false
	var into := global_transform.affine_inverse()
	var clip := PipLoops.numbers(String(town.get("_gait")))
	var grade: float = clip.get("grade", 0.0)   # on a hill one foot is meant to be higher than the other
	var ahead := Vector2(sin(pip.look.rotation.y), cos(pip.look.rotation.y))
	for i in 2:
		var toe := into * (_skeleton.global_transform * _skeleton.get_bone_global_pose(_toes[i]).origin)
		var high := toe.y - pip.position.y - pip.look.position.y - grade * ahead.dot(Vector2(toe.x, toe.z) - at)
		var was: Dictionary = _foot[i]
		if was.get("down", false):
			if high > UP:
				was["down"] = false
			elif not was["made"] and high >= float(was["high"]):   # as low as it gets: here it bears him
				was["made"] = true
				_step(i, toe, pip, on_land)
			was["high"] = minf(was["high"], high)
		elif high < DOWN:
			_foot[i] = {"down": true, "made": false, "high": high, "at": was.get("at", Vector2.INF)}


func _step(side: int, toe: Vector3, pip: TownWalker, on_land: bool) -> void:
	var was: Vector2 = _foot[side]["at"]
	var turn := pip.look.rotation.y
	var ahead := Vector2(sin(turn), cos(turn))
	var out := ahead.orthogonal()
	var at := Vector2(toe.x, toe.z)
	var middle := Vector2(pip.position.x, pip.position.z)
	at += out * SPREAD * signf(out.dot(at - middle)) - ahead * 0.02
	if was != Vector2.INF and at.distance_to(was) < STRIDE:
		return
	_foot[side]["at"] = at
	if not on_land:
		return
	var deep := _ground.level - _ground.height(at)
	if deep > 0.01:
		splash(at, 1.0)
		return
	var gone := at.distance_to(was) if was != Vector2.INF else 0.0
	print_at(at, ahead, Kind.FOOT, clampf((gone - 0.5) / 1.4, 0.0, 1.0), 1.0 if side == 0 else -1.0)


## How soft it is at `p`: x 0 for none to 1, y how wet, z how long a mark lasts.
func _soft(p: Vector2) -> Vector3:
	var over := _ground.height(p) - _ground.level
	if _ground.lane_at(p) > -0.15 or over < 0.0:
		return Vector3.ZERO
	var wet := 1.0 - smoothstep(0.12, 0.5, over)
	if _ground.beach(p) > 0.3 or _ground.sandy(p):
		var lasts := lerpf(DRY_LASTS, WET_LASTS, wet)
		return Vector3(1.0, wet, lerpf(EDGE_LASTS, lasts, smoothstep(0.02, 0.16, over)))
	# a harbour's bank: mud up as far as the tide goes
	if _ground.height(p) < float(TownGround.LEVELS["high"]) + 0.28 and _ground.water_at(p) > -4.0:
		return Vector3(0.9, maxf(wet, 0.55), lerpf(EDGE_LASTS, BANK_LASTS, smoothstep(0.02, 0.16, over)))
	return Vector3.ZERO


## One print, at `at`, of somebody going `way`. Returns whether the ground took it.
func print_at(at: Vector2, way: Vector2, kind: Kind, drag := 0.0, mirror := 1.0, size := 1.0) -> bool:
	var soft := _soft(at)
	if soft.x <= 0.0 or not TownEffects.on["tracks"] or _sand_paint == null:
		return false
	_mark(at, way, Vector2(1.34, 1.62) * size, kind, soft.y, soft.z, lerpf(0.52, 0.62, soft.y) * soft.x, drag * lerpf(1.0, 0.45, soft.y), mirror)
	if kind == Kind.FOOT:
		prints += 1
		if soft.y > 0.6:
			_wake(at, 0.34, 1.6, 0.8)   # wet sand lights up round a foot for a moment
	return true


func _mark(at: Vector2, way: Vector2, size: Vector2, kind: Kind, wet: float, lasts: float, deep: float, drag: float, mirror: float) -> void:
	var right := Vector2(-way.y, way.x)
	_marks.set_instance_transform_2d(_next, Transform2D(right * size.x * mirror, -way * size.y, at))
	_marks.set_instance_color(_next, Color(size.x / SPAN, size.y / SPAN, deep, drag))
	_marks.set_instance_custom_data(_next, Color(now, lasts, float(kind), wet))
	_kept[_next] = {"at": at, "h": _ground.height(at), "until": now + lasts, "wet": wet, "kind": kind}
	_last_till = maxf(_last_till, now + lasts)
	_next = (_next + 1) % MANY
	_due = true


## Up to his knees he leaves no prints but a trench, and where he went in, all of himself.
func _in_mud(pip: TownWalker, at: Vector2) -> void:
	if _sand_paint == null or not TownEffects.on["tracks"]:
		return
	var turn := pip.look.rotation.y
	var ahead := Vector2(sin(turn), cos(turn))
	if not _flat:
		_flat = true
		_mark(at + ahead * 0.42, ahead, Vector2(1.9, 2.3), Kind.BODY, 1.0, MUD_LASTS * 1.6, 0.95, 0.0, 1.0)
		_say("step_mud", -5.0)
		_trough = at
	elif at.distance_to(_trough) > TROUGH:
		var way := (at - _trough).normalized()
		_mark((at + _trough) * 0.5, way, Vector2(1.4, 1.24 + TROUGH * 1.6), Kind.TRENCH, 1.0, MUD_LASTS, 0.9, 0.0, 1.0)
		_trough = at
		if _next % 3 == 0:
			_say("step_mud", -12.0)


## Everybody else with feet, near enough for it to be seen.
func _others(pip: Vector3) -> void:
	if (Engine.get_process_frames() & 3) != 0 or _sand_paint == null:
		return
	var people := town.call("_people") as TownFolk
	if people == null:
		return
	if not people.farted.is_connected(_farted):   # they come after the ground does
		people.farted.connect(_farted)
	for f in people.folk:
		if float(f.get("pace", 0.0)) <= 0.0 or f.has("gone") or (f["pos"] as Vector3).distance_squared_to(pip) > SHOE_NEAR * SHOE_NEAR:
			continue
		var at := Vector2(f["pos"].x, f["pos"].z)
		var was: Vector2 = f.get("track", Vector2.INF)
		if was == Vector2.INF or at.distance_to(was) > 3.0:
			f["track"] = at
		elif at.distance_to(was) > SHOE_STEP:
			var way := (at - was).normalized()
			var side := -1.0 if f.get("track_left", false) else 1.0
			f["track"] = at
			f["track_left"] = side > 0.0
			print_at(at + way.orthogonal() * 0.13 * side, way, Kind.SHOE, 0.0, side)


# --- The shallows ---------------------------------------------------------------------------------------------------------------------

## Something goes into the shallows at `at`: 1 for a foot.
func splash(at: Vector2, strong: float) -> void:
	splashes += 1
	_wake(at, 1.15 * strong, GLOW_LASTS, minf(strong, 1.0))
	_drops.position = Vector3(at.x, _ground.level + 0.02, at.y)
	_drop_paint.albedo_color = Color(0.82, 0.93, 0.97).lerp(BLUE * 1.6, _night())
	_drops.restart()
	_say("step_water", -9.0)


func _wake(at: Vector2, big: float, lasts: float, strong: float) -> void:
	_wakes.set_instance_transform_2d(_next_wake, Transform2D(Vector2(big * 2.0, 0), Vector2(0, big * 2.0), at))
	_wakes.set_instance_custom_data(_next_wake, Color(now, lasts, big, strong))
	_next_wake = (_next_wake + 1) % WAKES
	_glows_till = maxf(_glows_till, now + lasts)


func _farted(at: Vector2, _near: int) -> void:
	if _ground.level - _ground.height(at) > 0.01 and (town.get("pip") as TownWalker).under == town.get("_land"):
		_wake(at, 3.2, GLOW_LASTS * 1.3, 1.0)


func _night() -> float:
	var stars: Variant = _water_paint.get_shader_parameter("stars")
	return float(stars) if stars != null and TownEffects.on["sea_glow"] else 0.0


func _say(kind: String, db: float) -> void:
	_sound.stream = load("res://assets/audio/pip/%s_%d.ogg" % [kind, randi_range(1, 4)])
	_sound.pitch_scale = randf_range(0.9, 1.1)
	_sound.volume_db = db
	_sound.play()


func _build_drops() -> void:
	_drops = CPUParticles3D.new()
	_drops.one_shot = true
	_drops.emitting = false
	_drops.amount = 12
	_drops.lifetime = 0.45
	_drops.explosiveness = 0.95
	_drops.direction = Vector3.UP
	_drops.spread = 48.0
	_drops.initial_velocity_min = 0.9
	_drops.initial_velocity_max = 1.9
	_drops.gravity = Vector3(0.0, -8.0, 0.0)
	_drops.scale_amount_min = 0.5
	_drops.scale_amount_max = 1.2
	var dot := SphereMesh.new()
	dot.radius = 0.025
	dot.height = 0.06
	dot.radial_segments = 6
	dot.rings = 3
	_drop_paint = StandardMaterial3D.new()
	_drop_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.material = _drop_paint
	_drops.mesh = dot
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)


# --- The sea wipes them out -----------------------------------------------------------------------------------------------------------

## A few marks a frame, and only while the water moves and for one round after.
func _wash() -> void:
	if not is_equal_approx(_level, _ground.level):
		_level = _ground.level
		_look = MANY
	if _look <= 0:
		return
	for i in 60:
		_look -= 1
		if _look < 0:
			return
		var m := _kept[_look]
		if m.is_empty() or m["until"] < now + WASHED or float(m["h"]) > _level:
			continue
		m["until"] = now + WASHED
		_marks.set_instance_custom_data(_look, Color(now - WASHED * 0.5, WASHED * 1.5, float(m["kind"]), m["wet"]))
		_due = true


# --- The pictures ---------------------------------------------------------------------------------------------------------------------

func _draw(delta: float, pip: Vector3) -> void:
	var some := now < _last_till
	var wet := now < _glows_till
	if not some and not wet:
		if _fine != null:
			_let_go()
		return
	if _fine == null or _tier != Quality.current():
		_make_pictures()
	var at := Vector2(pip.x, pip.z).snapped(Vector2.ONE * SNAP)
	if at != _corner:
		_corner = at
		_due = true
		_aim(_fine, FINE, "tracks_at", _sand_paint)
		_aim(_far, WIDE, "tracks_far_at", _sand_paint)
		_aim(_sea, WAKE_WIDE, "wakes_at", _water_paint)
		if _sand_paint != null:
			_sand_paint.set_shader_parameter("wakes_at", _water_paint.get_shader_parameter("wakes_at"))
	for m in _paints:
		m.set_shader_parameter("now", now)
	_sea.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wet else SubViewport.UPDATE_ONCE if _sea.render_target_update_mode == SubViewport.UPDATE_ALWAYS else _sea.render_target_update_mode
	_since += delta
	if _due or (some and _since > AGAIN):
		_due = false
		_since = 0.0
		_fine.render_target_update_mode = SubViewport.UPDATE_ONCE
		_far.render_target_update_mode = SubViewport.UPDATE_ONCE


func _aim(view: SubViewport, wide: float, named: String, paint: ShaderMaterial) -> void:
	var from := _corner - Vector2.ONE * wide * 0.5
	var by := view.size.x / wide
	view.canvas_transform = Transform2D(Vector2(by, 0), Vector2(0, by), -from * by)
	if paint != null:
		paint.set_shader_parameter(named, Vector3(from.x, from.y, wide))


func _make_pictures() -> void:
	_let_go()
	_tier = Quality.current()
	var px: int = PIXELS[clampi(_tier, 0, 3)]
	_fine = _picture(px, _marks, MARK)
	_far = _picture(1024, _marks, MARK)
	_sea = _picture(1024, _wakes, WAKE)
	_corner = Vector2.INF
	_due = true
	if _sand_paint != null:
		_sand_paint.set_shader_parameter("tracks", _fine.get_texture())
		_sand_paint.set_shader_parameter("tracks_far", _far.get_texture())
		_sand_paint.set_shader_parameter("tracks_steps", STEPS[clampi(_tier, 0, 3)])
		_sand_paint.set_shader_parameter("wakes", _sea.get_texture())
	_water_paint.set_shader_parameter("wakes", _sea.get_texture())
	_holders.assign(_holders.filter(func(w: WeakRef) -> bool: return w.get_ref() != null and w.get_ref() != self))
	_holders.append(weakref(self))
	while _holders.size() > 2:
		((_holders.pop_front() as WeakRef).get_ref() as TownTracks)._let_go()


func _picture(px: int, marks: MultiMesh, shader: Shader) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(px, px)
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_paints.append(paint)
	var all := MultiMeshInstance2D.new()
	all.multimesh = marks
	all.material = paint
	view.add_child(all)
	add_child(view)
	RenderingServer.canvas_item_set_custom_rect(all.get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))
	return view


## Nothing to show: no pictures, and the shaders go back to costing nothing.
func _let_go() -> void:
	if _fine == null:
		return
	for paint: ShaderMaterial in [_sand_paint, _water_paint]:
		if paint != null:
			for named: String in ["tracks_at", "tracks_far_at", "wakes_at"]:
				paint.set_shader_parameter(named, Vector3.ZERO)
			for named: String in ["tracks", "tracks_far", "wakes"]:
				paint.set_shader_parameter(named, null)
	for view: SubViewport in [_fine, _far, _sea]:
		view.queue_free()
	_fine = null
	_far = null
	_sea = null
	_paints.clear()
