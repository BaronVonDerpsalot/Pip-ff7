class_name TownDusk
extends CanvasLayer
## Evening and night over a Tidesend town (THE-362): the sky's, the sun's and the water's own colours, and a thin sheet of colour multiplied over the
## whole picture, under every word on the screen, for Pip and everybody else, who are painted without light. The sheet is kept thin so that a lit
## window can still be yellow. No clock turns it: whoever tells the story does.

const LOOKS := {
	# the day moves on with its main quest (TidesendDays.stage): morning, day, golden, and then the evening
	"morning": {"hour": WindowRooms.HOUR["day"], "stars": 0.0, "wash": Color(0.95, 0.97, 1.0), "haze": Color(0.95, 0.86, 0.84), "sky_low": Color(0.98, 0.83, 0.76), "sky_high": Color(0.53, 0.69, 0.84),
			"cloud_lit": Color(1.0, 0.89, 0.86), "cloud_shade": Color(0.74, 0.75, 0.85), "swamp_near": Color(0.60, 0.68, 0.63), "swamp_far": Color(0.85, 0.81, 0.80),
			"back_color_top": Color(0.24, 0.47, 0.73), "back_color_bottom": Color(0.92, 0.79, 0.74), "cloud_color_bright": Color(1.0, 0.92, 0.90), "cloud_color_dark": Color(0.78, 0.82, 0.97),
			"hor_color_mix": Color(1.0, 0.89, 0.86, 0.25), "hor_color_add": Color(1.0, 0.88, 0.84, 0.1),
			"sun": Color("ffd9c2"), "ambient": Color("d6dcf6"), "strength": Vector3(0.50, 0.44, 0.92)},
	"day": {"hour": WindowRooms.HOUR["day"], "stars": 0.0, "wash": Color.WHITE, "haze": Color(0.93, 0.89, 0.77), "sky_low": Color(0.80, 0.86, 0.80), "sky_high": Color(0.47, 0.67, 0.73),
			"cloud_lit": Color(1.0, 0.965, 0.88), "cloud_shade": Color(0.79, 0.80, 0.80), "swamp_near": Color(0.66, 0.70, 0.57), "swamp_far": Color(0.80, 0.81, 0.69),
			"back_color_top": Color(0.12, 0.40, 0.66), "back_color_bottom": Color(0.34, 0.75, 0.92), "cloud_color_bright": Color.WHITE, "cloud_color_dark": Color(0.8, 0.9, 1.0),
			"hor_color_mix": Color(1, 1, 1, 0.125), "hor_color_add": Color(1, 1, 1, 0.125),
			"sun": Color("ffe6bb"), "ambient": Color("e6e4f0"), "strength": Vector3(0.60, 0.42, 1.0)},
	"golden": {"hour": Vector3(0.65, 0.35, 0.0), "stars": 0.0, "wash": Color(1.0, 0.91, 0.79), "haze": Color(1.0, 0.85, 0.55), "sky_low": Color(1.0, 0.82, 0.50), "sky_high": Color(0.47, 0.60, 0.73),
			"cloud_lit": Color(1.0, 0.84, 0.58), "cloud_shade": Color(0.75, 0.66, 0.66), "swamp_near": Color(0.64, 0.60, 0.42), "swamp_far": Color(0.87, 0.72, 0.50),
			"back_color_top": Color(0.18, 0.38, 0.63), "back_color_bottom": Color(0.93, 0.74, 0.50), "cloud_color_bright": Color(1.0, 0.85, 0.60), "cloud_color_dark": Color(0.80, 0.72, 0.80),
			"hor_color_mix": Color(1.0, 0.82, 0.55, 0.3), "hor_color_add": Color(1.0, 0.78, 0.45, 0.09),
			"sun": Color("ffc06c"), "ambient": Color("ddc6c6"), "strength": Vector3(0.62, 0.42, 0.90)},
	"dusk": {"hour": WindowRooms.HOUR["dusk"], "stars": 0.0, "wash": Color(0.95, 0.83, 0.86), "haze": Color(1.0, 0.76, 0.50), "sky_low": Color(0.98, 0.68, 0.50), "sky_high": Color(0.46, 0.46, 0.70),
			"cloud_lit": Color(1.0, 0.74, 0.52), "cloud_shade": Color(0.62, 0.46, 0.58), "swamp_near": Color(0.46, 0.42, 0.42), "swamp_far": Color(0.78, 0.56, 0.44),
			"back_color_top": Color(0.30, 0.32, 0.60), "back_color_bottom": Color(0.96, 0.60, 0.44), "cloud_color_bright": Color(1.0, 0.70, 0.50), "cloud_color_dark": Color(0.70, 0.48, 0.60),
			"hor_color_mix": Color(1.0, 0.76, 0.50, 0.4), "hor_color_add": Color(1.0, 0.7, 0.4, 0.06),
			"sun": Color("ffa25e"), "ambient": Color("a893cc"), "strength": Vector3(0.52, 0.44, 0.80)},
	"night": {"hour": WindowRooms.HOUR["night"], "stars": 1.0, "wash": Color(0.80, 0.86, 1.0), "haze": Color(0.15, 0.20, 0.39), "sky_low": Color(0.12, 0.17, 0.39), "sky_high": Color(0.025, 0.045, 0.17),
			"cloud_lit": Color(0.24, 0.29, 0.46), "cloud_shade": Color(0.12, 0.15, 0.29), "swamp_near": Color(0.08, 0.10, 0.17), "swamp_far": Color(0.14, 0.17, 0.28),
			"back_color_top": Color(0.02, 0.035, 0.15), "back_color_bottom": Color(0.11, 0.16, 0.37), "cloud_color_bright": Color(0.20, 0.25, 0.42), "cloud_color_dark": Color(0.10, 0.13, 0.26),
			"hor_color_mix": Color(0.20, 0.24, 0.38, 0.3), "hor_color_add": Color(0.2, 0.24, 0.38, 0.05),
			"sun": Color("93a4e0"), "ambient": Color("6272b4"), "strength": Vector3(0.10, 0.24, 0.30)},
}

const SKY: Array[String] = ["haze", "sky_low", "sky_high", "cloud_lit", "cloud_shade", "swamp_near", "swamp_far"]
## The night sky itself is tidesend_stars.gdshaderinc (docs/recipes/night-look.md, "Tidesend's night").
const MILKY_WAY := preload("res://assets/sky/milky_way.png")
const MIST := Color(0.96, 0.93, 0.83)
const MIST_NIGHT := Color(0.27, 0.32, 0.48)
const SHOOT_WAIT := Vector2(10.0, 25.0)   ## seconds between shooting stars, at the least and the most
const SHOOT_TWICE := 0.22                ## how often another follows at once
## The water's own colours by day.
const TEA := {"tea_shallow": Color(0.60, 0.46, 0.26), "tea_deep": Color(0.27, 0.25, 0.14), "bank_shade": Color(0.35, 0.38, 0.23), "lap": Color(0.95, 0.91, 0.77)}

static var held := ""   ## a look that the review list holds the whole town to, whatever the story says the time is
var look := "day"
var _town: Node3D
var _sheet := ColorRect.new()
var _now := {}
var _tween: Tween
var _wait := 4.0        ## seconds till the next shooting star
var _shoot := -1.0      ## how far the one in the sky has got; under 0 there is none
var _shoot_secs := 1.0
var _dressed: Material  ## the sky and the tier the stars were last told about
var _tier := -1


## The one a district has, made now if it has none. Next door it stays out of sight until he walks in, as the rest of that district's layers do.
static func of(town: Node3D) -> TownDusk:
	var had := found(town)
	if had != null:
		return had
	var dusk := TownDusk.new(town)
	town.add_child(dusk)
	if bool(town.get("asleep")):
		dusk.visible = false
		(town.get("_tucked") as Array).append(dusk)
	return dusk


static func found(town: Node3D) -> TownDusk:
	var quest := town.get("quest") as DivideQuest
	return quest.tad.dusk if quest != null else town.get_node_or_null("TownDusk") as TownDusk


func _init(town: Node3D) -> void:
	name = "TownDusk"
	_town = town
	layer = -1
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_sheet.material = m
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_now = (LOOKS["day"] as Dictionary).duplicate()
	_sheet.visible = false


func _exit_tree() -> void:
	if not bool(_town.get("asleep")):   # one next door that is put away takes no light with it
		TownEffects.light(Color.WHITE)
		WindowRooms.light(LOOKS["day"]["hour"])


## The district's sky and air, which it has put by while it sleeps (grey_town.gd, _tuck).
func _env() -> Environment:
	var we := _town.get_child(1) as WorldEnvironment
	return we.environment if we.environment != null else we.get_meta("kept") as Environment


## Turns the light to one of LOOKS, over `secs`.
func turn(to: String, secs := 0.0) -> void:
	if _tween != null:
		_tween.kill()
	_tip_camera(to == "night", secs)
	look = to
	var from := _now.duplicate()
	if secs <= 0.0 or not is_inside_tree():
		_mix(1.0, from, LOOKS[to])
		return
	_tween = create_tween()
	_tween.tween_method(_mix.bind(from, LOOKS[to]), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)


func _mix(t: float, from: Dictionary, to: Dictionary) -> void:
	for k: String in to:
		_now[k] = lerp(from[k], to[k], t)
	_sheet.color = _now["wash"]
	_sheet.visible = _now["wash"] != Color.WHITE
	var env := _env()
	var how: Vector3 = _now["strength"]   # the sun, the air, the water
	env.fog_light_color = _now["haze"]
	env.ambient_light_color = _now["ambient"]
	env.ambient_light_energy = how.y
	var sun := _town.get_child(0) as DirectionalLight3D
	sun.light_color = _now["sun"]
	sun.light_energy = how.x
	var water := (_town.get("_water") as MeshInstance3D).material_override as ShaderMaterial
	for m: ShaderMaterial in [env.sky.sky_material, water]:
		for k: String in SKY:
			m.set_shader_parameter(k, _now[k])
	var pond := _town.get("_pond_paint") as ShaderMaterial
	if pond != null:
		for k: String in SKY:
			pond.set_shader_parameter(k, _now[k])
		for k: String in TEA:
			pond.set_shader_parameter(k, Color((_town.POND.get(k, TEA[k]) as Color) * how.z, 1.0))
	for k in Look3DAtmosphere.SKY_LIGHT:   # its sky stands in for the town's own
		(env.sky.sky_material as ShaderMaterial).set_shader_parameter(k, _now[k])
	_town.set("sky_up", _now["stars"])
	var air := _town.get("air") as Look3DAtmosphere
	if air != null:
		air.clear_sky = _now["stars"]
	var dressing := _town.get("dressing") as TownDressing
	if dressing != null and dressing.mist != null:   # it shone white under the stars
		dressing.mist.set_shader_parameter("colour", MIST.lerp(MIST_NIGHT, _now["stars"]))
	_tell_stars()
	var bare := _town.get("_paint_ground") as ShaderMaterial
	if bare != null:   # wet sand lights up under a foot
		bare.set_shader_parameter("stars", _now["stars"])
	var day: Dictionary = LOOKS["day"]
	var high: float = how.x / (day["strength"] as Vector3).x
	if _town.has_method("haze_is"):
		_town.call("haze_is", _now["haze"], day["haze"])
	if not bool(_town.get("asleep")):
		TownEffects.light(Color(_now["sun"].r / day["sun"].r, _now["sun"].g / day["sun"].g, _now["sun"].b / day["sun"].b) * high)
		WindowRooms.light(_now["hour"])
	for k: String in TEA:
		water.set_shader_parameter(k, Color((TEA[k] as Color) * how.z, 1.0))


# --- The stars ------------------------------------------------------------------------------------------------------------------------

## A starry night is worth the top half of the picture, where the camera's own rest shows a strip of it. He can still turn it anywhere.
func _tip_camera(night: bool, secs: float) -> void:
	if night == (look == "night") or _town.get("_pitch") == null:
		return
	var to := deg_to_rad(_town.NIGHT_PITCH if night else _town.PITCH)
	if not night and float(_town.get("_pitch")) >= _town.FLAT:
		return
	if secs <= 0.0 or not is_inside_tree():
		_town.set("_pitch", to)
	else:
		create_tween().tween_property(_town, "_pitch", to, minf(secs, 4.0)).set_trans(Tween.TRANS_SINE).set_delay(0.0 if not night else maxf(secs - 4.0, 0.0))


## Everything that has the night sky in it: the dome, and the water that mirrors it.
func _sky_paints() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = [_env().sky.sky_material as ShaderMaterial]
	out.append((_town.get("_water") as MeshInstance3D).material_override as ShaderMaterial)
	var pond := _town.get("_pond_paint") as ShaderMaterial
	if pond != null:
		out.append(pond)
	return out


func _tell_stars() -> void:
	var paints := _sky_paints()
	_dressed = paints[0]
	_tier = Quality.current()
	for m in paints:
		var dome := m == paints[0]
		m.set_shader_parameter("stars", _now["stars"])
		m.set_shader_parameter("milky_way", MILKY_WAY)
		m.set_shader_parameter("star_depth", 1.0 if _tier > (Quality.Tier.LOW if dome else Quality.Tier.MEDIUM) else 0.0)
		if not dome:
			m.set_shader_parameter("star_mirror", 1.0 if _tier > Quality.Tier.LOW else 0.0)


func _process(delta: float) -> void:
	if _now["stars"] <= 0.0:
		return
	var env := _env()
	if env.sky.sky_material != _dressed or Quality.current() != _tier:   # Look3DAtmosphere came after, or he changed the quality
		_tell_stars()
	if _shoot >= 0.0:
		_shoot += delta / _shoot_secs
		if _shoot >= 1.0:
			_shoot = -1.0
			_wait = randf_range(0.2, 0.7) if randf() < SHOOT_TWICE else randf_range(SHOOT_WAIT.x, SHOOT_WAIT.y)
		for m in _sky_paints():
			m.set_shader_parameter("shoot", _shoot)
	elif _now["stars"] > 0.8:
		_wait -= delta
		if _wait <= 0.0:
			shoot()


## A shooting star, somewhere the camera is looking: most would be behind him otherwise.
func shoot() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ahead := -cam.global_basis.z
	var top := clampf(asin(clampf(ahead.y, -1.0, 1.0)) + deg_to_rad(cam.fov * 0.5), deg_to_rad(11.0), deg_to_rad(65.0))
	var high := top * randf_range(0.7, 0.98)
	var way := (1.0 if randf() < 0.5 else -1.0) * randf_range(0.16, 0.42)
	var turn := atan2(ahead.x, ahead.z) - way * 0.5 + randf_range(-0.4, 0.4)
	var from := _toward(turn, high)
	var to := _toward(turn + way, high * randf_range(0.35, 0.75))
	_shoot = 0.0
	_shoot_secs = randf_range(0.7, 1.2)
	for m in _sky_paints():
		m.set_shader_parameter("shoot_from", from)
		m.set_shader_parameter("shoot_to", to)
		m.set_shader_parameter("shoot", 0.0)


static func _toward(turn: float, high: float) -> Vector3:
	return Vector3(sin(turn) * cos(high), sin(high), cos(turn) * cos(high))
