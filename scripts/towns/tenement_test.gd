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
const SMOOTH := 55.0         ## frames a second
const PLAYABLE := 30.0

var _kinds: Dictionary
var _rows: Array[Node3D] = []
var _counts: Array[Vector2i] = []   ## of each row: blocks, and triangles near to
var _north: Array[float] = [FIELD.y - EDGE]   ## where each row ends, and the next begins
var _in_full := false
var _numbers: Label
var _full_button: Button
var _panel: Control
var _frames := 0
var _since := 0.0
var _slowest := 0.0
var _fps := 0.0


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
	var layer := _hint.get_parent()
	_hint.visible = false
	_numbers = _words(layer, 34, Rect2(40, 30, 900, 420))
	_numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_said.position = Vector2(300, 470)
	_panel = VBoxContainer.new()
	_panel.position = Vector2(1440, 30)
	_panel.add_theme_constant_override("separation", 12)
	layer.add_child(_panel)
	_button("Add a row", func() -> void: _use())
	_button("Take a row away", take_row)
	_full_button = _button("Far detail: plainer", func() -> void: set_in_full(not _in_full))
	_button("Find the limit", find_limit)
	_button("Go to The Divide", func() -> void: get_tree().change_scene_to_file("res://scenes/grey/the_divide.tscn"))


func _button(text: String, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE   # or the pad's Talk would press it
	b.custom_minimum_size = Vector2(440, 74)
	b.add_theme_font_override("font", UIStyle.menu_font())
	b.add_theme_font_size_override("font_size", 34)
	b.pressed.connect(does)
	_panel.add_child(b)
	return b


func _use() -> void:
	if not add_row():
		say("The field is full.")


func _process(delta: float) -> void:
	_said_t -= delta
	if _said_t <= 0.0:
		_said.text = ""
	if not _auto:
		_follow(delta)
	_frames += 1
	_since += delta
	_slowest = maxf(_slowest, delta)
	if _since >= 0.5:
		_fps = _frames / _since
		_numbers.text = _report(_slowest)
		_frames = 0
		_since = 0.0
		_slowest = 0.0


func _blocks_up() -> Vector2i:
	var all := Vector2i.ZERO
	for c in _counts:
		all += c
	return all


func _drawn() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _report(slowest: float) -> String:
	var all := _blocks_up()
	var drawn := _drawn()
	var mb := 1.0 / 1048576.0
	return "%d frames a second, slowest %d ms\n%s triangles drawn, %d draw calls\nVideo memory %d MB (pictures %d, models %d)\n%d blocks in %d rows, %s triangles built" % [
			roundi(_fps), roundi(slowest * 1000.0), _short(drawn.x), drawn.y,
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) * mb),
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) * mb),
			roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) * mb),
			all.x, _rows.size(), _short(all.y)]


func _short(n: int) -> String:
	return "%.2f million" % (n / 1e6) if n >= 1000000 else "%d thousand" % roundi(n / 1000.0)


## Looks over all the roofs from one row up to a full field, and says where it stopped being smooth and where it got too slow.
func find_limit() -> void:
	if _auto:
		return
	_auto = true
	_panel.visible = false
	while _rows.size() > 1:
		take_row()
	var smooth := ""
	var playable := ""
	var fps := 0.0
	var full := false
	var slow := 0
	while not full:
		say("Finding the limit...")
		var far := _north[-1]
		cam.position = Vector3(FIELD.x * 0.5, TownGround.LAND + 24.0, FIELD.y - EDGE + 26.0)
		cam.look_at(Vector3(FIELD.x * 0.5, TownGround.LAND, (far + FIELD.y - EDGE) * 0.5), Vector3.UP)
		if not await _wait(0.7):   # let the new row's first slow frames go by
			return
		var from := Engine.get_process_frames()
		var t := Time.get_ticks_usec()
		if not await _wait(1.5):
			return
		fps = (Engine.get_process_frames() - from) * 1e6 / (Time.get_ticks_usec() - t)
		var drawn := _drawn()
		var line := "%s triangles, %d draw calls, %d blocks (%d a second)" % [_short(drawn.x), drawn.y, _blocks_up().x, roundi(fps)]
		print("LIMIT rows %d: %s" % [_rows.size(), line])
		if fps >= SMOOTH:
			smooth = line
		if fps >= PLAYABLE:
			playable = line
		slow = slow + 1 if fps < PLAYABLE * 0.85 else 0
		if slow == 2:   # one slow row can be the phone busy with something else
			break
		full = not add_row()
	_auto = false
	_panel.visible = true
	_focus = Vector3.INF
	say("Far detail %s\nSmooth up to: %s\nPlayable up to: %s%s" % ["in full" if _in_full else "plainer", smooth if smooth != "" else "never", playable if playable != "" else "never",
			"\nThe field was full before it got slow." if full else ""])
	_said_t = 600.0


## False if the scene was left meanwhile.
func _wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree()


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
	tap.position = get_viewport().get_screen_transform() * (_panel.get_child(0) as Control).get_global_rect().get_center()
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
	_ok(_north[-1] > EDGE * 0.5, "%d rows fit in the field: %d blocks, %s triangles" % [_rows.size(), _blocks_up().x, _short(_blocks_up().y)])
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
		if not await _wait(1.2):
			return
		await _snap(dir, v[0])
	while _rows.size() < 12:
		add_row()
	cam.position = Vector3(FIELD.x * 0.5 - 30.0, 30.0, FIELD.y + 6.0)
	cam.look_at(Vector3(FIELD.x * 0.5, 0, FIELD.y - 50.0), Vector3.UP)
	if not await _wait(1.2):
		return
	await _snap(dir, "above")
	get_tree().quit()
