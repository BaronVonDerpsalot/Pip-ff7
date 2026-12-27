extends "res://scripts/towns/grey_town.gd"
## Rows of tenements in eight sizes with thin alleyways between, to find out how many triangles a phone or a PC can take (THE-350).
## Debug only: F1, Fights and minigames, "Tenement test". Every block can be climbed. Talk puts up another row; the buttons take one
## away, draw everything in full however far off, and "Find the limit" adds rows by itself until the picture gets slow.
##   godot --headless --path . res://scenes/grey/tenement_test.tscn -- --check    climbs every size and tries to fall off it, PASS or FAIL
##   ... -- --shot=<dir>                                                         pictures (needs a display)

const MODELS := "res://assets/houses/tenement_test/"
const FIELD := Vector2(116, 290)
const EDGE := 18.0           ## metres of bare ground round the rows
const ROWS := 36             ## as many as the field holds
const FIRST := 4
const FRONTS := 1.7          ## metres between the decks of two rows that face each other
const BACKS := 1.4           ## and between two rows back to back
const BETWEEN := 1.5         ## and from the end of one block to the next in its row, at least
const EAVES := 0.4           ## and from roof to roof there: the tall ones lean

var _kinds: Dictionary
var _rows: Array[Node3D] = []
var _counts: Array[Vector2i] = []   ## of each row: blocks, and triangles near to
var _north: Array[float] = [FIELD.y - EDGE]   ## where each row ends, and the next begins
var _in_full := false
var _full_button: Button
var panel: StressPanel


func _town() -> TownGround:
	var g := TownGround.new()
	g._take({"id": "tenement_test", "size": [FIELD.x, FIELD.y], "shapes": [], "ways": [], "pins": [], "houses": [], "start": ""})
	return g


func _build() -> void:
	var field := PlaneMesh.new()
	field.size = FIELD + Vector2(600, 600)
	var flat := MeshInstance3D.new()
	flat.mesh = field
	flat.position = Vector3(FIELD.x * 0.5, TownGround.LAND, FIELD.y * 0.5)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.56, 0.60, 0.45)
	grass.roughness = 1.0
	flat.material_override = grass
	flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flat)
	_land = _solid(flat)
	_edges()
	_houses = PlankHouses.new(ground, MODELS)
	add_child(_houses)
	_kinds = (JSON.parse_string(FileAccess.get_file_as_string(MODELS + "kit.json")) as Dictionary)["models"]
	for i in FIRST:
		add_row()


func _first_step() -> Vector2:
	pip.look.rotation.y = PI
	_yaw = 0.0
	return Vector2(FIELD.x * 0.5, FIELD.y - EDGE + 5.0)


# --- The rows -----------------------------------------------------------------------------------------------------------------

## The next row north. Every other one is turned about, so fronts look at fronts across one alley and backs at backs across the next.
func add_row() -> bool:
	var n := _rows.size()
	if n >= ROWS:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 350 + n
	var row := Node3D.new()
	var about := n % 2 == 1
	var x := EDGE + rng.randf_range(0.0, 5.0)   # where the last block's foot ends, and its roofs
	var roofs := x
	var z := _north[-1] - (0.0 if n == 0 else (BACKS if about else FRONTS))
	var end := z
	var last := ""
	var count := Vector2i.ZERO
	var ids := _kinds.keys()
	for i in ids.size():   # the first rows show every size there is, the tallest and longest among them
		ids[i] = _kinds.keys()[(i + n * 4) % ids.size()]
	while true:
		var id: String = ids[count.x % ids.size()] if n < 2 else ids[rng.randi() % ids.size()]
		if id == last:
			continue
		var box: Array = _kinds[id]["box"]
		var foot := Vector2(-float(box[1]), -float(box[0])) if about else Vector2(box[0], box[1])
		var leans: Array = _kinds[id]["leans"]
		var roof := Vector2(-float(leans[1]), -float(leans[0])) if about else Vector2(leans[0], leans[1])
		var at := Vector3(maxf(x - foot.x, roofs - roof.x), TownGround.LAND, 0.0)
		if at.x + roof.y > FIELD.x - EDGE:
			break
		at.z = z + float(box[2]) if about else z - float(box[3])
		var node := _houses.raise(id, _houses._colour(Vector2(at.x, at.z)), at, PI if about else 0.0)
		_houses.placed.append({"model": id, "skin": _skin_of(node), "c": Vector2(at.x, at.z)})
		node.reparent(row)
		_show_in_full(node, _in_full)
		end = minf(end, z - (float(box[3]) - float(box[2])))
		count += Vector2i(1, int(_kinds[id]["triangles"]))
		x = at.x + foot.y + BETWEEN
		roofs = at.x + roof.y + EAVES
		last = id
	add_child(row)
	_rows.append(row)
	_counts.append(count)
	_north.append(end)
	return true


func take_row() -> void:
	if _rows.size() <= 1:
		return
	(_rows.pop_back() as Node3D).queue_free()
	var gone: Vector2i = _counts.pop_back()
	_north.pop_back()
	_houses.placed.resize(_houses.placed.size() - gone.x)


func _skin_of(block: Node3D) -> String:
	return _houses._skins.find_key((block.get_child(0) as MeshInstance3D).material_override)


## In full: no plainer model far off, so everything in view costs all it can.
func _show_in_full(block: Node3D, on: bool) -> void:
	for i in 2:
		(block.get_child(i) as MeshInstance3D).visibility_range_end = 0.0 if on else PlankHouses.NEAR
	(block.get_child(2) as MeshInstance3D).visible = not on


func set_in_full(on: bool) -> void:
	_in_full = on
	for row in _rows:
		for block in row.get_children():
			_show_in_full(block as Node3D, on)
	_full_button.text = "Far detail: full" if on else "Far detail: plainer"


# --- On screen ----------------------------------------------------------------------------------------------------------------

func _build_words() -> void:
	super()
	_hint.visible = false
	_said.position = Vector2(300, 470)
	panel = StressPanel.new()
	panel.tally = func() -> String: return "%d blocks in %d rows, %s triangles built" % [_blocks_up().x, _rows.size(), StressPanel.short(_blocks_up().y)]
	add_child(panel)
	panel.button("Add a row", _use)
	panel.button("Take a row away", take_row)
	_full_button = panel.button("Far detail: plainer", func() -> void: set_in_full(not _in_full))
	panel.button("Find the limit", find_limit)
	panel.button("Go to The Divide", func() -> void: get_tree().change_scene_to_file("res://scenes/grey/the_divide.tscn"))


func _use() -> void:
	if not add_row():
		say("The field is full.")


func _process(delta: float) -> void:
	_said_t -= delta
	if _said_t <= 0.0:
		_said.text = ""
	if not _auto:
		_follow(delta)


func _blocks_up() -> Vector2i:
	var all := Vector2i.ZERO
	for c in _counts:
		all += c
	return all


## Looks over all the roofs from one row up to a full field, and says where it stopped being smooth and where it got too slow.
func find_limit() -> void:
	if _auto:
		return
	_auto = true
	say("Finding the limit...")
	_said_t = 200.0
	while _rows.size() > 1:
		take_row()
	_look_over()
	var found: String = await panel.find_limit(func() -> bool: return _add_and_look(), func() -> String: return "%d blocks" % _blocks_up().x)
	_auto = false
	_focus = Vector3.INF
	if found != "":
		say("Far detail %s\n%s" % ["in full" if _in_full else "plainer", found])
		_said_t = 600.0


func _add_and_look() -> bool:
	var added := add_row()
	_look_over()
	return added


func _look_over() -> void:
	cam.position = Vector3(FIELD.x * 0.5, TownGround.LAND + 24.0, FIELD.y - EDGE + 26.0)
	cam.look_at(Vector3(FIELD.x * 0.5, TownGround.LAND, (_north[-1] + FIELD.y - EDGE) * 0.5), Vector3.UP)


# --- Checking it --------------------------------------------------------------------------------------------------------------

func _check(_only := "") -> void:
	await _settle()
	var seen := {}
	var one_of_each: Array[Dictionary] = []
	for c in _houses.climbs:
		if not seen.has(c["model"]):
			seen[c["model"]] = true
			one_of_each.append(c)
	_ok(seen.size() == _kinds.size(), "every size stands in the first rows: %d of %d" % [seen.size(), _kinds.size()])
	_houses.climbs = one_of_each
	_check_climbs()
	for n in range(1, _rows.size()):   # along every alley, from one end to the other and round the corners
		var z := _north[n] + (BACKS if n % 2 == 1 else FRONTS) * -0.5
		put_pip(Vector2(EDGE - 3.0, z))
		_ok(_run_along(PackedVector2Array([Vector2(FIELD.x * 0.33, z), Vector2(FIELD.x * 0.66, z), Vector2(FIELD.x - EDGE + 3.0, z)])) > 0.0, "he runs down alley %d" % n)
	var had := _rows.size()
	var tap := InputEventScreenTouch.new()
	tap.position = get_viewport().get_screen_transform() * (panel.buttons.get_child(0) as Control).get_global_rect().get_center()
	tap.pressed = true
	Input.parse_input_event(tap)
	await get_tree().process_frame
	var lift := tap.duplicate() as InputEventScreenTouch
	lift.pressed = false
	Input.parse_input_event(lift)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok(_rows.size() == had + 1, "a finger on the button adds a row")
	take_row()
	_ok(_rows.size() == had, "and one can be taken away")
	for i in ROWS:
		add_row()
	_ok(_north[-1] > EDGE * 0.5, "%d rows fit in the field: %d blocks, %s triangles" % [_rows.size(), _blocks_up().x, StressPanel.short(_blocks_up().y)])
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for v: Array in [["arrive", _first_step(), 0.0], ["fronts", Vector2(FIELD.x * 0.45, _north[2] - FRONTS * 0.5), PI * 0.5], ["backs", Vector2(FIELD.x * 0.6, _north[1] - BACKS * 0.5), -PI * 0.5]]:
		put_pip(v[1])
		_yaw = v[2]
		pip.look.rotation.y = _yaw + PI
		await _settle()
		_follow(1.0, true)
		if not await panel.wait(1.2):
			return
		await _snap(dir, v[0])
	while _rows.size() < 12:
		add_row()
	cam.position = Vector3(FIELD.x * 0.5 - 30.0, 30.0, FIELD.y + 6.0)
	cam.look_at(Vector3(FIELD.x * 0.5, 0, FIELD.y - 50.0), Vector3.UP)
	if not await panel.wait(1.2):
		return
	await _snap(dir, "above")
	get_tree().quit()
