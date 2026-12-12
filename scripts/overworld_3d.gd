extends "res://scripts/world_map_test.gd"
## The 3D overworld for the Rough run (THE-28 look, THE-90 flow): the world-map test's terrain with Pip walking it,
## plus what the flat placeholder (overworld_flat.gd) does: hub squares to enter, story rings that play their scene
## once, Lowmere's cards and the credits. Same flow, same zone names and scenes, so the Rough run can use either.
## Debug menu > "Flat overworld" switches back to the flat one. Look trials stay off: this adds markers and nothing else.
## The spots below are first guesses on the Lake District map (cells, 0-512), a lowland band running east.

const Flat := preload("res://scripts/overworld_flat.gd")

## Where each hub sits on the map, in cells. Snapped to dry land when the map loads.
const HUB_CELLS := {
	"H1": Vector2(90, 92), "H2": Vector2(200, 80), "H3": Vector2(320, 72), "Lowmere": Vector2(440, 84),
}
## Distance in world units at which a hub square or ring is stepped on.
const REACH := 3.0

var _hub_pos := {}
var _zone_pos := {}
var _busy := false
var _rings := {}


func _ready() -> void:
	super._ready()
	_label.visible = false
	for hub: String in HUB_CELLS:
		_hub_pos[hub] = _to_world(_dry_near(HUB_CELLS[hub]))
	# Story rings sit along the road: between the hubs they belong to, in the order the flat map has them.
	var chain := ["H1", "A1", "A2", "A3", "A4", "H2", "B1", "B2", "B3", "B4", "H3", "C1", "C2", "C3", "Lowmere"]
	var last_hub := 0
	for i in chain.size():
		if chain[i] in HUB_CELLS:
			var from := last_hub
			var to := i
			for j in range(from + 1, to):
				var t := float(j - from) / float(to - from)
				var cell := HUB_CELLS[chain[from]].lerp(HUB_CELLS[chain[to]], t) as Vector2
				_zone_pos[chain[j]] = _to_world(_dry_near(cell))
			last_hub = i
	for hub: String in _hub_pos:
		_add_marker(hub, _hub_pos[hub], Color(0.85, 0.3, 0.3), 1.6, true)
	for zone: String in _zone_pos:
		_add_marker(zone, _zone_pos[zone], Color(1, 0.9, 0.3), 1.2, false)
	var at: Vector3 = _hub_pos.get(Playthrough.arrive_marker, _hub_pos["H1"])
	_pip.position = _to_world(_dry_near(_to_cell(at) + Vector2(0, 4)))
	_follow(1.0)


func _add_marker(id: String, at: Vector3, colour: Color, size: float, square: bool) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	if square:
		var box := BoxMesh.new()
		box.size = Vector3(size * 1.6, 0.4, size * 1.6)
		mi.mesh = box
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = size * 0.8
		ring.outer_radius = size
		mi.mesh = ring
	mi.material_override = mat
	mi.position = at + Vector3(0, 0.3, 0)
	add_child(mi)
	_rings[id] = mat
	var label := Label3D.new()
	label.text = id
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 8
	label.position = at + Vector3(0, 3.0, 0)
	add_child(label)


func _physics_process(delta: float) -> void:
	if _busy or ScreenChanger.busy or DialogueBox.is_open(get_tree()):
		_play("pip_idle", 1.0)
		_follow(minf(1.0, delta * 5.0))
		return
	super._physics_process(delta)
	for zone: String in _zone_pos:
		var id: String = Flat.ZONES[zone][1]
		if _near(_zone_pos[zone]):
			if not Playthrough.done(id):
				_run(func() -> void: await Playthrough.play(get_tree(), id))
				return
		(_rings[zone] as StandardMaterial3D).albedo_color = Color(0.3, 0.3, 0.3) if Playthrough.done(id) else Color(1, 0.9, 0.3)
	for hub: String in _hub_pos:
		if _near(_hub_pos[hub]):
			if hub == "Lowmere":
				_run(_lowmere)
			elif Playthrough.arrive_marker != hub or not Playthrough.done("enter:" + hub):
				_run(func() -> void: _enter_hub(hub))
			return
	# Walking off a hub's square lets it be entered again.
	if Playthrough.arrive_marker in _hub_pos and _pip.position.distance_to(_hub_pos[Playthrough.arrive_marker]) > REACH * 2.5:
		Playthrough.arrive_marker = ""


func _near(p: Vector3) -> bool:
	return Vector2(_pip.position.x - p.x, _pip.position.z - p.z).length() < REACH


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
