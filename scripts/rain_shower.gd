class_name RainShower
extends Node3D
## One shower of rain in Wickwater, the first Pip has ever been in: once a game, by day, while the village gets ready for the
## festival, when he has been free to wander for a little while. About a minute: it greys over, pours and clears up. He and
## Firefly have something to say as it starts and as it stops (lines/road_chat.txt), and so do the passers-by.
## Two draws and a tint over the picture. It never comes on Low. Recipe: docs/recipes/rain-shower.md.

const STREAKS := 1400           ## half of them on Medium
const SPLASHES := 90
const SPLASH_LASTS := 0.5
const SPLASH_R := 9.0           ## metres round Pip they land in
const WAIT := 75.0              ## seconds free to wander before it comes
const COMES := 7.0              ## seconds to come on, and to go off
const LASTS := 62.0
const GREY := Color(0.62, 0.70, 0.83)
const DAY: Array[String] = ["morning", "day", "afternoon", "golden"]
const SEEN := "rain_shower"
const SOON := "rain_soon"       ## a review jump sets it: a few seconds' wait
const NOW := "raining"          ## up while it falls, for the passers-by

var amount := 0.0
var _host: Node3D
var _free := 0.0
var _t := -1.0                  ## seconds since it started; under 0 it hasn't
var _said := ""
var _clock := 0.0
var _rain: MultiMeshInstance3D
var _splash: MultiMeshInstance3D
var _born: Array[float] = []
var _tint: ColorRect
var _sound: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


static func attach(host: Node3D) -> RainShower:
	var r := RainShower.new()
	r.name = "RainShower"
	r._host = host
	host.add_child(r)
	return r


func _ready() -> void:
	GameState.clear_flag(NOW)   # a save made in the wet


func _process(delta: float) -> void:
	if _t < 0.0:
		if _due():
			_free += delta
			if _free >= (8.0 if GameState.get_flag(SOON) else WAIT):
				start()
		return
	_t += delta
	_clock += delta
	var falls := _t < LASTS and _weather_allows()
	amount = move_toward(amount, 1.0 if falls else 0.0, delta / COMES)
	if not falls and _t < LASTS:
		_t = LASTS   # broken off: it doesn't come back
	_show()
	if _said == "" and amount > 0.45 and _host.free_to_chat():
		_said = "start"
		_host._firefly.chat.call_chat("rain_starts")
	if _t > LASTS and amount <= 0.0:
		_clear_up()


## Whether it could come now, were he to go on wandering.
func _due() -> bool:
	return not GameState.get_flag(SEEN) and StorySpine.is_open("wk_festival_prep") and not StorySpine.is_done("wk_festival_prep") \
			and Quality.current() != Quality.Tier.LOW and _weather_allows() and _host.free_to_chat() and GameState.get_flag(FireflyFollower.FLAG)


func _weather_allows() -> bool:
	return String(_host.light_now()) in DAY and _host.place_game == null and _host._race.is_empty() and not _host._story.cinema.on \
			and Quality.current() != Quality.Tier.LOW


func start() -> void:
	GameState.set_flag(SEEN)
	GameState.set_flag(NOW)
	_t = 0.0
	_build()


func _clear_up() -> void:
	_t = -1.0
	GameState.clear_flag(NOW)
	for n: Node in [_rain, _splash, _tint.get_parent(), _sound]:
		n.queue_free()
	if _host.free_to_chat():
		_host._firefly.chat.call_chat("rain_stops")


func _build() -> void:
	var quad := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/rain_shower.gdshader")
	quad.material = mat
	_rain = _multi(quad, STREAKS if Quality.current() >= Quality.Tier.HIGH else STREAKS / 2)
	for i in _rain.multimesh.instance_count:
		_rain.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		_rain.multimesh.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 0.42
	var ring := ShaderMaterial.new()
	ring.shader = preload("res://scripts/rain_splash.gdshader")
	ring.set_shader_parameter("lasts", SPLASH_LASTS)
	flat.material = ring
	_splash = _multi(flat, SPLASHES)
	_born.clear()
	for i in SPLASHES:
		_born.append(-_rng.randf() * SPLASH_LASTS)
		_splash.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.DOWN * 100.0))
		_splash.multimesh.set_instance_custom_data(i, Color(-10.0, 0.0, 0.0))
	var layer := CanvasLayer.new()
	layer.layer = -5   # over the village, under the map and the talk
	add_child(layer)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color.WHITE
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_tint.material = mul
	layer.add_child(_tint)
	_sound = AudioStreamPlayer.new()
	var falling := load("res://assets/audio/rooms/rain.ogg") as AudioStreamOggVorbis
	falling.loop = true
	_sound.stream = falling
	_sound.bus = GameSettings.bus("Effects")
	_sound.volume_db = -60.0
	add_child(_sound)
	_sound.play()


func _multi(mesh: Mesh, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)   # it is wherever the camera is
	add_child(mmi)
	return mmi


func _show() -> void:
	(_rain.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("amount", smoothstep(0.25, 1.0, amount))
	_tint.color = Color.WHITE.lerp(GREY, smoothstep(0.0, 0.7, amount))
	_sound.volume_db = linear_to_db(maxf(smoothstep(0.2, 1.0, amount) * 0.7, 0.001))
	(_splash.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("now", _clock)
	var pip: Vector3 = _host.pip_node().position
	for i in SPLASHES:
		if _clock - _born[i] < SPLASH_LASTS:
			continue
		_born[i] = _clock + _rng.randf() * 0.1
		if _rng.randf() > amount * 1.4 - 0.4:
			continue
		var at := Vector2(pip.x, pip.z) + Vector2.from_angle(_rng.randf() * TAU) * SPLASH_R * sqrt(_rng.randf())
		_splash.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, _host._ground_y(at.x, at.y) + RoadGround.LIFT + 0.02, at.y)))
		_splash.multimesh.set_instance_custom_data(i, Color(_born[i], 0.0, 0.0))
