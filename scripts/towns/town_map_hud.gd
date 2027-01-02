class_name TownMapHud
extends WorldMapHud
## The minimap and the way into the full map in a town of Tidesend: the same keys, paper and pause-menu row as in
## Wickwater. It stands down while a game or a film has the screen, and while Pip is in the district next door.

var town: Node3D              ## the district this is the map of (grey_town.gd)


var strip := QuestStrip.new() ## what to do now, and what else he has taken on


func setup_town(of: Node3D, id: String, named: String) -> void:
	town = of
	var way := TownTrail.new(of, id, self)
	of.set("way", way)
	of.add_child(way)
	_pip = of.get("pip") as Node3D
	var ways_out: Array[String] = []
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	for j: Dictionary in of.get("joins"):
		ways_out.append(String(maps["districts"][String(j["to"])]["name"]))
	data = TownMapData.of(of.get("ground") as TownGround, id, named, ways_out)
	(data as TownMapData).town = of
	_build_view([])
	add_child(strip)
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
	return not bool(town.get("asleep")) and not bool(town.get("held")) and cam != null and cam.current and not (folk != null and folk.cinematic) and get_tree().get_first_node_in_group(ShopView.GROUP) == null


func _process(delta: float) -> void:
	var on := active()
	visible = on
	if on != is_in_group(GROUP):   # the pause menu's Map row asks the group
		if on:
			add_to_group(GROUP)
		else:
			remove_from_group(GROUP)
	if on:
		_hush()
		_follow(false)
		_turn_map(delta)
		(data as TownMapData).visit(Vector2(_pip.position.x, _pip.position.z))
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.35
			view.markers = data.quest_markers()
			view.finds = data.finds()
			var way := town.get("way") as TownTrail
			view.trail = way.trail
			(data as TownMapData).ferry_leg = way.ferry_leg()
			var guide_ := (data as TownMapData)._guide()
			var now := {"text": "", "where": "", "others": [] as Array[String]} if guide_ == null else guide_.lines()
			now = way.told(now)
			strip.tell(now["text"], now["where"], now["others"], CORNER + MINI.y + WorldMapView.PLATE_DROP + 14.0 if view.visible else 18.0)
			view.queue_redraw()


## No slip of paper over a talk.
func _hush() -> void:
	var folk := town.get("folk") as TownFolk
	strip.modulate.a = 0.0 if folk != null and (folk.talking or folk.away) else 1.0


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
