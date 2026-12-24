class_name LampFlare
extends Node3D
## Pip farts beside a street lamp and it catches (THE-308): a tall green flame and a whumph, one lamp after another as it drifts past
## them. Three in a row and it goes right round the square. He starts it himself, so it happens every time. Pip and Firefly's remarks:
## `lamp_flare_1` and `_2` in lines/road_chat.txt. The noise: tools/music/whumph.py.

const REACH := 9.0              ## metres from him to a lamp that catches
const ROUND := 42.0             ## and when it goes round
const DRIFT := 0.055            ## seconds a metre
const WAIT := 0.55              ## after he squats
const IN_A_ROW := 3
const ROW_S := 9.0              ## no longer than this between them
const BURN := 0.85
const LIGHT := 5.0              ## how bright one is while it burns
const HEAD := 0.3               ## the flame starts this far over the light
const TALL := 2.3
const WHUMPH := preload("res://assets/audio/town/whumph.ogg")
const OUTER := Color("6fdc4e")

var flared := 0                 ## since this scene opened, for the probe
var _host: Node3D
var _farts := 0
var _row := 0
var _since := INF
var _busy := {}                 # lights that are burning now
var _flame := QuadMesh.new()


static func attach(host: Node3D) -> LampFlare:
	var f := LampFlare.new()
	f.name = "LampFlare"
	f._host = host
	host.add_child(f)
	return f


func _ready() -> void:
	_farts = int(_host.get("farts_let"))
	_flame.center_offset = Vector3(0.0, 0.5, 0.0)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/lamp_flame.gdshader")
	_flame.material = skin


func _process(delta: float) -> void:
	_since += delta
	var let: int = _host.get("farts_let")
	if let == _farts:
		return
	_farts = let
	var pip: Node3D = _host.pip_node()
	if pip == null or _host._interior_open or _host._story.busy:
		return
	_row = _row + 1 if _since < ROW_S else 1
	_since = 0.0
	_catch(pip.global_position, _row >= IN_A_ROW, REACH * float(_host.get("fart_size")))


## `round_`: it goes round the square. A bigger fart (TownFart) reaches further by itself.
func _catch(from: Vector3, round_: bool, reach: float) -> void:
	await get_tree().create_timer(WAIT).timeout
	var near := []
	for l: Variant in _host._lamp_lights:
		if is_instance_valid(l) and (l as Node3D).is_inside_tree():
			near.append([Vector2(l.global_position.x - from.x, l.global_position.z - from.z).length(), l])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if near.is_empty() or near[0][0] > reach:
		_row = 0
		return   # nothing by him to catch
	if round_:
		_row = 0
		reach = ROUND
	for e: Array in near:
		if e[0] <= reach:
			get_tree().create_timer(maxf(e[0] * DRIFT, 0.01)).timeout.connect(_flare.bind(weakref(e[1]), 1.5 if round_ else 1.0))
	await get_tree().create_timer(2.4).timeout
	if is_inside_tree() and _host.free_to_chat():
		_host._firefly.chat.call_chat("lamp_flare_2" if round_ else "lamp_flare_1")


func _flare(ref: WeakRef, size: float) -> void:
	var light := ref.get_ref() as OmniLight3D
	if light == null or not light.is_inside_tree() or _busy.has(light):
		return
	_busy[light] = true
	flared += 1
	var flame := MeshInstance3D.new()
	flame.mesh = _flame
	flame.extra_cull_margin = 2.0
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.set_instance_shader_parameter("seed", randf() * TAU)
	add_child(flame)
	flame.global_position = light.global_position + Vector3.UP * HEAD
	var noise := AudioStreamPlayer3D.new()
	noise.stream = WHUMPH
	noise.bus = GameSettings.bus("Effects")
	noise.unit_size = 6.0
	noise.pitch_scale = randf_range(0.88, 1.15)
	flame.add_child(noise)
	noise.play()
	var burn := func(k: float) -> void:
		var up := sin(minf(k * 4.0, 1.0) * PI / 2.0) * (1.0 - smoothstep(0.35, 1.0, k))
		flame.scale = Vector3(maxf(0.35 + 0.65 * up, 0.01), maxf(up, 0.01), 1.0) * Vector3(TALL * 0.8, TALL, 1.0) * size
		if is_instance_valid(light):
			var own: float = _host._look_now["lamp"]
			light.visible = true
			light.light_color = Color("ffb868").lerp(OUTER, up)
			light.light_energy = own + LIGHT * up
	var tween := flame.create_tween()
	tween.tween_method(burn, 0.0, 1.0, BURN * size)
	await tween.finished
	_busy.erase(light)
	flame.hide()
	if is_instance_valid(light):
		var own: float = _host._look_now["lamp"]
		light.light_color = Color("ffb868")
		light.light_energy = own
		light.visible = own > 0.0
	await get_tree().create_timer(0.6).timeout
	flame.queue_free()
