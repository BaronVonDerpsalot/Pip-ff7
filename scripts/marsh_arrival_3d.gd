class_name MarshArrival3D
extends PrologueOverworld
## The game's first playable moment after the fakeout (THE-88): Pip lands in a misty 3D marsh bowl, can run about,
## and the first-land lines play. Walking into the glow at the far end of the bowl hands on to the painted marsh
## (`NEXT_SCENE`). A greybox on the Prologue overworld's land: the jokes and the RunPod cutscene come next.
## No gate, no Wickwater houses and no Firefly (she catches up later in the Prologue).

const NEXT_SCENE := "res://scenes/screens/m1_arrival_morning_01.tscn"
const FIRST_LAND := "pr_first_land"
const EXIT_Z := -30.0
const EXIT_REACH := 3.6


func _build_environment() -> void:
	super()
	for child in get_children():
		if child is WorldEnvironment:
			var env := (child as WorldEnvironment).environment
			# A cold, damp morning: pale mist instead of the overworld's golden afternoon.
			env.fog_light_color = Color(0.74, 0.82, 0.78)
			env.fog_density = 0.028
			env.fog_sun_scatter = 0.1
			env.ambient_light_energy = 0.7
			var sky := env.sky.sky_material as ProceduralSkyMaterial
			sky.sky_top_color = Color(0.45, 0.62, 0.66)
			sky.sky_horizon_color = Color(0.82, 0.88, 0.84)
			sky.ground_horizon_color = Color(0.82, 0.88, 0.84)
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).light_color = Color(0.92, 0.95, 0.88)
			(child as DirectionalLight3D).light_energy = 0.8


## The far end is a soft glow in the reeds, not a gate.
func _build_gate() -> void:
	var glow := OmniLight3D.new()
	glow.name = "ExitGlow"
	glow.position = _on_ground(road_x(EXIT_Z), EXIT_Z) + Vector3(0, 2.0, 0)
	glow.light_color = Color(1.0, 0.9, 0.6)
	glow.light_energy = 2.2
	glow.omni_range = 12.0
	add_child(glow)


## No Firefly yet: an empty node keeps the base class's follow code happy.
func _build_firefly() -> void:
	_firefly = Node3D.new()
	_firefly.name = "Firefly"
	_firefly.visible = false
	add_child(_firefly)


func at_gate() -> bool:
	return Vector2(_pip.position.x - road_x(EXIT_Z), _pip.position.z - EXIT_Z).length() < EXIT_REACH


## The first-land lines, once per run; the painted arrival then skips them (same beat id).
func _intro_beat() -> void:
	if not Prologue.active() or Prologue.done(FIRST_LAND):
		return
	await get_tree().create_timer(0.8).timeout
	while ScreenChanger.busy or DialogueBox.is_open(get_tree()):
		await get_tree().process_frame
	var box := DialogueBox.open(get_tree(), FIRST_LAND, true, LINES)
	if box == null:
		return
	GameState.set_flag("beat:" + FIRST_LAND)
	_busy = true
	await box.finished
	_busy = false


func _enter_wickwater() -> void:
	_busy = true
	ScreenChanger.go(NEXT_SCENE, &"")
	await ScreenChanger.arrived
	_busy = false
