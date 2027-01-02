class_name KartTown
extends Node3D
## The kart race's place in a town drawn on the map tool (THE-357): the starter Pip talks to, the choice before a race, race
## day itself (the gate down, the tide out, whatever stands in the road put away, the grass along it already grown), and
## the winner's flags, which stay up until somebody else wins. The town makes one of these and lends it everything
## (`held`); KartRace is the race. For another town: data/kart/<id>.json, data/kart/<id>_race.json and a node of this.

const NEAR := 4.0
const SMALL := 3.2           ## metres across: anything bigger stays where it is, and the lap goes round it
const EDGE := 0.35           ## metres outside the barriers that are cleared too
const GROW_MS := 14.0        ## of grass a frame, behind the cover

var town: Node3D             ## a grey_town.gd
var course_id := "divide"
var game: KartRace
var memory: KartMemory
var course: KartCourse
var building: KartGarage     ## open, or null
var starting := false
var put_away := 0
var pulled := 0
var _cast := {}
var _at := Vector2.ZERO
var _bare := {}              ## Vector2i, half a metre each -> true inside the barriers
var _hidden: Array[Node3D] = []
var _sunk: Array[Node3D] = []   ## walkways put under the world for the day: the tide shows and hides them itself, so hiding won't do
const SUNK := 1000.0
const COUNTS_SAID := "kart_counts_said"
var _combed := {}            ## MultiMeshInstance3D -> the multimesh it had
var _hut: KartHut
var _ask: CanvasLayer
var _leave: CanvasLayer
var _flags: MultiMeshInstance3D
var _pip_was := Vector3.ZERO
var _fov_was := 46.0
var _freed_was := false
var _tide_was := "mid"
var _won := false            ## this race was finished, so the winner sets the tide


func _ready() -> void:
	name = "KartTown"
	process_priority = 5   # after the race has moved, and after the town
	memory = KartMemory.recall()
	course = KartCourse.read(course_id)
	_cast = JSON.parse_string(FileAccess.get_file_as_string(KartCourse.FOLDER + course_id + "_race.json"))
	_stand_starter()
	_hut = KartHut.new(town, garage(course_id))
	add_child(_hut)
	_fly_flags()
	if resting() != "":
		town.call("set_tide", resting(), true)
		town.call("say", "")


## The water stays where the last winners like it until the next race, unless Pip turns it himself. Nobody has won: "".
func resting() -> String:
	return _cast["sides"][memory.flags]["tide"] if _cast["sides"].has(memory.flags) else ""


## Where the garage stands in this town: {name, at, face}, from its race file.
static func garage(id: String) -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(KartCourse.FOLDER + id + "_race.json")) as Dictionary).get("garage", {})


## Has Tad taught him the hop and drift? Until then he only steers. A save that has the seat has had it.
func drift_taught() -> bool:
	return not town.has_method("tad_home") or [KartGarage.DRIFT, KartGarage.SEAT].any(
			func(flag: String) -> bool: return GameState.get_flag(flag) == true)


## Has Pip been shown round it? Until then the menu and the winnings don't speak of it.
static func garage_known() -> bool:
	return GameState.get_flag(KartGarage.SHOWN_ROUND) == true


## Has Tad fitted the kart to run on what Pip makes (the hole in the seat)? A town with no Tad has it done.
func farts_fitted() -> bool:
	return not town.has_method("tad_home") or GameState.get_flag(KartGarage.SEAT) == true


## Is he home? The town knows; one that doesn't say has it open.
func garage_open() -> bool:
	return not town.has_method("tad_home") or bool(town.call("tad_home"))


func near_garage(at: Vector3) -> bool:
	return _hut.near(at)


## Somebody has said something: it may be the time they give Pip a part (KartParts).
func talked(_id: String) -> void:
	var got := KartParts.from_talk((town.get("folk") as TownFolk).heard)
	if not got.is_empty() and garage_known():
		town.call("say", "For the garage: %s" % KartParts.names(got))


## Into the garage, and back to where he was: `then` is what happens after.
func open_garage(then := Callable()) -> void:
	if building != null or starting or game != null:
		return
	if not garage_open():
		town.call("say", "The doors are shut. There's nobody home.")
		return
	town.set("held", true)
	building = KartGarage.new()
	if town.has_method("tad_not_yet"):
		building.not_yet = town.call("tad_not_yet")
	building.dusk = town.has_method("is_evening") and bool(town.call("is_evening"))
	add_child(building)
	building.rest.connect(func() -> void:
		building.queue_free()
		building = null
		rest())
	building.closed.connect(func() -> void:
		building.queue_free()
		building = null
		if then.is_valid():
			then.call()
		else:
			_let_go_of_town())   # "Keep this kart" is the Talk button too, and Pip is still at the door


## Pip rests in his bed until night, or from night until morning: a look at him lying there, and out into the new light (the user, 2027-01-02).
func rest() -> void:
	var cover := CanvasLayer.new()
	cover.layer = 70
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	add_child(cover)
	var fade := func(to: float, secs: float) -> void:
		var t := create_tween()
		t.tween_property(black, "color:a", to, secs)
		await t.finished
	await fade.call(1.0, 0.5)
	var was_late := TadDay.late()
	var room := TadSecondNight.new()
	add_child(room)
	room.lie_down(was_late)
	await fade.call(0.0, 0.8)
	await room.stay()
	await fade.call(1.0, 1.0)
	if was_late:
		GameState.clear_flag(TidesendDays.LATE)
	else:
		GameState.set_flag(TidesendDays.LATE)
	room.queue_free()
	_show_hour()
	await fade.call(0.0, 1.0)
	cover.queue_free()
	_let_go_of_town()


## The light he comes out to, here and in whatever stands next door.
func _show_hour() -> void:
	var over := town.get_parent()
	if over.has_method("hour_changed"):
		over.call("hour_changed")
	else:
		TownDusk.of(town).turn(TadDay.hour_now())


func near(at: Vector2) -> bool:
	return at.distance_to(_at) < NEAR


# --- The starter, and the choice ------------------------------------------------------------------------------------------------

func _stand_starter() -> void:
	var host: Dictionary = _cast["host"]
	_at = Vector2(host["at"][0], host["at"][1])
	var face := Vector2(host["face"][0], host["face"][1]) - _at
	var ground: TownGround = town.get("ground")
	var y := ground.stand(_at)
	var body := KitCreature.new()
	body.creature = host["creature"]
	body.height = host["height"]
	body.action = "idle"
	body.walking = true
	body.scale = Vector3.ONE * TownCrowd.SCALE
	body.position = Vector3(_at.x, y, _at.y)
	body.rotation.y = atan2(face.x, face.y)
	add_child(body)
	# a chequered flag on a pole beside him, tall enough to see from the gate
	var pole := Node3D.new()
	pole.position = Vector3(_at.x, y, _at.y) + Vector3(face.y, 0, -face.x).normalized() * 0.9
	pole.rotation.y = body.rotation.y
	add_child(pole)
	_block(pole, Vector3(0.09, 4.2, 0.09), Vector3(0, 2.1, 0), Color(0.45, 0.34, 0.24))
	for row in 4:
		for i in 6:
			_block(pole, Vector3(0.26, 0.26, 0.03), Vector3(0.18 + i * 0.26, 4.05 - row * 0.26, 0), Color(0.12, 0.12, 0.14) if (i + row) % 2 == 0 else Color(0.96, 0.95, 0.9))


func _block(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = KartModel.paint(colour)
	mi.position = at
	parent.add_child(mi)


func ask() -> void:
	if _ask != null or building != null or starting or game != null:
		return
	town.set("held", true)
	var say: Dictionary = _cast["say"]
	var open := knows_sides()
	var words: String = say["ask"] if open else say["ask_fun"]
	if not open:
		pass
	elif memory.flags != "" and memory.flags == memory.side:
		words = say["ask_champion"]
	elif memory.flags != "":
		words = say["ask_lost"]
	if open and memory.sided == 0 and GameState.get_flag(COUNTS_SAID) != true:   # the first time it can count
		GameState.set_flag(COUNTS_SAID)
		words = say["ask_counts"]
	_ask = CanvasLayer.new()
	_ask.layer = 60
	add_child(_ask)
	var plate := ColorRect.new()
	plate.color = Color(0.07, 0.06, 0.12, 0.82)
	plate.position = Vector2(410, 130)
	plate.size = Vector2(1100, 850)
	_ask.add_child(plate)
	_label(_ask, String(_cast["host"]["name"]), 40, Rect2(460, 150, 1000, 55), Color(1.0, 0.83, 0.45))
	_label(_ask, words, 40, Rect2(460, 210, 1000, 115), Color(1.0, 0.97, 0.9))
	var rows: Array[Button] = []
	for i in 7:
		var b := Button.new()
		b.theme = UIStyle.menu_theme()
		b.add_theme_font_size_override("font_size", 30)
		b.position = Vector2(510, 330 + i * 91)
		b.size = Vector2(900, 83)
		_ask.add_child(b)
		rows.append(b)
	var sides: Dictionary = _cast["sides"]
	var go := func(side: String) -> void:
		memory.side = side
		memory.keep()
		_close()
		race()
	rows[0].text = "Race for fun"
	rows[0].pressed.connect(go.bind(""))
	for i in sides.size():   # two sides: the next two buttons, shut until he has met them both
		var side: String = sides.keys()[i]
		var b := rows[i + 1]
		b.text = String(sides[side]["button"]) if open else "%s\n%s" % [sides[side]["button"], say["not_met"]]
		var colour := Color(String(sides[side]["colour"])).lightened(0.55)
		for look: String in ["font_color", "font_focus_color", "font_hover_color"]:
			b.add_theme_color_override(look, colour)
		if not open:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(go.bind(side))
	var taught := drift_taught()
	var name_them := func() -> void:
		if taught:
			rows[3].text = "Held drift: %s\n%s" % ["On" if memory.trick else "Off",
					"let go for a push" if memory.trick else "drives like the test drive"]
		rows[4].text = "Easy mode: %s\n%s" % ["On" if MinigameAssist.easy() else "Off", "slower rivals, a hand on the wheel, no spins"]
	name_them.call()
	rows[3].pressed.connect(func() -> void:
		memory.trick = not memory.trick
		memory.keep()
		name_them.call())
	rows[4].pressed.connect(func() -> void:
		MinigameAssist.set_easy(not MinigameAssist.easy(), get_tree())
		name_them.call())
	var no := rows[6]
	if garage_open() and (garage_known() or KartGarage.lesson_due(memory) != ""):
		rows[5].text = "Tad's garage"
		rows[5].pressed.connect(func() -> void:
			_close()
			open_garage(ask))
	else:
		no = rows[5]
		(rows.pop_back() as Button).free()
	if not taught:   # nothing to switch yet: the rows below close up
		var gone := rows[3]
		rows.remove_at(3)
		gone.free()
		for i in range(3, rows.size()):
			rows[i].position.y -= 91.0
	no.text = "Not now"
	no.pressed.connect(func() -> void:
		_close()
		_let_go_of_town())
	var live := rows.filter(func(b: Button) -> bool: return not b.disabled)
	for i in live.size():
		(live[i] as Button).focus_neighbor_bottom = (live[(i + 1) % live.size()] as Button).get_path()
		(live[i] as Button).focus_neighbor_top = (live[(i + live.size() - 1) % live.size()] as Button).get_path()
	var last := sides.keys().find(memory.side)
	rows[last + 1 if open else 0].grab_focus.call_deferred()


## Has Pip heard enough to take a side? The story says (DivideFolk.knows_sides); a town that can't tell says no.
func knows_sides() -> bool:
	var folk: Variant = town.get("folk")
	return folk != null and (folk as Object).has_method("knows_sides") and bool((folk as Object).call("knows_sides"))


## Back to walking, once the press that shut the menu is over: it is the Talk button too, and would open it again.
func _let_go_of_town() -> void:
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if _ask == null and game == null and building == null and not starting:
		town.set("held", false)


func _close() -> void:
	_ask.queue_free()
	_ask = null


func _unhandled_input(event: InputEvent) -> void:
	if _ask == null:
		return
	if MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		_close()
		_let_go_of_town()
	elif event is InputEventKey and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		# the arrows, D-pad and stick move the focus by themselves; W and S don't
		var on := get_viewport().gui_get_focus_owner()
		if on != null and _ask.is_ancestor_of(on):
			get_viewport().set_input_as_handled()
			var side := SIDE_TOP if event.is_action_pressed("move_up") else SIDE_BOTTOM
			(on.get_node(on.get_focus_neighbor(side)) as Control).grab_focus()
	elif MenuNav.is_pick(event):
		# a button takes Enter and Space itself; Talk and the pad's A come here
		var picked := get_viewport().gui_get_focus_owner() as Button
		if picked != null and _ask.is_ancestor_of(picked):
			get_viewport().set_input_as_handled()
			picked.pressed.emit()


func _label(parent: Node, text: String, font_size: int, rect: Rect2, colour: Color) -> void:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	parent.add_child(l)


# --- Race day -------------------------------------------------------------------------------------------------------------------------

## `with`: properties to set on the race first, for tests.
func race(with := {}) -> void:
	if starting or game != null:
		return
	starting = true
	town.set("held", true)
	var cover := CanvasLayer.new()
	cover.layer = 125
	add_child(cover)
	var dark := ColorRect.new()
	dark.color = Color(0.08, 0.07, 0.13)
	dark.size = Vector2(1920, 1080)
	cover.add_child(dark)
	_label(cover, "Putting the barriers up...", 52, Rect2(160, 480, 1600, 140), Color(1.0, 0.97, 0.9))
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var ground: TownGround = town.get("ground")
	var pip: Node3D = town.get("pip")
	var cam: Camera3D = town.get("cam")
	_pip_was = pip.position
	_fov_was = cam.fov
	pip.visible = false
	_freed_was = ground.freed
	_tide_was = ground.tide
	_won = false
	ground.freed = true
	if town.has_method("_set_gate"):
		town.call("_set_gate", 1.0)
	if town.has_method("race_day"):
		town.call("race_day", true)
	town.call("set_tide", "low", true)
	_mark_bare()
	_clear_road()
	await _grow()
	if not is_inside_tree():
		return
	_comb()
	game = KartRace.new()
	game.course_id = course_id
	game.memory = memory
	game.drifts = drift_taught()
	game.tad_home = garage_open() and town.has_method("tad_home")
	game.farts = farts_fitted()
	game.town_ground = func(x: float, z: float) -> float: return ground.stand(Vector2(x, z), -INF)
	game.tide = _tide
	game.turn_tide = _turn_tide
	game.cut_paint = town.get("_paint_ground")
	for k: String in with:
		game.set(k, with[k])
	add_child(game)
	game.enter(self, Transform3D.IDENTITY)
	game.finished_race.connect(func() -> void:
		_won = game.racers[0].side != ""   # for fun: the tide stays as he left it
		_fly_flags())
	GameState.flags.erase("skipped_kart_divide")   # so _back knows whether this go was skipped
	MinigameLink.start_here(get_tree(), "kart_divide", _back)
	_leave = MinigameLink.leave_button(self)
	_film()
	cover.queue_free()
	starting = false
	game.begin()   # the lights wait for the picture


func _tide(delta: float) -> float:
	if delta > 0.0:
		town.call("_tide_tick", delta)
	return (town.get("ground") as TownGround).level


func _turn_tide(to: String, at_once: bool) -> void:
	town.set("tide_time", float(_cast["tide_seconds"]) * 0.9 / (TownGround.LEVELS["high"] - TownGround.LEVELS["low"]))
	town.call("set_tide", to, at_once)


func _process(_delta: float) -> void:
	_hut.open_doors(garage_open())
	if game != null and not starting:
		_film()


## The town's own camera, where the race wants it, and Pip's walking self carried along unseen: the grass, the sounds and
## whatever thins out in front of the camera all go by where he is.
func _film() -> void:
	var cam: Camera3D = town.get("cam")
	var mark := game.camera_mark()
	cam.global_transform = Transform3D(Basis.IDENTITY, mark["position"]).looking_at(mark["look_at"], Vector3.UP)
	cam.fov = mark["fov"]
	(town.get("pip") as Node3D).position = Vector3(game.body.pos.x, game.body.y, game.body.pos.y)
	town.set("_dist", 5.4)


func _back() -> void:
	# A skipped race for a cousin still counts towards Tad's lessons, or a player who always skips never gets them.
	if GameState.get_flag("skipped_kart_divide") == true and game.state != KartGame.State.DONE and game.racers[0].side != "":
		memory.sided += 1
		memory.keep()
	game.exit()
	game.queue_free()
	game = null
	if _leave != null:
		_leave.queue_free()
		_leave = null
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	for n in _sunk:
		if is_instance_valid(n):
			n.position.y += SUNK
	_sunk.clear()
	for mmi: Variant in _combed:
		if is_instance_valid(mmi):
			(mmi as MultiMeshInstance3D).multimesh = _combed[mmi]
	_combed.clear()
	var pip: Node3D = town.get("pip")
	pip.visible = true
	town.set("tide_time", town.get("TIDE_TIME"))
	(town.get("ground") as TownGround).freed = _freed_was   # the gate goes back to how he left it
	if town.has_method("_set_gate"):
		town.call("_set_gate", 1.0 if _freed_was else 0.0)
	if town.has_method("race_day"):
		town.call("race_day", false)
	town.call("set_tide", resting() if _won else _tide_was, true)
	(town.get("cam") as Camera3D).fov = _fov_was
	town.call("put_pip", Vector2(_pip_was.x, _pip_was.z))
	town.call("_follow", 1.0, true)
	# "Skip this game" is chosen with Talk, which would open the race menu again if he walked at once.
	if Input.is_action_pressed("talk") or Input.is_action_just_pressed("talk"):
		_let_go_of_town()
	else:
		town.set("held", false)
	_fly_flags()


func _exit_tree() -> void:
	if game != null:
		game.exit()
		game = null
		MinigameLink.drop()


# --- Clearing the road ---------------------------------------------------------------------------------------------------------------

func _mark_bare() -> void:
	if not _bare.is_empty():
		return
	for lane: KartCourse in [course, course.cut]:
		for i in lane.points.size():
			var side := Vector2(-lane.tangents[i].y, lane.tangents[i].x)
			var u := -lane.halves[i] - EDGE
			while u <= lane.halves[i] + EDGE:
				for on: float in [0.0, 0.5]:
					_bare[Vector2i(((lane.points[i] + side * u + lane.tangents[i] * on) * 2.0).floor())] = true
				u += 0.35


func bare(at: Vector2) -> bool:
	return _bare.has(Vector2i((at * 2.0).floor()))


## Does the line pass over the road anywhere? Its corners can be far either side of it, so every half metre is looked at.
func _crosses(line: Array) -> bool:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := ceili(a.distance_to(b) * 2.0)
		for k in n + 1:
			if bare(a.lerp(b, float(k) / maxf(n, 1.0))):
				return true
	return false


## Crates, lamps, boats and the odd small tree. Houses, the gate and the ground stay.
func _clear_road() -> void:
	put_away = 0
	# A walkway overhead comes down too low at its ends to drive under (the Loft Walk): the whole of it goes for the day.
	var boards: Dictionary = town.get("_way_nodes")
	for w: Dictionary in (town.get("ground") as TownGround).ways:
		if float(w["up"]) > 0.0 and boards.has(w["id"]) and _crosses(w["line"]):
			(boards[w["id"]] as Node3D).position.y -= SUNK
			_sunk.append(boards[w["id"]])
	var houses: Node3D = town.get("_houses")
	for n: Node3D in houses.get_children():
		if not n.visible or not n.has_meta("model") or not bare(Vector2(n.position.x, n.position.z)):
			continue
		var model := String(n.get_meta("model"))
		var tree: bool = model in TownDressing.CYPRESSES or model in TownDressing.OAKS
		var box: AABB = houses.call("mesh", model).get_aabb()
		if tree or maxf(box.size.x, box.size.z) * n.scale.x <= SMALL:
			n.visible = false
			_hidden.append(n)
			put_away += 1


## The grass of the whole lap, before anybody sees it: at racing speed it would come up in front of the kart.
func _grow() -> void:
	var grass: Node = town.get("grass")
	if grass == null or DisplayServer.get_name() == "headless":
		return
	var s := 0.0
	while s < course.length:
		var at := course.point(s)
		while not grass.call("grown", at):
			grass.call("tick", at, int(GROW_MS * 1000.0))
			await get_tree().process_frame
			if not is_inside_tree():
				return
		s += 24.0


## Whatever is drawn by the hundred (grass, reeds, pads, mooring poles) comes out of the road one by one, on a copy.
func _comb() -> void:
	pulled = 0
	for root: Node in [town.get("grass"), town.get("dressing")]:
		if root == null:
			continue
		for c in root.get_children():
			var mmi := c as MultiMeshInstance3D
			if mmi == null or mmi.multimesh == null or _combed.has(mmi):
				continue
			var mm: MultiMesh = null
			for i in mmi.multimesh.instance_count:
				var at := mmi.position + mmi.multimesh.get_instance_transform(i).origin
				if not bare(Vector2(at.x, at.z)) or at.y > TownGround.LAND + 1.8:
					continue
				if mm == null:
					mm = mmi.multimesh.duplicate() as MultiMesh
					_combed[mmi] = mmi.multimesh
					mmi.multimesh = mm
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
				pulled += 1


# --- What winning changes ---------------------------------------------------------------------------------------------------------------

## A flag every few metres along the harbour front, in the colours of the side that won last. None before the first race.
func _fly_flags() -> void:
	if _flags != null:
		_flags.queue_free()
		_flags = null
	if memory.champion == "":
		return
	var colour := Color(String(_cast["pip_colour"]))
	if _cast["sides"].has(memory.flags):
		colour = Color(String(_cast["sides"][memory.flags]["colour"]))
	var ground: TownGround = town.get("ground")
	var at: Array[Transform3D] = []
	var s := 0.0
	while s < course.length:
		for side: float in [-1.0, 1.0]:
			var p := course.point(s) + course.right(s) * side * (course.half_width(s) + 0.7)
			var near_start := absf(wrapf(s - course.start, -course.length * 0.5, course.length * 0.5)) < 46.0
			if (near_start or int(s / 9.0) % 3 == 0) and ground.house_at(p, 0.4) < 0 and (ground.water_at(p) < 0.0):
				var t := course.tangent(s)
				at.append(Transform3D(Basis(Vector3.UP, atan2(t.x, t.y) + PI * 0.5), Vector3(p.x, ground.stand(p, -INF), p.y)))
		s += 9.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _flag(colour)
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	_flags = MultiMeshInstance3D.new()
	_flags.multimesh = mm
	_flags.material_override = KartSet._coloured()
	(_flags.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_flags)


## A pole with a long swallow-tailed flag, 4 m tall.
func _flag(colour: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := Color(0.50, 0.39, 0.28)
	for turn in 4:
		var a := Basis(Vector3.UP, turn * PI * 0.5)
		for q: Vector3 in [Vector3(-0.05, 0, 0.05), Vector3(0.05, 0, 0.05), Vector3(0.05, 4.2, 0.05), Vector3(-0.05, 0, 0.05), Vector3(0.05, 4.2, 0.05), Vector3(-0.05, 4.2, 0.05)]:
			st.set_color(wood)
			st.set_normal(a * Vector3.BACK)
			st.add_vertex(a * q)
	const BITS := 5
	for i in BITS:
		for q: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var x := q.x / BITS
			var dip := 0.32 * maxf(0.0, x - 0.7) / 0.3 * (1.0 if q.y == 0 else -1.0)   # the notch at the end
			st.set_color(colour if i % 2 == 0 else colour.lightened(0.22))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(0.05 + x * 1.5, 4.1 - q.y * 0.95 * (1.0 - x * 0.25) - dip * 0.5, 0.12 * sin(x * 7.0)))
	return st.commit()
