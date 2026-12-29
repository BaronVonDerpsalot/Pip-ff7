class_name TownDusk
extends CanvasLayer
## Evening and night over a Tidesend town (THE-362): the sky's, the sun's and the water's own colours, and a thin sheet of colour multiplied over the
## whole picture, under every word on the screen, for Pip and everybody else, who are painted without light. The sheet is kept thin so that a lit
## window can still be yellow. No clock turns it: whoever tells the story does.

const LOOKS := {
	"day": {"stars": 0.0, "wash": Color.WHITE, "haze": Color(0.93, 0.89, 0.77), "sky_low": Color(0.80, 0.86, 0.80), "sky_high": Color(0.47, 0.67, 0.73),
			"cloud_lit": Color(1.0, 0.965, 0.88), "cloud_shade": Color(0.79, 0.80, 0.80), "swamp_near": Color(0.66, 0.70, 0.57), "swamp_far": Color(0.80, 0.81, 0.69),
			"back_color_top": Color(0.12, 0.40, 0.66), "back_color_bottom": Color(0.34, 0.75, 0.92), "cloud_color_bright": Color.WHITE, "cloud_color_dark": Color(0.8, 0.9, 1.0),
			"hor_color_mix": Color(1, 1, 1, 0.125), "hor_color_add": Color(1, 1, 1, 0.125),
			"sun": Color("ffe6bb"), "ambient": Color("e6e4f0"), "strength": Vector3(0.60, 0.42, 1.0)},
	"dusk": {"stars": 0.0, "wash": Color(0.95, 0.83, 0.86), "haze": Color(1.0, 0.76, 0.50), "sky_low": Color(0.98, 0.68, 0.50), "sky_high": Color(0.46, 0.46, 0.70),
			"cloud_lit": Color(1.0, 0.74, 0.52), "cloud_shade": Color(0.62, 0.46, 0.58), "swamp_near": Color(0.46, 0.42, 0.42), "swamp_far": Color(0.78, 0.56, 0.44),
			"back_color_top": Color(0.30, 0.32, 0.60), "back_color_bottom": Color(0.96, 0.60, 0.44), "cloud_color_bright": Color(1.0, 0.70, 0.50), "cloud_color_dark": Color(0.70, 0.48, 0.60),
			"hor_color_mix": Color(1.0, 0.76, 0.50, 0.4), "hor_color_add": Color(1.0, 0.7, 0.4, 0.06),
			"sun": Color("ffa25e"), "ambient": Color("a893cc"), "strength": Vector3(0.52, 0.44, 0.80)},
	"night": {"stars": 1.0, "wash": Color(0.80, 0.86, 1.0), "haze": Color(0.20, 0.24, 0.38), "sky_low": Color(0.20, 0.25, 0.42), "sky_high": Color(0.07, 0.09, 0.22),
			"cloud_lit": Color(0.24, 0.29, 0.46), "cloud_shade": Color(0.12, 0.15, 0.29), "swamp_near": Color(0.08, 0.10, 0.17), "swamp_far": Color(0.14, 0.17, 0.28),
			"back_color_top": Color(0.05, 0.07, 0.19), "back_color_bottom": Color(0.16, 0.21, 0.38), "cloud_color_bright": Color(0.20, 0.25, 0.42), "cloud_color_dark": Color(0.10, 0.13, 0.26),
			"hor_color_mix": Color(0.20, 0.24, 0.38, 0.3), "hor_color_add": Color(0.2, 0.24, 0.38, 0.05),
			"sun": Color("93a4e0"), "ambient": Color("6272b4"), "strength": Vector3(0.10, 0.24, 0.30)},
}

const SKY: Array[String] = ["haze", "sky_low", "sky_high", "cloud_lit", "cloud_shade", "swamp_near", "swamp_far"]
## The water's own colours by day.
const TEA := {"tea_shallow": Color(0.60, 0.46, 0.26), "tea_deep": Color(0.27, 0.25, 0.14), "bank_shade": Color(0.35, 0.38, 0.23), "lap": Color(0.95, 0.91, 0.77)}

var look := "day"
var _town: Node3D
var _sheet := ColorRect.new()
var _now := {}
var _tween: Tween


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
	TownEffects.light(Color.WHITE)


## Turns the light to one of LOOKS, over `secs`.
func turn(to: String, secs := 0.0) -> void:
	if _tween != null:
		_tween.kill()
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
	var env := (_town.get_child(1) as WorldEnvironment).environment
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
	(env.sky.sky_material as ShaderMaterial).set_shader_parameter("stars", _now["stars"])
	var day: Dictionary = LOOKS["day"]
	var high: float = how.x / (day["strength"] as Vector3).x
	TownEffects.light(Color(_now["sun"].r / day["sun"].r, _now["sun"].g / day["sun"].g, _now["sun"].b / day["sun"].b) * high)
	for k: String in TEA:
		water.set_shader_parameter(k, Color((TEA[k] as Color) * how.z, 1.0))
