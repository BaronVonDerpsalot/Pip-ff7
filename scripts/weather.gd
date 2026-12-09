extends Node
## Autoload (Weather): one clock and one sky for the whole game. Every screen's ShaderLab (scripts/screen_fx.gd)
## reads it each frame and relights its painting through the shader labs it already has: the mood grade
## (time of day, rain, overcast, fog), the painting layer (rain rings, hollow mist), cloud shadows, wind gusts
## on the swaying pieces, and the strength of the characters' shadows and sun rims. A screen without a
## ShaderLab gets one when it loads, so every screen follows.
##
## Out of the box it changes nothing: the clock stands at midday, which is how every screen is painted, and
## the sky is clear. Start the clock (clock_running) or call set_weather() to change it. F7 opens a debug
## panel for both while the game runs (debug builds only).
##
## A screen pinned to its own time (a night camp, say) keeps it: see ScreenFX.time_source.

## The weathers set_weather() knows, each a set of targets for the values below.
enum Kind { CLEAR, CLOUDY, OVERCAST, RAIN, STORM, FOG }
const KIND_NAMES: Array[String] = ["Clear", "Cloudy", "Overcast", "Rain", "Storm", "Fog"]
const PRESETS := {
	Kind.CLEAR: {"rain": 0.0, "fog": 0.0, "overcast": 0.0, "clouds": 0.0, "wind": 0.0},
	Kind.CLOUDY: {"rain": 0.0, "fog": 0.0, "overcast": 0.15, "clouds": 0.6, "wind": 0.4},
	Kind.OVERCAST: {"rain": 0.0, "fog": 0.1, "overcast": 0.75, "clouds": 0.0, "wind": 0.2},
	Kind.RAIN: {"rain": 0.7, "fog": 0.15, "overcast": 0.8, "clouds": 0.0, "wind": 0.5},
	Kind.STORM: {"rain": 1.0, "fog": 0.25, "overcast": 1.0, "clouds": 0.0, "wind": 1.0},
	Kind.FOG: {"rain": 0.0, "fog": 0.8, "overcast": 0.5, "clouds": 0.0, "wind": 0.0},
}

## Hour of the day, 0 to 24. Midday (12) is how the paintings look.
@export_range(0.0, 24.0, 0.05) var hour := 12.0:
	set(v):
		hour = fposmod(v, 24.0)
## Whether the clock moves on its own, one game day every day_minutes real minutes.
@export var clock_running := false
@export_range(0.5, 120.0) var day_minutes := 12.0
## Picks a new weather now and then by itself, every few game hours.
@export var auto_weather := false
## Real seconds a change of weather takes to roll in.
@export_range(0.0, 60.0) var change_seconds := 6.0

@export_group("Now")
## The current weather's values, 0 to 1. set_weather() eases them toward a preset; set them directly to mix
## your own.
@export_range(0.0, 1.0) var rain := 0.0
@export_range(0.0, 1.0) var fog := 0.0
## Grey, shadowless light: the sun behind cloud.
@export_range(0.0, 1.0) var overcast := 0.0
## Drifting cloud shadows (broken cloud, the sun still out between them).
@export_range(0.0, 1.0) var clouds := 0.0
## Wind gusts rolling through the reeds and fronds.
@export_range(0.0, 1.0) var wind := 0.0

## The weather last asked for.
var kind := Kind.CLEAR
signal weather_changed(kind: Kind)

## How time_of_day (ScreenFX: 0 painted, 0.5 golden evening, 1 night) follows the hour. Dawn borrows the
## evening's warm light on the way up.
const TIME_CURVE: Array[Vector2] = [
	Vector2(0.0, 1.0), Vector2(4.5, 1.0), Vector2(5.5, 0.62), Vector2(6.5, 0.4), Vector2(8.0, 0.0),
	Vector2(16.0, 0.0), Vector2(17.5, 0.2), Vector2(19.0, 0.5), Vector2(20.3, 0.82), Vector2(21.3, 1.0),
	Vector2(24.0, 1.0),
]

var _tween: Tween
var _next_auto := 0.0  # game hours until auto_weather picks again


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_tree().scene_changed.connect(_on_scene_changed)
	_on_scene_changed.call_deferred()
	if OS.is_debug_build():
		var panel := preload("res://scripts/weather_debug.gd").new()
		panel.name = "Debug"
		add_child(panel)


func _process(delta: float) -> void:
	if not clock_running:
		return
	var hours := delta * 24.0 / (day_minutes * 60.0)
	hour += hours
	if auto_weather:
		_next_auto -= hours
		if _next_auto <= 0.0:
			_next_auto = randf_range(2.0, 6.0)
			set_weather(_pick_weather())


## Eases the weather toward one of the presets over seconds (change_seconds if negative; 0 is at once).
func set_weather(to: Kind, seconds := -1.0) -> void:
	kind = to
	if seconds < 0.0:
		seconds = change_seconds
	if _tween != null:
		_tween.kill()
	var target: Dictionary = PRESETS[to]
	if seconds <= 0.0:
		for key: String in target:
			set(key, target[key])
	else:
		_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for key: String in target:
			_tween.tween_property(self, key, target[key], seconds)
	weather_changed.emit(to)


## The mood grade's time_of_day for the current hour: 0 painted daylight, 0.5 golden evening, 1 night.
func time_of_day() -> float:
	return time_of_day_at(hour)


static func time_of_day_at(h: float) -> float:
	for i in range(1, TIME_CURVE.size()):
		var b := TIME_CURVE[i]
		if h <= b.x:
			var a := TIME_CURVE[i - 1]
			return lerpf(a.y, b.y, smoothstep(a.x, b.x, h))
	return TIME_CURVE[-1].y


## How much direct sunlight there is (0 to 1): full by day under a clear sky, gone at night or under cloud.
## Shadows, sun rims and cloud shadows scale with it.
func sun() -> float:
	return sun_for(time_of_day())


func sun_for(t: float) -> float:
	var daylight := 1.0 - smoothstep(0.35, 0.9, t)
	return daylight * (1.0 - 0.85 * overcast)


## "06:30" for the current hour.
func clock_text() -> String:
	var minutes := int(hour * 60.0) % (24 * 60)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _pick_weather() -> Kind:
	# Mostly fair, sometimes not; never the same twice running.
	var bag: Array[Kind] = [Kind.CLEAR, Kind.CLEAR, Kind.CLEAR, Kind.CLOUDY, Kind.CLOUDY, Kind.OVERCAST,
			Kind.RAIN, Kind.STORM, Kind.FOG]
	bag.erase(kind)
	return bag.pick_random()


## Every Screen follows the weather: one without a ShaderLab gets one (all its own toggles off).
func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	if not scene is Screen:
		return
	for child in scene.get_children():
		if child is ScreenFX:
			return
	var lab := ScreenFX.new()
	lab.name = "ShaderLab"
	scene.add_child(lab)
