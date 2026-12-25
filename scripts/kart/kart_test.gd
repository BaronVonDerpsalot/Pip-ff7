extends Node3D
## The kart test drive's front page (THE-336): pick the grey-box lap or the lap on Wickwater's real streets, drive it,
## hold Esc or B to come back here. A debug scene (F1, Minigames), and the whole of the phone's kart test build.
## The town is loaded with a run of its own, so nothing here touches the player's: the run and the save folder are put
## aside first and brought back on the way out.

const TOWN := "res://scenes/wickwater_3d.tscn"
const SANDBOX := "user://kart_test"
const COVERED_SLICE_MS := 40.0
const LOAD_MAX := 90.0
const GRASS_MAX := 30.0
const COURSES: Array[Array] = [
	["grey_lap", "Grey-box lap", "Open and fast: a hill, a hairpin and a jump."],
	["market", "Market streets", "Wickwater's own streets, barricaded. Takes a little while to load."],
]

var game: KartGame
var autopilot := false
var loading := false
var _kept := {}
var _host: Node3D           # the arena, or the town
var _menu: CanvasLayer
var _rows: Array[Button] = []
var _cover: CanvasLayer
var _cover_words: Label
var _leave: CanvasLayer


func _ready() -> void:
	_build_menu()
	_build_cover()
	_build_leave()
	_show_menu()


func _build_menu() -> void:
	_menu = CanvasLayer.new()
	_menu.layer = 60
	add_child(_menu)
	var sky := ColorRect.new()
	sky.color = Color(0.16, 0.2, 0.3)
	sky.size = Vector2(1920, 1080)
	_menu.add_child(sky)
	_words(_menu, "Kart test drive", 84, Rect2(160, 110, 1600, 110))
	_words(_menu, "Three laps against the clock. The card at the end says how the frame rate did.", 36, Rect2(160, 225, 1600, 60))
	var y := 350.0
	for c: Array in COURSES:
		var b := Button.new()
		b.theme = UIStyle.menu_theme()
		b.text = "%s\n%s" % [c[1], c[2]]
		b.add_theme_font_size_override("font_size", 40)
		b.position = Vector2(360, y)
		b.size = Vector2(1200, 170)
		b.pressed.connect(drive.bind(String(c[0])))
		_menu.add_child(b)
		_rows.append(b)
		y += 210.0
	for i in _rows.size():
		var next := _rows[(i + 1) % _rows.size()].get_path()
		_rows[i].focus_neighbor_bottom = next
		_rows[i].focus_neighbor_top = next
	_words(_menu, "Pick with the arrows or the pad and press A or Enter, or tap one.", 32, Rect2(160, 800, 1600, 50))


func _build_cover() -> void:
	_cover = CanvasLayer.new()
	_cover.layer = 125
	add_child(_cover)
	var dark := ColorRect.new()
	dark.color = Color(0.08, 0.07, 0.13)
	dark.size = Vector2(1920, 1080)
	_cover.add_child(dark)
	_cover_words = _words(_cover, "", 52, Rect2(160, 480, 1600, 140))
	_cover.visible = false


## A phone has no Esc to hold.
func _build_leave() -> void:
	_leave = CanvasLayer.new()
	_leave.layer = 111
	add_child(_leave)
	var b := Button.new()
	b.theme = UIStyle.menu_theme()
	b.text = "Leave"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 36)
	b.position = Vector2(885, 24)
	b.size = Vector2(150, 70)
	b.pressed.connect(func() -> void: MinigameLink.leave())
	_leave.add_child(b)
	_leave.visible = false


func _words(parent: Node, text: String, font_size: int, rect: Rect2) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.9))
	parent.add_child(l)
	return l


func _show_menu() -> void:
	_menu.visible = true
	_leave.visible = false
	_rows[0].grab_focus.call_deferred()


## Loads a circuit and lines up for the lights.
func drive(id: String) -> void:
	if loading or game != null:
		return
	loading = true
	_menu.visible = false
	get_viewport().gui_release_focus()
	_keep()
	if KartCourse.read(id).town:
		await _open_town(id)
	else:
		_open_grey()
	if not is_inside_tree():
		return
	loading = false
	if game == null:
		return
	game.autopilot = autopilot
	_leave.visible = OS.has_feature("mobile")
	MinigameLink.start_here(get_tree(), "kart", _back)
	_cover.visible = false
	game.begin()


func _open_grey() -> void:
	var arena := GreyArena.new()
	_host = arena
	add_child(arena)
	game = arena.game as KartGame


func _open_town(id: String) -> void:
	_cover_words.text = "Shooing everybody indoors and putting the barricades up..."
	_cover.visible = true
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_stage_run()
	var course := KartCourse.read(id)
	var town := (load(TOWN) as PackedScene).instantiate() as Node3D
	_host = town
	add_child(town)
	var pip: Node3D = town.call("pip_node")
	var at := course.middle   # the grass comes up round him, and he isn't seen
	pip.position = Vector3(at.x, float(town.call("stand_y", at.x, at.y)), at.y)
	town.set("stream_at", course.middle)
	town.set("_int_busy", true)   # no talking, prompts or saving
	(town.get("_map_hud") as CanvasLayer).visible = false
	town.call("_update_stream", true)
	var t0 := Time.get_ticks_msec()
	var still := 0
	var drawn := DisplayServer.get_name() != "headless"   # there is no grass without a picture
	while still < 5 and Time.get_ticks_msec() - t0 < LOAD_MAX * 1000.0:
		town.set("slice_ms", COVERED_SLICE_MS)
		get_viewport().disable_3d = true   # nobody can see it, so don't draw it
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var waiting: bool = town.get("_building") or not (town.get("_queue") as Array).is_empty() or town.get_node_or_null("FirstSight") != null \
				or (drawn and Time.get_ticks_msec() - t0 < GRASS_MAX * 1000.0 and not town.call("grass_stands", at, 45.0))
		still = 0 if waiting else still + 1
	town.set("slice_ms", town.get("SLICE_MS"))
	get_viewport().disable_3d = false
	for c in town.find_children("*", "FireflyCompanion", true, false):
		c.queue_free()   # she'd fly after a Pip who isn't there
	var place := KartPlace.new()
	town.set("place_game", place)
	town.add_child(place)
	game = place.race(town, id)


## A run with the town open, everyone met and nothing about to be said.
func _stage_run() -> void:
	GameState.reset()
	StorySpine.jump("wk_arrive")
	for c in StorySpine.chapters():
		GameState.set_flag("linked:" + String(c["id"]))
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")


func _back() -> void:
	if game != null:
		game.exit()
	game = null
	if _host != null:
		_host.queue_free()
	_host = null
	_restore()
	_show_menu()


func _exit_tree() -> void:
	if game != null:
		game.exit()
		game = null
		MinigameLink.drop()
	get_viewport().disable_3d = false
	_restore()


func _keep() -> void:
	if not _kept.is_empty():
		return
	_kept = {"run": GameState.to_dict(), "folder": SaveGame.folder, "slot": SaveGame.last_slot}
	SaveGame.folder = SANDBOX


func _restore() -> void:
	if _kept.is_empty():
		return
	GameState.from_dict(_kept["run"])
	SaveGame.folder = _kept["folder"]
	SaveGame.last_slot = _kept["slot"]
	_kept = {}


## The sealed arena for a circuit named here rather than by a scene.
class GreyArena extends MinigameArena:
	func _ready() -> void:
		game_script = "res://scripts/kart/kart_grey.gd"
		glide_from = Vector3.ZERO
		super()
		(environment as Environment).fog_enabled = true
		environment.fog_light_color = Color(0.86, 0.88, 0.9)
		environment.fog_density = 0.0022
		camera.far = 700.0
