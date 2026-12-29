class_name TownMapHud
extends WorldMapHud
## The minimap and the way into the full map in a town of Tidesend: the same keys, paper and pause-menu row as in
## Wickwater. It stands down while a game or a film has the screen, and while Pip is in the district next door.

var town: Node3D              ## the district this is the map of (grey_town.gd)


func setup_town(of: Node3D, id: String, named: String) -> void:
	town = of
	_pip = of.get("pip") as Node3D
	var ways_out: Array[String] = []
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	for j: Dictionary in of.get("joins"):
		ways_out.append(String(maps["districts"][String(j["to"])]["name"]))
	data = TownMapData.of(of.get("ground") as TownGround, id, named, ways_out)
	(data as TownMapData).town = of
	_build_view([])
	_apply_zoom()
	_follow(true)
	_turn_map(INF)


## Pip is here, walking about, and nothing has taken the screen from him.
func active() -> bool:
	var whole: Node = town.get_parent()
	if whole != null and whole.get("here") != null and whole.get("here") != town:
		return false
	var cam := town.get("cam") as Camera3D
	var folk := town.get("folk") as TownFolk   # no corner map over a scene that is framing itself
	return not bool(town.get("asleep")) and not bool(town.get("held")) and cam != null and cam.current and not (folk != null and folk.cinematic)


func _process(delta: float) -> void:
	var on := active()
	visible = on
	if on != is_in_group(GROUP):   # the pause menu's Map row asks the group
		if on:
			add_to_group(GROUP)
		else:
			remove_from_group(GROUP)
	if on:
		_follow(false)
		_turn_map(delta)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.35
			view.markers = data.quest_markers()
			view.queue_redraw()


func _turn_map(delta: float) -> void:
	var on: bool = GameSettings.value("minimap_turns")
	var ahead := -(town.get("cam") as Camera3D).global_basis.z
	# the camera looks along (sin y, cos y) on the ground, so y - PI puts that at the top
	var to := lerp_angle(view.turn, atan2(ahead.x, ahead.z) - PI, 1.0 - exp(-10.0 * delta)) if on else 0.0
	if on == view.heading_up and absf(angle_difference(view.turn, to)) < 0.001:
		return
	view.heading_up = on
	view.turn = to
	view.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if active():
		super(event)
