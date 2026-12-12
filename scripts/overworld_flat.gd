extends Node2D
## The flat placeholder overworld (THE-90): a plain map joining the hubs, drawn in code. Pip is a dot, hubs are
## squares, story zones (the chokepoints) are rings that play their placeholder scene once when he walks in.
## Walk east; step on a hub square to enter that hub, and on Lowmere to play the last cards and roll the credits.
## The 3D world map replaces this scene: change `overworld_scene` in lines/playthrough_map.txt.

const HUBS := {"H1": Vector2(300, 600), "H2": Vector2(1800, 520), "H3": Vector2(3300, 440), "Lowmere": Vector2(4600, 600)}
const ZONES := {
	"A1": [Vector2(600, 570), "ph_ow_a1_map_reveal"], "A2": [Vector2(900, 620), "ph_ow_a2_signpost"],
	"A3": [Vector2(1200, 540), "ph_ow_a3_wrong_lights"], "A4": [Vector2(1500, 590), "ph_ow_a4_first_sight_stilts"],
	"B1": [Vector2(2100, 500), "ph_ow_b1_far_sluice"], "B2": [Vector2(2400, 560), "ph_ow_b2_mud_to_grass"],
	"B3": [Vector2(2700, 470), "ph_ow_b3_terraces"], "B4": [Vector2(3000, 520), "ph_ow_b4_grey_tunnel"],
	"C1": [Vector2(3600, 480), "ph_h4_road_down"], "C2": [Vector2(3900, 560), "ph_ow_c2_swirl_meadow"],
	"C3": [Vector2(4250, 520), "ph_h4_hes_waiting"],
}
const SPEED := 420.0
const RUN := 800.0

var pip := Vector2.ZERO
var _busy := false
var _cam: Camera2D


func _ready() -> void:
	pip = HUBS.get(Playthrough.arrive_marker, HUBS["H1"]) + Vector2(0, 90)
	_cam = Camera2D.new()
	add_child(_cam)
	_cam.make_current()
	var label := Label.new()
	label.text = "Placeholder overworld"
	label.position = Vector2(20, 20)
	var layer := CanvasLayer.new()
	layer.add_child(label)
	add_child(layer)
	RenderingServer.set_default_clear_color(Color(0.36, 0.5, 0.33))
	queue_redraw()


func _process(delta: float) -> void:
	if _busy or ScreenChanger.busy or DialogueBox.is_open(get_tree()):
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := RUN if Input.is_action_pressed("run_toggle") else SPEED
	pip += dir * speed * delta
	pip = pip.clamp(Vector2(0, 150), Vector2(4900, 1000))
	_cam.position = pip
	queue_redraw()
	for zone: String in ZONES:
		var z: Array = ZONES[zone]
		if pip.distance_to(z[0]) < 70 and not Playthrough.done(z[1]):
			_run(func() -> void: await Playthrough.play(get_tree(), z[1]))
			return
	for hub: String in HUBS:
		if pip.distance_to(HUBS[hub]) < 70:
			if hub == "Lowmere":
				_run(_lowmere)
			elif Playthrough.arrive_marker != hub or not Playthrough.done("enter:" + hub):
				_run(func() -> void: _enter_hub(hub))
			return
	# Walking off a hub's square lets it be entered again.
	if pip.distance_to(HUBS.get(Playthrough.arrive_marker, Vector2(-9999, 0))) > 160:
		Playthrough.arrive_marker = ""


func _run(job: Callable) -> void:
	_busy = true
	await job.call()
	_busy = false


func _enter_hub(hub: String) -> void:
	var screen := Playthrough.hub_screen(hub)
	if screen.ends_with("/.tscn"):
		return
	GameState.set_flag("enter:" + hub)
	Playthrough.arrive_marker = hub
	ScreenChanger.go(screen, &"")
	await ScreenChanger.arrived


func _lowmere() -> void:
	for id in Playthrough.scenes_at("lowmere"):
		await Playthrough.play(get_tree(), id)
	get_tree().change_scene_to_file("res://scenes/credits.tscn")


func _draw() -> void:
	var path := PackedVector2Array([HUBS["H1"]])
	for z: String in ZONES:
		path.append(ZONES[z][0])
		if z == "A4":
			path.append(HUBS["H2"])
		elif z == "B4":
			path.append(HUBS["H3"])
	path.append(HUBS["Lowmere"])
	draw_polyline(path, Color(0.7, 0.6, 0.4), 70.0)
	var font := ThemeDB.fallback_font
	for hub: String in HUBS:
		draw_rect(Rect2(HUBS[hub] - Vector2(60, 60), Vector2(120, 120)), Color(0.8, 0.3, 0.3))
		draw_string(font, HUBS[hub] + Vector2(-60, -75), hub, HORIZONTAL_ALIGNMENT_CENTER, 120, 32)
	for z: String in ZONES:
		var done := Playthrough.done(ZONES[z][1])
		draw_arc(ZONES[z][0], 60, 0, TAU, 32, Color(0.3, 0.3, 0.3) if done else Color(1, 0.9, 0.3), 6.0)
		draw_string(font, ZONES[z][0] + Vector2(-30, -75), z, HORIZONTAL_ALIGNMENT_CENTER, 60, 28)
	draw_circle(pip, 24, Color(0.95, 0.75, 0.55))
	draw_circle(pip + Vector2(0, -4), 8, Color(0.2, 0.15, 0.1))
