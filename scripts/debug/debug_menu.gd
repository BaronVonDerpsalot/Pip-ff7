class_name DebugMenu
extends CanvasLayer
## The debug menu (debug builds, and release builds too until launch, see KEEP_IN_RELEASE), in four groups: Go (places,
## story chapters, minigames and fights), Here (teleport, Pip and camera), Look (light, sky and fog; picture and frame
## rate; characters) and Other (sound, saves, testing tools, and the old painted game and experiments). The game is
## 3D-first, so everything that only works on the painted screens sits under that last page. Opened with F1 on any
## scene, or L3 + R3 on the pad, which also brings out Select (View) and Options' "Debug" row (`unlocked`).
##
## It's a translucent sidebar on the right and doesn't pause the game, so what it changes shows at once; Pip
## stands still while it's in. F1 on the keyboard or R3 (press the right stick) on the pad slides it out of the
## way and back in, on the same page and row, so the whole screen can be seen while a value is changed. Up and
## down pick a row, left and right change it (hold to keep changing), `talk` opens a page or presses a button,
## and Esc / B / View goes back a page or closes it.
##
## Pages are built from what's loaded: the shader lab, weather, Pip and fart pages list the nodes' own exported
## settings, and the look trials page lists every `debug_*` action, so new toggles show up without changes here.
## Anything that comes from a PR that might not be merged (Weather, the fart system, the music engine) is reached
## by name, so the menu still loads without it.

signal closed

## The pad's debug things (Options > Debug, View, R3 and the review list, "Skip (debug)") stay hidden until both
## sticks are clicked together (L3 + R3), and hide again on the next one. Per run, never saved.
static var unlocked := false

const ACTION := &"debug_menu"
## The debug menu (F1, Options > Debug), the look trials' keys and the weather panel stay in release builds until
## launch (DECISIONS, 2026-12-12). To strip them for the final build, set this to false: nothing else changes.
const KEEP_IN_RELEASE := true
## Holding left or right: seconds before it starts repeating, then seconds between repeats.
const HOLD_DELAY := 0.35
const HOLD_EVERY := 0.07
## Hold Shift or the right shoulder to change numbers by 10×; Ctrl or the left shoulder for a tenth.
const FAST := 10.0
const FINE := 0.1
const NICE_STEPS: Array[float] = [0.01, 0.05, 0.1, 0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 25.0, 50.0, 100.0]
const CONTROLS_NUMBER := "◄ ► change, hold to speed up. Shift or R1: ×10. Ctrl or L1: ×0.1. Or type a number and press Enter."
const VIEW := Vector2(1920, 1080)
const ROWS_SHOWN := 19
const PANEL_W := 700.0
const SLIDE_TIME := 0.2
const PAD_BUTTON := JOY_BUTTON_RIGHT_STICK
## Select (View) on the pad opens the menu from the game (ScreenChanger); inside it, it goes back a page.
const OPEN_BUTTON := JOY_BUTTON_BACK
## The places and story scenes on the Places page, in the order shown: path, name, what it is. Everything else in
## scenes/ (bar the minigames, fights, painted screens and DEAD_JUMPS) is listed on the Test scenes page by itself.
const PLACES: Array = [
	["res://scenes/title_screen.tscn", "Title screen", "Where the game starts."],
	["res://scenes/prologue_overworld.tscn", "Prologue overworld", "The road to Wickwater: where Start goes."],
	["res://scenes/wickwater_3d.tscn", "Wickwater", "All the districts joined in one walkable 3D world."],
	["res://scenes/lantern_market_3d.tscn", "Lantern Market", "The first district on its own: five squares, streets and gates."],
	["res://scenes/marsh_arrival_3d.tscn", "Marsh arrival", "Pip's arrival through the marsh."],
	["res://scenes/market_square_3d_atmos.tscn", "Market Square", "One square with the sky, water, fog and paper atmosphere."],
]
const STORY_SCENES: Array = [
	["res://scenes/fakeout.tscn", "Fakeout", "The fake sequel opening."],
	["res://scenes/ending.tscn", "Ending", "The ending."],
	["res://scenes/end_card.tscn", "End card", "The end card."],
	["res://scenes/credits.tscn", "Credits", "The credits."],
]
## Scenes that are parts other scenes use: loaded on their own they show a grey screen or the wrong one.
const DEAD_JUMPS: Array[String] = ["creature", "creature_ox_dozing", "minigame_spot", "mole", "save_toad",
		"kit_creature", "npc_look_test", "pip"]
const BATTLE_LAB := "res://scenes/combat/battle_lab.tscn"
const BABBLE_LINES: Array[String] = [
	"Oi! Who's tramping about on my roof at this hour?",
	"Lovely morning for it. Mind the bog, it bites.",
	"Well I never. Did you hear that? Was that you?",
	"Have you seen my hat? It was here a minute ago!",
]

## Game speed (Engine.time_scale) set here. The overlay puts it back after a hit-stop resets it to 1.
static var game_speed := 1.0
static var show_fps := false
static var _open: DebugMenu
static var _overlay: DebugOverlay

var _pages: Array[String] = []
var _rows: Array[Dictionary] = []
var _choice := 0
var _top := 0
var _labels: Array[Label] = []
var _values: Array[Label] = []
var _title: Label
var _hint: Label
var _list: VBoxContainer
var _frozen: Array[Node] = []
var _frozen_modes: Array[int] = []
var _babble: Node
var _babble_who := 0
var _babble_mood := 0
var _babble_line := 0
var _held := {}  # direction action -> seconds held
var _next_fire := {}  # direction action -> held time of the next repeat
var _typing := ""
var _panel: PanelContainer
var _shown := true
var _slide: Tween


## Whether the debug tools are on: always in the editor and debug builds, and in release builds while
## KEEP_IN_RELEASE is true. Never in Christine's copy (the export feature Release.GIFT).
static func enabled() -> bool:
	if Release.first_play() or OS.has_feature(Release.GIFT) or OS.get_cmdline_user_args().has("--as-gift"):  # a probe playing as Christine does
		return false
	return KEEP_IN_RELEASE or OS.is_debug_build() or OS.has_feature("dev")


## Whether the debug things show: on at all (enabled) and unlocked with L3 + R3.
static func shown() -> bool:
	return enabled() and unlocked


## L3 + R3: shows the debug things and opens this menu, or hides them all again.
static func toggle_unlocked(tree: SceneTree) -> void:
	if not enabled():
		return
	unlocked = not unlocked
	if unlocked:
		if PauseMenu.is_open:
			PauseMenu.close()
		if not OptionsMenu.is_open():
			open(tree)
		return
	if is_instance_valid(_open):
		_open.close()
	var review := ReviewList.current()
	if review != null and review.page != ReviewList.Page.CLOSED:
		review._close()


## Adds F1 as the debug menu's key (kept out of project.godot, like the look trials' keys).
static func add_key() -> void:
	LookTrial.add_key(ACTION, KEY_F1)
	PlaytestHelper.add_keys()
	FpsLogger.add_key()
	# The pad's way to slide the menu in and out: R3. (A, B, X, Y, LB, L3, View and Menu are all used.)
	for e in InputMap.action_get_events(ACTION):
		if e is InputEventJoypadButton:
			return
	var pad := InputEventJoypadButton.new()
	pad.button_index = PAD_BUTTON
	InputMap.action_add_event(ACTION, pad)


## Opens the menu on the current scene, unless it's already open. Returns it, or null when the debug tools are off.
static func open(tree: SceneTree) -> DebugMenu:
	if not enabled():
		return null
	if is_instance_valid(_open):
		_open.set_shown(true)
		return _open
	var menu := DebugMenu.new()
	_open = menu
	tree.root.add_child(menu)
	return menu


static func is_open() -> bool:
	return is_instance_valid(_open)


## Open and in front (not slid out of the way).
static func is_showing() -> bool:
	return is_instance_valid(_open) and _open._shown


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_freeze_pip(true)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.74)
	style.border_color = Color(0.55, 0.85, 0.6, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(_panel_x(true), 30.0)
	panel.size = Vector2(PANEL_W, VIEW.y - 60.0)
	add_child(panel)
	_panel = panel
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	_title = _label(40, Color(0.6, 0.95, 0.65))
	column.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_list)
	for i in ROWS_SHOWN:
		var line := HBoxContainer.new()
		var name_label := _label(26, Color.WHITE)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		line.add_child(name_label)
		var value := _label(26, Color(0.96, 0.94, 0.9))
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		_list.add_child(line)
		_labels.append(name_label)
		_values.append(value)
	_hint = _label(24, Color(0.8, 0.85, 0.8))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(0, 130)
	column.add_child(_hint)
	_go("main")


func _label(font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", colour)
	return l


func _panel_x(shown: bool) -> float:
	if not shown:
		return VIEW.x + 20.0
	# On a phone the right of the screen is the thumb's: the panel takes the middle, between the stick and Talk.
	var touch := get_tree().root.find_children("*", "TouchControls", true, false).any(
			func(t: Node) -> bool: return (t as TouchControls).visible)
	return (VIEW.x - PANEL_W) * 0.5 if touch else VIEW.x - PANEL_W - 30.0


## Slides the panel in (Pip stands still, the arrows drive the menu) or out (Pip walks again, the menu keeps its
## page and row until it comes back).
func set_shown(on: bool) -> void:
	if on == _shown:
		return
	_shown = on
	_held.clear()
	_next_fire.clear()
	_typing = ""
	if on:
		_freeze_pip(true)
		_go(_pages.back(), false, _choice)
	else:
		_freeze_pip(false)
	if _slide:
		_slide.kill()
	_slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_property(_panel, "position:x", _panel_x(on), SLIDE_TIME)


func close() -> void:
	_freeze_pip(false)
	closed.emit()
	_open = null
	queue_free()


## Pip stands still while the menu is open, so the arrows only move the menu.
func _freeze_pip(on: bool) -> void:
	var scene := get_tree().current_scene
	if scene and scene.get("debug_frozen") != null:  # a 3D district: Pip and its camera stand still
		scene.set("debug_frozen", on)
	if on:
		for pip in _pips():
			_frozen.append(pip)
			_frozen_modes.append(pip.process_mode)
			pip.process_mode = Node.PROCESS_MODE_DISABLED
		return
	for i in _frozen.size():
		if is_instance_valid(_frozen[i]):
			_frozen[i].process_mode = _frozen_modes[i] as Node.ProcessMode
	_frozen.clear()
	_frozen_modes.clear()


func _pips() -> Array[Node]:
	var out: Array[Node] = []
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Pip:
			out.append(n)
	return out


func _pip() -> Pip:
	var all := _pips()
	return all[0] as Pip if not all.is_empty() else null


## The 3D pip of a 3D district scene (a Node3D the scene keeps in `_pip`), or null on a painted screen.
func _pip3d() -> Node3D:
	var scene := get_tree().current_scene
	return scene.get("_pip") as Node3D if scene else null


## A constant of the scene's script or of the scripts it extends (the district's SQUARES, STREETS, LIGHTS).
func _const(const_name: String) -> Variant:
	var scene := get_tree().current_scene
	var script: Script = scene.get_script() if scene else null
	while script:
		var map := script.get_script_constant_map()
		if map.has(const_name):
			return map[const_name]
		script = script.get_base_script()
	return null


## The squares of a 3D district scene: its `squares` (the shared builder, scripts/district_3d.gd) or a SQUARES constant.
func _district_squares() -> Variant:
	var scene := get_tree().current_scene
	if scene != null and scene.get("squares") is Dictionary and not (scene.get("squares") as Dictionary).is_empty():
		return scene.get("squares")
	return _const("SQUARES")


func _screen() -> Screen:
	return get_tree().current_scene as Screen


func _find(type_name: String) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for n in scene.find_children("*", "", true, false):
		var script := n.get_script() as Script
		if script and script.get_global_name() == type_name:
			return n
	return null


func _autoload(node_name: String) -> Node:
	return get_tree().root.get_node_or_null(node_name)


# --- Pages ---

func _go(page: String, push := true, keep_row := 0) -> void:
	if push:
		_pages.append(page)
	_choice = keep_row
	_top = 0
	_typing = ""
	_rows = _build(page)
	_title.text = "Debug" if page == "main" else "Debug › " + page
	_choice = clampi(_choice, 0, _rows.size() - 1)
	_skip_headers(1)
	_refresh()


func _back() -> void:
	_pages.pop_back()
	if _pages.is_empty():
		close()
	else:
		_go(_pages.back(), false)


func _build(page: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	match page:
		"main":
			rows = _main_rows()
		"Places":
			rows = _place_rows()
		"Story chapters":
			rows = _chapter_rows()
		"Minigames and fights":
			rows = _game_rows()
		"Teleport":
			rows = _teleport_rows()
		"Pip and camera":
			rows = _camera_rows()
		"Light, sky and fog":
			rows = _light_rows()
		"Picture and frame rate":
			rows = _picture_rows()
		"Characters":
			rows = _character_rows()
		"New models":
			rows = _new_model_rows()
		"Animations":
			rows = _clip_rows()
		"Sound":
			rows = _babble_rows()
			rows.append_array(_music_rows())
		"Saves":
			rows = _save_rows()
		"Testing tools":
			rows = _tool_rows()
		"Old 2D and experiments":
			rows = _old_rows()
		"Rough run":
			rows = _rough_rows()
		"Time and weather":
			rows = _weather_rows()
		"Shader lab":
			var lab := _find("ScreenFX")
			if lab:
				rows.append_array(_prop_rows(lab))
		"Look trials":
			rows = _trial_rows()
		"2D Pip":
			rows = _pip_rows()
		"Fart system":
			rows = _fart_rows()
		"Test scenes":
			rows = _scene_rows()
	if rows.is_empty():
		rows.append(_header("Nothing here on this scene."))
	if page != "main":
		rows.append(_button("Back", "Back a page.", _back))
	return rows


func _main_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = [
		_header("Go"),
		_page("Places", "Jump to a 3D place or a story scene."),
		_page("Story chapters", "Jump to a chapter of the story spine (lines/story.txt): earlier chapters are marked done, later ones closed. Quests aren't touched, so use it on a fresh run."),
		_page("Minigames and fights", "Start any minigame, rhythm game or battle."),
	]
	var here: Array[Dictionary] = []
	if _district_squares() != null and _pip3d() != null:
		here.append(_page("Teleport", "Put Pip on a square or gate of this district."))
	if _pip3d() and "_active_npcs" in scene:
		here.append(_page("Animations", "Every shared animation, on a mushroom beside Pip or on the villagers near him."))
	if _pip() or _pip3d() or (_first_of("Camera3D") and not scene is Screen):
		here.append(_page("Pip and camera", "Walk speed, running and the camera."))
	if not here.is_empty():
		rows.append(_header("Here (%s)" % (scene.scene_file_path.get_file().get_basename() if scene else "")))
		rows.append_array(here)
	rows.append(_header("Look"))
	if _world_env() != null:
		rows.append(_page("Light, sky and fog", "Time of day, Christmas lights, atmosphere, fog, colour, glow, ambient and sun. Save or forget your default look."))
	rows.append(_page("Picture and frame rate", "Quality, frame cap, outlines, grass, anti-aliasing and 3D resolution."))
	rows.append(_toggle("Marsh in 3D", "The Prologue's four painted marsh screens as 3D places like the walk to Wickwater, or as the paintings. Kept for next time. On one of those screens it changes over at once.",
			func() -> bool: return ViewPrefs.marsh_3d(),
			func(v: bool) -> void: MarshView3D.choose(v, get_tree())))
	if _has_npcs() or _wander() != null:
		rows.append(_page("Characters", "How the villagers and creatures look, and whether they wander."))
	rows.append(_page("New models", "The models made just before Christmas: switch any of them back to what was there before."))
	rows.append(_header("Other"))
	rows.append(_page("Sound", "Character voices, music tracks, moods and volume."))
	rows.append(_page("Saves", "Save and load slots."))
	rows.append(_page("Testing tools", "FPS readout and log, the playtest helper and game speed."))
	rows.append(_page("Old 2D and experiments", "The old painted game's tools (Rough run, weather, shaders, look trials, 2D Pip, farts) and the test scenes."))
	rows.append(_button("Reload this scene", "Starts this scene again.", func() -> void:
		close()
		get_tree().reload_current_scene()))
	rows.append(_button("Options", "The player's Options menu (sound, controls, display). The pad's Select opens this debug menu now, so Options is reached from here or from Start's menu.", func() -> void:
		close()
		OptionsMenu.open(get_tree())))
	rows.append(_button("Close", "Back to the game.", close))
	return rows


func _wander() -> NpcWander:
	var scene := get_tree().current_scene
	return (scene.get("npc_wander") as NpcWander) if scene else null


func _game_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [_header("Fights")]
	rows.append_array(_battle_rows())
	for group: Array in [["Minigames", "res://scenes/minigames"], ["Rhythm games", "res://scenes/rhythm"]]:
		rows.append(_header(group[0]))
		var paths: Array[String] = []
		_collect_scenes(group[1], paths)
		paths.sort()
		for path in paths:
			rows.append(_jump(path.get_file().get_basename().capitalize(), path, false))
	rows.append(_header("Being tried out"))
	rows.append(_jump("Kart test drive", "res://scenes/kart/kart_test.tscn", false))
	rows.append(_jump("The Divide", "res://scenes/grey/tidesend.tscn", false))
	rows.append(_jump("The Divide, busy: villagers and grass", "res://scenes/grey/busy_town_test.tscn", false))
	rows.append(_jump("Tenement test: how many triangles?", "res://scenes/grey/tenement_test.tscn", false))
	rows.append(_jump("The Cypress Banks sneak, a grey test", "res://scenes/grey/cypress_sneak.tscn", false))
	rows.append(_jump("The Cypress Banks break-in, a grey test", "res://scenes/grey/cypress_break_in.tscn", false))
	rows.append(_jump("The Cypress Banks heist, a grey test", "res://scenes/grey/cypress_heist.tscn", false))
	rows.append(_jump("The Floating Market's insult game, a grey test", "res://scenes/grey/insult_market.tscn", false))
	rows.append(_jump("Nebula pool: paint on Pip's feet, night and day", "res://scenes/grey/nebula_pool.tscn", false))
	return rows


func _tool_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append(_toggle("FPS and info", "Frame rate, frame time, the scene, Pip's spot and the clock, top left.",
			func() -> bool: return show_fps,
			func(v: bool) -> void:
				show_fps = v
				_ensure_overlay()))
	rows.append(_toggle("Record FPS log (F7)", "Writes every frame's time to a CSV while you play, to catch stutters. Stop with F7; the file's path shows on screen and is copied. Recipe: docs/recipes/fps-logging.md.",
			func() -> bool: return FpsLogger.is_on(),
			func(v: bool) -> void: FpsLogger.set_on(get_tree(), v)))
	rows.append(_toggle("Playtest helper", "On-screen playtest readout, marks (K or RB), a what-to-look-for note per screen, and a session report (P, or Write report below) to paste into the chat.",
			func() -> bool: return PlaytestHelper.on,
			func(v: bool) -> void: PlaytestHelper.set_on(get_tree(), v)))
	if PlaytestHelper.on:
		rows.append(_button("Write playtest report", "Saves the report and copies it, ready to paste into the chat.", func() -> void:
			var helper := PlaytestHelper.current()
			if helper:
				helper.write_report(true)
				helper.toast("Report saved and copied")))
	rows.append(_pick("Game speed", "Slows or speeds the whole game. Hit-stops still work.",
			["0.1×", "0.25×", "0.5×", "1×", "2×", "4×"],
			func() -> int: return [0.1, 0.25, 0.5, 1.0, 2.0, 4.0].find(game_speed),
			func(i: int) -> void:
				game_speed = [0.1, 0.25, 0.5, 1.0, 2.0, 4.0][i]
				Engine.time_scale = game_speed
				_ensure_overlay()))
	return rows


func _old_rows() -> Array[Dictionary]:
	var painted := get_tree().current_scene is Screen
	var rows: Array[Dictionary] = [
		_header("Old painted game"),
		_page("Rough run", "The credits route through the painted screens: a gold arrow on the way, and jumps to the overworld at each hub."),
	]
	if _autoload("Weather") and painted:
		rows.append(_page("Time and weather", "The hour, the clock, and rain, fog, cloud and wind on a painted screen."))
	if _find("ScreenFX"):
		rows.append(_page("Shader lab", "This screen's shader toggles and settings (its ShaderLab)."))
	if painted:
		rows.append(_page("Look trials", "The look-and-polish trials on this screen (the F-key toggles)."))
	if _pip():
		rows.append(_page("2D Pip", "Walk through walls, teleport, speeds, live 3D and the walk area."))
		if _pip().get("fart_power") != null:
			rows.append(_page("Fart system", "Gas, charged farts and combos."))
	rows.append(_header("Experiments"))
	rows.append(_page("Test scenes", "Every other scene: earlier 3D trials, labs, probes and line-ups."))
	if ResourceLoader.exists(ENDING_TRIAL) and RendererRelaunch.can_relaunch():
		rows.append(_button("Ending trial in Forward+", "Closes the game and opens it again in Forward+ straight into the ending trial.",
				func() -> void:
					close()
					RendererRelaunch.open_in_forward_plus(get_tree(), ENDING_TRIAL)))
	return rows


## True when node is `ancestor` or sits under it.
func _under(node: Node, ancestor: Node) -> bool:
	var p := node
	while p != null:
		if p == ancestor:
			return true
		p = p.get_parent()
	return false


## Whether this scene has any NPC the NPC graphics levers reach: a toon-shaded model that is not Pip's.
func _has_npcs() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var pip3d := _pip3d()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or (pip3d != null and _under(mi, pip3d)):
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat != null and mat.shader == NpcGfx.TOON and not _is_pip_model(mi):
				return true
	for item: CanvasItem in scene.find_children("*", "CanvasItem", true, false):
		var m := item.material as ShaderMaterial
		if m != null and m.shader == NpcGfx.PAINT:
			return true
	return false


func _is_pip_model(node: Node) -> bool:
	var p := node.get_parent()
	while p != null:
		if p is PipLive3D or p is CombatFoeLive3D:
			return true
		p = p.get_parent()
	return false


## Walk speed: the 3D district's multiplier, or a painted screen's Pip speed. Empty when neither is here.
func _walk_speed_row() -> Dictionary:
	var scene := get_tree().current_scene
	if scene and scene.get("speed_scale") != null:
		return _slider("Walk speed (×)", "Pip's walk and run speed in this 3D scene, times this. The districts start at 2, on purpose; 1 is the unscaled speed.",
				func() -> float: return float(scene.get("speed_scale")),
				func(v: float) -> void: scene.set("speed_scale", v),
				0.25, 6.0, 0.05)
	var pip := _pip()
	if pip:
		return _slider("Walk speed", "How fast Pip walks, in Pip-heights per second (the game's is 1.5).",
				func() -> float: return float(pip.get("speed")),
				func(v: float) -> void: pip.set("speed", v),
				0.3, 8.0, 0.1)
	return {}


func _chapter_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var now := String(StorySpine.current().get("id", ""))
	rows.append(_header("Now: %s" % (now if now != "" else "no chapter open")))
	for c in StorySpine.chapters():
		var id: String = c["id"]
		rows.append(_button("Jump to chapter: %s" % c["title"], "Open %s: every chapter before it done, every later one closed. %s" % [id, c["note"]],
				func() -> void:
					StorySpine.jump(id)
					close()))
	return rows


func _rough_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append(_toggle("Show the way", "A gold arrow on the exit that leads toward the credits, on the Rough run's route. Walkthrough: docs/rough-run-route.md.",
			func() -> bool: return RoughRoute.show_way,
			func(v: bool) -> void: RoughRoute.show_way = v))
	rows.append(_button("Play the Rough run", "The whole story as placeholder lines, start to end, from a fresh run.",
			func() -> void:
				close()
				SaveGame.new_game()
				GameState.set_flag(Playthrough.FLAG)
				ScreenChanger.go(Playthrough.start_screen(), &"")))
	for hub in ["H1", "H2", "H3"]:
		rows.append(_button("Jump to the overworld at %s" % hub, "Starts the Rough run (if it isn't on) and drops Pip on the overworld next to %s. Uses the overworld picked below." % hub,
				func() -> void:
					close()
					if not Playthrough.active():
						SaveGame.new_game()
					GameState.set_flag(Playthrough.FLAG)
					Playthrough.arrive_marker = hub
					ScreenChanger.go(Playthrough.overworld_scene(), &"")))
	rows.append(_toggle("Flat overworld", "Use the flat placeholder map between hubs instead of the default 3D overworld (a fallback).",
			func() -> bool: return Playthrough.overworld_override == "flat",
			func(v: bool) -> void: Playthrough.overworld_override = "flat" if v else ""))
	rows.append(_toggle("Lake District map overworld", "Use the older real-terrain 3D map between hubs instead of the default overworld (a fallback).",
			func() -> bool: return Playthrough.overworld_override == "map",
			func(v: bool) -> void: Playthrough.overworld_override = "map" if v else ""))
	return rows


func _place_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for group: Array in [["Places", PLACES], ["Story scenes", STORY_SCENES]]:
		rows.append(_header(group[0]))
		for entry: Array in group[1]:
			var path: String = entry[0]
			if ResourceLoader.exists(path):
				rows.append(_button(entry[1], entry[2], func() -> void:
					close()
					get_tree().change_scene_to_file(path)))
	return rows


# --- The 3D district and the 3D look ---

func _world_env() -> Environment:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for n in scene.find_children("*", "WorldEnvironment", true, false):
		var env := (n as WorldEnvironment).environment
		if env:
			return env
	return null


func _first_of(type_name: String) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var found := scene.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null


## Puts Pip at p (x east, z south), or the nearest open ground to it, and snaps the camera there.
func _teleport3d(p: Vector2) -> void:
	var scene := get_tree().current_scene
	var pip := _pip3d()
	if pip == null:
		return
	var spot := p
	if scene.has_method("_free") and not bool(scene.call("_free", p)):
		var found := false
		for ring in range(1, 9):
			for k in 12:
				var q := p + Vector2.from_angle(TAU * k / 12.0) * ring * 1.5
				if bool(scene.call("_free", q)):
					spot = q
					found = true
					break
			if found:
				break
	pip.position = Vector3(spot.x, 0.0, spot.y)
	if scene.get("_cam_focus") != null:
		scene.set("_cam_focus", Vector3.INF)
	var cam := scene.get("_cam") as Camera3D
	if cam:
		cam.position = Vector3.ZERO  # the district's camera snaps to its follow point when it sits at the origin
	if scene.has_method("_update_stream"):
		scene.call("_update_stream", true)


func _teleport_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = []
	var squares: Variant = _district_squares()
	if scene == null or not squares is Dictionary or _pip3d() == null:
		return rows
	var streets: Variant = scene.get("streets") if scene.get("streets") is Array else _const("STREETS")
	if streets is Array:
		rows.append(_header("Gates"))
		for st: Dictionary in streets:
			if st.has("gate"):
				var spot: Vector2 = st["gate"]
				rows.append(_button(String(st.get("gate_name", st["id"])), "Puts Pip at this gate.",
						func() -> void: _teleport3d(spot)))
	rows.append(_header("Squares"))
	for id: String in (squares as Dictionary).keys():
		var def: Dictionary = (squares as Dictionary)[id]
		rows.append(_button("%s: %s" % [id, def.get("name", id)], "Puts Pip in the middle of this square (the nearest open ground).",
				func() -> void: _teleport3d(def["c"])))
	return rows


func _camera_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = []
	if scene == null:
		return rows
	rows.append(_header("Pip"))
	var walk := _walk_speed_row()
	if not walk.is_empty():
		rows.append(walk)
	if scene.get("_run") != null:
		rows.append(_toggle("Run", "Pip runs (also the run toggle: L3 or Shift).",
				func() -> bool: return bool(scene.get("_run")),
				func(v: bool) -> void: scene.set("_run", v)))
	if scene.get("farts_let") != null:
		rows.append(_toggle("Fluid fart cloud", "Pip's fart comes out as a swirling fluid cloud. Off goes back to the old green ball.",
				func() -> bool: return FluidFartCloud.enabled,
				func(v: bool) -> void: FluidFartCloud.enabled = v))
	if get_tree().has_group(FluidFartCloud.FELT):
		rows.append(_toggle("Farts bend light", "Hot air wavers over the cloud and a wave rolls out from it. Never on Low.",
				func() -> bool: return FartRipple.enabled,
				func(v: bool) -> void: FartRipple.enabled = v))
	var cam := _first_of("Camera3D") as Camera3D
	if cam == null or scene is Screen:   # a painted screen's only Camera3D draws Pip into the painting
		return rows
	rows.append(_header("Camera"))
	rows.append(_pick("Camera distance", "How far behind Pip the camera sits (Close, Normal, Far, Very far). Kept for next time. Far shows more of the town, so it costs a little frame rate.", ViewPrefs.DIST_NAMES,
			func() -> int: return ViewPrefs.camera_distance_index(),
			func(i: int) -> void: ViewPrefs.set_camera_distance(i)))
	if scene.get("_cam_pitch") != null:
		rows.append(_slider("Camera tilt (degrees)", "How high the camera sits above Pip: 12 low and flat, 65 almost overhead.",
				func() -> float: return rad_to_deg(float(scene.get("_cam_pitch"))),
				func(v: float) -> void: scene.set("_cam_pitch", deg_to_rad(v)),
				12.0, 65.0, 1.0))
	if scene.get("_cam_yaw") != null:
		rows.append(_slider("Camera turn (degrees)", "Which way the camera looks round Pip (the right stick or Q and E does this too).",
				func() -> float: return rad_to_deg(float(scene.get("_cam_yaw"))),
				func(v: float) -> void: scene.set("_cam_yaw", deg_to_rad(v)),
				-180.0, 180.0, 5.0))
	rows.append(_slider("Field of view", "The camera's field of view in degrees (the districts use 46). Lasts until the scene is left.",
			func() -> float: return cam.fov,
			func(v: float) -> void:
				cam.fov = v
				if scene.get("cam_fov") != null:
					scene.set("cam_fov", v),
			20.0, 100.0, 1.0))
	return rows


func _character_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = []
	var wander := _wander()
	if wander != null:
		rows.append(_toggle("NPCs wander", "Villagers and the crowd in the 3D districts stroll near their spot, pause and turn. Off keeps everyone still (also the cheapest on a weak laptop).",
				func() -> bool: return wander.enabled,
				func(v: bool) -> void: wander.enabled = v))
	if scene != null and scene.get("_routines") != null:
		rows.append(_toggle("Mark routine villagers", "A cyan diamond and name over each villager who follows a daily routine, so you can find them (THE-207).",
				func() -> bool: return bool(scene.get("_routines").show_markers),
				func(v: bool) -> void: scene.get("_routines").show_markers = v))
	rows.append(_toggle("Names and titles", "The name and title text over villagers, doors, quest spots, exits and minigame hosts. Kept for next time. (Speech bubbles stay.)",
			func() -> bool: return ViewPrefs.name_labels(),
			func(v: bool) -> void: ViewPrefs.set_name_labels(v)))
	if _has_npcs():
		rows.append_array(_npc_rows())
	return rows


## Christmas fairy lights (scripts/fairy_lights.gd), which show only at night.
func _fairy_rows(scene: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var fl: Variant = scene.get("_fairy")
	if not fl is FairyLights:
		return rows
	var f := fl as FairyLights
	rows.append(_header("Christmas lights (night only)"))
	rows.append(_slider("Colour on Pip", "How strongly the fairy lights and lamps colour Pip as he walks under them. 0 is off.",
			func() -> float: return f.pip_tint,
			func(v: float) -> void: f.pip_tint = v, 0.0, 3.0, 0.1))
	rows.append(_slider("Colour chase", "How much the colours take turns: 0 all steady, 1 one colour at a time.",
			func() -> float: return f.chase,
			func(v: float) -> void: f.chase = v, 0.0, 1.0, 0.05))
	rows.append(_slider("Chase time (s)", "Seconds for the chase to go round all five colours.",
			func() -> float: return f.chase_period,
			func(v: float) -> void: f.chase_period = v, 1.0, 20.0, 0.5))
	rows.append(_toggle("Pools on the ground", "Soft coloured pools under the strings (painted on, not real light, almost free).",
			func() -> bool: return f.pools,
			func(v: bool) -> void: f.set_pools(v)))
	rows.append(_toggle("Real lights (costly)", "One real coloured light per span, lighting walls and ground. The costly option: watch the FPS.",
			func() -> bool: return f.real_lights,
			func(v: bool) -> void: f.set_real_lights(v)))
	return rows


## 0 cheap, 1 normal, 2 best. Cheap is what turning ambient occlusion on gives.
var _ao_quality := 0


## Sets how much ambient occlusion costs: its sample count and size (renderer-wide) and its reach and strength.
func _set_ao_quality(env: Environment, level: int) -> void:
	match level:
		0:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 1, 0.01, 1.0)
			env.ssao_radius = 1.0
		1:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 0.01, 1.0)
			env.ssao_radius = 1.5
		_:
			RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, false, 0.5, 2, 0.01, 1.0)
			env.ssao_radius = 1.5
	env.ssao_intensity = 1.5
	env.ssao_power = 1.5


func _quality_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	rows.append(_header("Quality"))
	rows.append(_pick("Quality", "Low, Medium, High or Max. Max is the full look; each step down turns things off for slower graphics cards (the laptop target). Kept for next time. Auto-picked on a first run. Detail: docs/recipes/quality-presets.md.",
			Quality.NAMES,
			func() -> int: return Quality.current(),
			func(i: int) -> void:
				Quality.set_tier(i)
				_hint.text = Quality.describe(i)))
	rows.append(_pick("Frame cap", "The most frames a second the game draws. 60 stops the graphics card running flat out (cooler and quieter); Off lets it go as fast as it can. Kept for next time.",
			["Off", "30", "60", "90", "120"],
			func() -> int: return maxi(Quality.CAPS.find(Quality.fps_cap), 0),
			func(i: int) -> void: Quality.set_cap(Quality.CAPS[i])))
	return rows


## The scene's atmosphere, or that of the Tidesend district Pip is in (tidesend.gd).
func _atmosphere(scene: Node) -> Look3DAtmosphere:
	var here: Variant = scene.get("here")
	for at: Node in [scene, here] if here is Node else [scene]:
		for n in at.get_children():
			if n is Look3DAtmosphere:
				return n
	return null


func _light_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = []
	var env := _world_env()
	if env == null:
		return rows
	rows.append(_header("Your saved look"))
	rows.append(_button("Save these values as my default look", "Keeps the fog, colour, tone mapping, glow, ambient, sun, shadow distance, field of view, FXAA and atmosphere settings below, and applies them every time a 3D town loads (user://look3d.cfg).", func() -> void:
		LookSaved.save(env, _first_of("DirectionalLight3D") as DirectionalLight3D, _first_of("Camera3D") as Camera3D, get_viewport(), _atmosphere(scene))
		_hint.text = "Saved. These values load by themselves from now on."))
	rows.append(_button("Forget my saved look", "Deletes the saved look, so the look everyone's copy starts with loads again next time.", func() -> void:
		LookSaved.forget()
		_hint.text = "Saved look deleted."))
	var lights: Variant = _const("LIGHTS")
	if lights is Dictionary and scene.has_method("_apply_light"):
		var names: Array = (lights as Dictionary).keys()
		rows.append(_header("Light"))
		rows.append(_pick("Time of day", "Morning to night: sun (moon), sky, fog and lamps together. Day follows the story: it moves on with each quest. The lamps switch on from golden hour and are brightest at night.", names,
				func() -> int: return names.find(scene.get("_light_name")),
				func(i: int) -> void: scene.call("_apply_light", names[i])))
	if scene.has_method("set_hour"):   # Tidesend, whose light TownDusk turns
		var looks: Array = [""] + TownDusk.LOOKS.keys()
		rows.append(_header("Light"))
		rows.append(_pick("Time of day", "Sun, sky, haze and water together, in every district. Story is the hour the story has got to.",
				looks.map(func(l: String) -> String: return "Story" if l == "" else l.capitalize()),
				func() -> int: return maxi(looks.find(TownDusk.held), 0),
				func(i: int) -> void: scene.call("set_hour", looks[i])))
	rows.append_array(_fairy_rows(scene))
	if TownEffects.any():
		rows.append(_header("The Divide's effects"))
		for effect: String in TownEffects.NAMES:
			rows.append(_toggle(TownEffects.NAMES[effect][0], TownEffects.NAMES[effect][1],
					func() -> bool: return TownEffects.on[effect],
					func(v: bool) -> void: TownEffects.switch(effect, v)))
	rows.append(_header("Atmosphere"))
	var atmo := _atmosphere(scene)
	if atmo is Look3DAtmosphere:
		rows.append_array(_prop_rows(atmo))
		rows.append(_button("Remove the atmosphere", "Switches every part off and puts the scene's own sky, fog and water back. The switches above turn single parts on and off live. Note: its gradient fog replaces the built-in fog while it is on.", func() -> void:
			atmo.get_parent().remove_child(atmo)   # out of the tree at once, so the menu rebuilds without it
			atmo.queue_free()
			_hint.text = "Atmosphere removed."
			_go("Light, sky and fog", false, _choice)))
	else:
		rows.append(_button("Add the atmosphere", "Adds the anime sky, toon water, gradient fog and paper overlay (THE-193) to this scene, as Market Square's atmosphere scene has. It stays until the scene is reloaded.", func() -> void:
			var node := Look3DAtmosphere.new()
			node.name = "Atmosphere"
			scene.add_child(node)
			_hint.text = "Atmosphere added."
			_go("Light, sky and fog", false, _choice)))
	rows.append(_header("Built-in fog (the atmosphere replaces it)"))
	rows.append(_toggle("Fog", "The engine's own distance fog. The atmosphere's Gradient Fog switches it off and does the job itself (Fog Amount and Fog Far above); turning this on as well stacks a second fog.",
			func() -> bool: return env.fog_enabled,
			func(v: bool) -> void: env.fog_enabled = v))
	rows.append(_slider("Fog density", "How thick the built-in fog is. Does nothing while Fog is off.",
			func() -> float: return env.fog_density,
			func(v: float) -> void: env.fog_density = v, 0.0, 0.05, 0.0005))
	rows.append(_slider("Fog over the sky", "How much the fog tints the sky (0 none, 1 fully).",
			func() -> float: return env.fog_sky_affect,
			func(v: float) -> void: env.fog_sky_affect = v, 0.0, 1.0, 0.05))
	rows.append(_header("Colour"))
	rows.append(_toggle("Colour grade", "Switches the brightness, contrast and saturation below on or off.",
			func() -> bool: return env.adjustment_enabled,
			func(v: bool) -> void: env.adjustment_enabled = v))
	rows.append(_slider("Brightness", "Overall brightness (1 is unchanged).",
			func() -> float: return env.adjustment_brightness,
			func(v: float) -> void: env.adjustment_brightness = v, 0.2, 2.0, 0.05))
	rows.append(_slider("Contrast", "Contrast (1 is unchanged).",
			func() -> float: return env.adjustment_contrast,
			func(v: float) -> void: env.adjustment_contrast = v, 0.2, 2.0, 0.02))
	rows.append(_slider("Saturation", "Colour strength (1 is unchanged, 0 is grey).",
			func() -> float: return env.adjustment_saturation,
			func(v: float) -> void: env.adjustment_saturation = v, 0.0, 2.5, 0.02))
	rows.append(_pick("Tone mapping", "How bright light is squeezed into the picture. The game uses Linear.",
			["Linear", "Reinhard", "Filmic", "ACES", "AgX"],
			func() -> int: return int(env.tonemap_mode),
			func(i: int) -> void: env.tonemap_mode = i as Environment.ToneMapper))
	rows.append(_slider("Exposure", "Tone mapping exposure (1 is unchanged).",
			func() -> float: return env.tonemap_exposure,
			func(v: float) -> void: env.tonemap_exposure = v, 0.2, 3.0, 0.05))
	rows.append(_header("Glow"))
	rows.append(_toggle("Glow", "Soft bloom round bright things. (Compatibility draws it only in some builds; Forward+ always.)",
			func() -> bool: return env.glow_enabled,
			func(v: bool) -> void: env.glow_enabled = v))
	rows.append(_slider("Glow strength", "How strong the glow is.",
			func() -> float: return env.glow_intensity,
			func(v: float) -> void: env.glow_intensity = v, 0.0, 4.0, 0.1))
	rows.append(_header("Ambient light"))
	rows.append(_slider("Ambient strength", "How strong the sky and ambient fill light is.",
			func() -> float: return env.ambient_light_energy,
			func(v: float) -> void: env.ambient_light_energy = v, 0.0, 3.0, 0.05))
	var sun := _first_of("DirectionalLight3D") as DirectionalLight3D
	if sun:
		rows.append(_header("Sun"))
		rows.append(_slider("Sun strength", "How strong the sunlight is.",
				func() -> float: return sun.light_energy,
				func(v: float) -> void: sun.light_energy = v, 0.0, 4.0, 0.05))
		rows.append(_toggle("Shadows", "Sun shadows on or off.",
				func() -> bool: return sun.shadow_enabled,
				func(v: bool) -> void: sun.shadow_enabled = v))
		rows.append(_slider("Shadow distance", "How far from the camera shadows are drawn, in metres.",
				func() -> float: return sun.directional_shadow_max_distance,
				func(v: float) -> void: sun.directional_shadow_max_distance = v, 10.0, 400.0, 5.0))
	return rows


func _picture_rows() -> Array[Dictionary]:
	var scene := get_tree().current_scene
	var rows: Array[Dictionary] = []
	var env := _world_env()
	rows.append_array(_quality_rows())
	rows.append(_header("Picture"))
	if scene == null:
		return rows
	if scene.get("_paint_rect") != null and scene.has_method("_set_paint"):
		rows.append(_toggle("Paint pass", "The painterly grain pass over the 3D picture (Market Square probe, also PgDn).",
				func() -> bool: return bool(scene.get("_paint_on")),
				func(v: bool) -> void: scene.call("_set_paint", v)))
	rows.append(_toggle("Tilt-shift", "Sharp round Pip, soft towards the top and bottom. Kept for next time; also in Options. The Low quality tier has none.",
			func() -> bool: return ViewPrefs.tilt_shift(),
			func(v: bool) -> void: ViewPrefs.set_tilt_shift(v)))
	rows.append(_slider("House and prop outline thickness", "The ink line round houses, stalls and props, as a multiple of how they were built (1 is the old strength; 0 hides it). Kept for next time. NPCs are on the Characters page.",
			func() -> float: return ViewPrefs.outline_width(),
			func(v: float) -> void: ViewPrefs.set_outline(v, ViewPrefs.outline_strength()), 0.0, 3.0, 0.05))
	rows.append(_slider("House and prop outline strength", "How dark that line is: 1 is the full dark ink, 0 a soft grey. Kept for next time.",
			func() -> float: return ViewPrefs.outline_strength(),
			func(v: float) -> void: ViewPrefs.set_outline(ViewPrefs.outline_width(), v), 0.0, 1.0, 0.05))
	if scene.get("_tuft_holder") != null:
		rows.append(_toggle("Ground cover", "The swaying grass tufts, small flowers, pebbles and mushrooms on the ground. Off leaves the turf. Save it with 'Save these values as my default look' on Light, sky and fog.",
				func() -> bool: return (scene.get("_tuft_holder") as Node3D).visible,
				func(v: bool) -> void: (scene.get("_tuft_holder") as Node3D).visible = v))
		rows.append(_slider("Ground cover amount", "How much of the ground cover is drawn, 0 to 1; 0.5 is half the tufts. Save it with 'Save these values as my default look' on Light, sky and fog.",
				func() -> float: return float(scene.get("cover_density")),
				func(v: float) -> void: scene.set("cover_density", v), 0.0, 1.0, 0.05))
	if env != null:
		if RenderingServer.get_current_rendering_method() != "forward_plus":
			rows.append(_header("Ambient occlusion: Forward+ only (this run is Compatibility)"))
		else:
			rows.append(_toggle("Ambient occlusion", "Darkens creases and contact points. Off by default: at full quality it halved the frame rate on a GTX 1050 4 GB, so turning it on uses the Cheap setting below.",
					func() -> bool: return env.ssao_enabled,
					func(v: bool) -> void:
						if v:
							_set_ao_quality(env, _ao_quality)
						env.ssao_enabled = v))
			rows.append(_pick("AO quality", "Cheap: half-size, fewest samples, short reach. Normal: half-size, a few more. Best: full size, medium samples (slow on small cards).",
					["Cheap", "Normal", "Best"],
					func() -> int: return _ao_quality,
					func(i: int) -> void:
						_ao_quality = i
						_set_ao_quality(env, i)))
	var vp := get_viewport()
	rows.append(_pick("Anti-aliasing", "Smooths edges (MSAA): off, 2×, 4× or 8×. The game leaves it off and uses FXAA; 4× costs a lot of frame rate.", ["Off", "2×", "4×", "8×"],
			func() -> int: return int(vp.msaa_3d),
			func(i: int) -> void: vp.msaa_3d = i as Viewport.MSAA))
	rows.append(_toggle("FXAA", "Cheap edge smoothing over the whole picture. On by default; not drawn in Simple graphics.",
			func() -> bool: return vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA,
			func(v: bool) -> void: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if v else Viewport.SCREEN_SPACE_AA_DISABLED))
	rows.append(_slider("3D resolution", "Draws the 3D at this fraction of the window size and scales it up: lower is faster and blurrier.",
			func() -> float: return vp.scaling_3d_scale,
			func(v: float) -> void: vp.scaling_3d_scale = v, 0.3, 1.0, 0.05))
	return rows


func _scene_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var paths: Array[String] = []
	_collect_scenes("res://scenes", paths)
	paths.sort()
	var listed: Array = (PLACES + STORY_SCENES).map(func(e: Array) -> String: return e[0])
	var folder := ""
	for path in paths:
		if path.begins_with("res://scenes/screens/") or path.begins_with("res://scenes/minigames/") \
				or path.begins_with("res://scenes/rhythm/") or path == BATTLE_LAB or path == Combat.TURN_SCENE \
				or path in listed or path.get_file().get_basename() in DEAD_JUMPS:
			continue
		var here := path.get_base_dir().trim_prefix("res://scenes").trim_prefix("/")
		if here != folder or rows.is_empty():
			folder = here
			rows.append(_header(folder.capitalize() if folder != "" else "Scenes"))
		rows.append(_jump(path.get_file().get_basename(), path, false))
	return rows


func _collect_scenes(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_collect_scenes(dir_path.path_join(sub), out)
	for file in dir.get_files():
		# An exported build lists foo.tscn.remap; the path to load is still foo.tscn.
		var name := file.trim_suffix(".remap")
		if name.ends_with(".tscn"):
			out.append(dir_path.path_join(name))


func _jump(label: String, path: String, as_screen: bool) -> Dictionary:
	return _button(label, path, func() -> void:
		close()
		if as_screen:
			ScreenChanger.go(path, &"")
		else:
			get_tree().change_scene_to_file(path))


func _weather_rows() -> Array[Dictionary]:
	var weather := _autoload("Weather")
	var rows: Array[Dictionary] = []
	if weather == null:
		return rows
	rows.append(_header("Weather (eases in over Change seconds)"))
	var kinds: Dictionary = weather.get("Kind") if weather.get("Kind") is Dictionary else {}
	var names: Array = ["Clear", "Cloudy", "Overcast", "Rain", "Storm", "Fog"]
	for i in names.size():
		rows.append(_button(names[i], "Sets the sky to %s." % names[i].to_lower(), func() -> void:
			weather.call("set_weather", i)))
	rows.append(_header("Clock and sky"))
	rows.append_array(_prop_rows(weather))
	return rows


const ENDING_TRIAL := "res://scenes/fancy_world_test.tscn"


func _trial_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if ResourceLoader.exists(ENDING_TRIAL):
		rows.append(_header("Ending trial (THE-104)"))
		if RendererRelaunch.can_relaunch():
			rows.append(_button("Ending trial in Forward+", "Closes the game and opens it again in Forward+ straight into the ending trial, as the real ending would.",
					func() -> void:
						close()
						RendererRelaunch.open_in_forward_plus(get_tree(), ENDING_TRIAL)))
		var here := "Forward+" if RenderingServer.get_current_rendering_method() == "forward_plus" else "Compatibility"
		rows.append(_jump("Ending trial in %s" % here, ENDING_TRIAL, false))
		rows.append(_header("Trial toggles"))
	var actions: Array[StringName] = []
	for action in InputMap.get_actions():
		var a := String(action)
		if a.begins_with("debug_") and a != "debug_menu":
			actions.append(action)
	actions.sort()
	for action in actions:
		var key := ""
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				key = OS.get_keycode_string((e as InputEventKey).physical_keycode)
				break
		var label := String(action).trim_prefix("debug_").trim_prefix("look_").capitalize()
		rows.append(_button("%s  (%s)" % [label, key] if key != "" else label,
				"Presses %s, as its key would. Each trial says on screen whether it's on." % action,
				func() -> void: _press_action(action)))
	return rows


## Sends an action as if its key were pressed and let go, so the trial's own toggle runs.
func _press_action(action: StringName) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func _pip_rows() -> Array[Dictionary]:
	var pip := _pip()
	var rows: Array[Dictionary] = []
	if pip == null:
		rows.append(_header("No 2D Pip on this scene."))
		return rows
	rows.append(_toggle("Walk through walls", "Pip ignores the walk area's edges. Stays on across screens.",
			func() -> bool: return Pip.noclip,
			func(v: bool) -> void: Pip.noclip = v))
	var screen := _screen()
	if screen:
		rows.append(_toggle("Show walk area and exits", "The walk area and the exit zones (as the F key does).",
				func() -> bool: return screen.walk_area.visible,
				func(v: bool) -> void: screen.call("_show_guides", v)))
		var entries := screen.get_node_or_null("Entries")
		if entries:
			rows.append(_header("Teleport to an entry point"))
			for entry in entries.get_children():
				if entry is ScreenEntry:
					var e := entry as ScreenEntry
					rows.append(_button(String(e.name), "Puts Pip on this entry point.", func() -> void:
						pip.arrive_at(pip.get_parent().to_local(e.global_position), e.facing)))
	rows.append(_header("Pip's settings"))
	rows.append_array(_prop_rows(pip))
	return rows


func _npc_rows() -> Array[Dictionary]:
	var tree := get_tree()
	var rows: Array[Dictionary] = []
	NpcGfx.ensure(tree)
	rows.append(_header("Looks (all NPCs, live)"))
	# only where something can swap: kit creatures and villagers. A 3D district builds its people from plain model files.
	var swappable := not tree.get_nodes_in_group(&"villagers").is_empty() or tree.root.find_children("*", "KitCreature", true, false).size() > 0
	if swappable:
		rows.append(_pick("Models", "Switch every general, Fitchwell and squirrel between the original Meshy model and the new cel-concept one. Cel models start with their outline at 0.3.",
				["Unchanged", "Originals", "Cel versions"],
				func() -> int: return NpcGfx.model_choice + 1,
				func(i: int) -> void:
					NpcGfx.set_model(tree, i - 1)))
	rows.append(_toggle("Include Pip", "Pip takes the same levers as the NPCs, to compare him with them. Off puts his own look back.",
			func() -> bool: return NpcGfx.include_pip,
			func(v: bool) -> void:
				NpcGfx.include_pip = v
				NpcGfx.refresh(tree)))
	var scene := tree.current_scene
	var crowd_scene := scene != null and scene.get_script() != null and (scene.get_script() as Script).resource_path.contains("market_crowd")
	var has_paint := false
	for item: CanvasItem in tree.root.find_children("*", "CanvasItem", true, false):
		var pm := item.material as ShaderMaterial
		if pm != null and pm.shader == NpcGfx.PAINT:
			has_paint = true
			break
	for l in NpcGfx.LEVERS:
		# the screen-finish levers need the crowd's shared paint layer, the painting-light ones its light map
		if (l.to == "paint" and not has_paint) or (l.key in ["light_strength", "bounce"] and not crowd_scene):
			continue
		var key: String = l.key
		rows.append(_slider(l.label, l.hint,
				func() -> float: return NpcGfx.value(key),
				func(v: float) -> void: NpcGfx.set_value(tree, key, v),
				l.min, l.max, l.step, l.has("whole")))
	rows.append(_button("Reset to the game's settings", "Puts every lever and the models back as the game has them.", func() -> void:
		NpcGfx.reset(tree)
		_go("Characters", false, _choice)))
	rows.append(_button("Copy values", "Prints the settings, copies them to the clipboard and saves them to user://npc_gfx.txt, to paste back as a report. A * marks levers you moved.", func() -> void:
		NpcGfx.copy_report(tree)
		_go("Characters", false, _choice)))
	if NpcGfx.status != "":
		rows.append(_header(NpcGfx.status))
	return rows


func _fart_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var pip := _pip()
	var power: Node = pip.get("fart_power") if pip else null
	if power == null:
		return rows
	var meter: Object = power.get("meter")
	if meter:
		rows.append(_button("Fill the gas", "Tops the gas meter up.", func() -> void: meter.call("fill")))
		rows.append(_toggle("Endless gas", "Refills the meter as fast as you spend it.",
				func() -> bool: return float(meter.get("refill_per_second")) >= 999.0,
				func(v: bool) -> void: meter.set("refill_per_second", 999.0 if v else 6.0)))
	rows.append_array(_prop_rows(power))
	if meter:
		rows.append(_header("Gas meter"))
		rows.append_array(_prop_rows(meter))
	return rows


func _battle_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		_button("Fight the murk blob", "Swirls into the turn-based battle, and comes back here afterwards. In The Divide and on the road it is fought where Pip stands, if the ground there is flat.",
				func() -> void:
					var scene := get_tree().current_scene
					if scene.get("here") is Node3D:   # The Divide and the road: on top of the town, which is still there after
						close()
						RoadFight.open(get_tree(), "murk_blob", "", RoadFight.here(scene))
						return
					Combat.return_to = scene.scene_file_path if scene is Screen else ""
					close()
					ScreenChanger.go(Combat.TURN_SCENE, &"", ScreenChanger.Style.MURK_SWIRL)),
	]
	if ResourceLoader.exists(BATTLE_LAB):
		rows.append(_jump("Battle lab", BATTLE_LAB, false))
	return rows


func _music_rows() -> Array[Dictionary]:
	var music := Music.ensure(self)
	var rows: Array[Dictionary] = []
	if music.has_method("play_track"):
		rows.append(_header("Music tracks"))
		var dir := DirAccess.open("res://assets/music")
		if dir:
			for sub in dir.get_directories():
				var path := "res://assets/music/%s/track.json" % sub
				if FileAccess.file_exists(path):
					rows.append(_button(sub.capitalize(), path, func() -> void:
						music.call("play_track", path, 1.0)
						_rows = _build("Sound")
						_refresh()))
	var track: Object = music.get("track")
	if track and music.has_method("set_mood"):
		rows.append(_header("Moods: %s (now %s)" % [track.get("name"), music.call("current_mood")]))
		for mood: String in track.get("moods"):
			rows.append(_button(mood, "Crossfades to %s from the next bar." % mood, func() -> void:
				music.call("set_mood", mood)))
		var stingers: Variant = track.get("stingers")
		if stingers is Dictionary and not (stingers as Dictionary).is_empty():
			rows.append(_header("Stingers"))
			for s: String in (stingers as Dictionary).keys():
				rows.append(_button(s, "Plays the %s stinger on its beat or bar." % s, func() -> void:
					music.call("play_stinger", s)))
	rows.append(_header("Music settings"))
	rows.append_array(_prop_rows(music))
	return rows


func _babble_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var presets := _babble_presets()
	if presets.is_empty():
		return rows
	if _babble == null:
		_babble = Babble.new()
		add_child(_babble)
	var moods: Array = ["neutral", "happy", "grumpy", "sad", "scared", "sly", "sleepy", "surprised"]
	rows.append(_header("Voices"))
	rows.append(_pick("Who", "Whose voice (assets/voice/presets.json).", presets,
			func() -> int: return _babble_who,
			func(i: int) -> void: _babble_who = i))
	rows.append(_pick("Mood", "A mood with no recordings yet falls back to the character's own.", moods,
			func() -> int: return _babble_mood,
			func(i: int) -> void: _babble_mood = i))
	rows.append(_pick("Line", "The line they babble (shown here, not in a box).", BABBLE_LINES,
			func() -> int: return _babble_line,
			func(i: int) -> void: _babble_line = i))
	rows.append(_button("Say it", "Plays the line in that voice and mood.", func() -> void:
		_babble.call("say", presets[_babble_who], BABBLE_LINES[_babble_line], moods[_babble_mood])
		_hint.text = "%s (%s): %s" % [presets[_babble_who], moods[_babble_mood], BABBLE_LINES[_babble_line]]))
	return rows


func _babble_presets() -> Array:
	var file := FileAccess.open("res://assets/voice/presets.json", FileAccess.READ)
	if file == null:
		return []
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or not (data as Dictionary).get("characters") is Dictionary:
		return []
	return ((data as Dictionary)["characters"] as Dictionary).keys()


func _save_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var screen := SaveGame.current_screen(get_tree())
	if screen:
		for slot in [1, 2, 3]:
			rows.append(_button("Save to slot %d" % slot, "Saves here, now, without the toad.", func() -> void:
				var ok := SaveGame.save(slot, screen)
				_hint.text = "Saved to slot %d." % slot if ok else "Couldn't save to slot %d." % slot))
		rows.append(_button("Save menu", "The save toad's slot list.", func() -> void:
			close()
			SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE)))
	rows.append(_button("Load menu", "The slot list, to load.", func() -> void:
		close()
		SaveMenu.open(get_tree(), SaveMenu.Mode.LOAD)))
	return rows


# --- Rows ---

## A switch for each of the Christmas models (NewModels), all of them at once first.
func _new_model_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		_header("Shows the next time the place is loaded"),
		_button("Reload this scene", "Builds the place again with the switches as they are.", func() -> void:
			close()
			get_tree().reload_current_scene()),
		_button("All new", "Every new model on.", func() -> void: NewModels.set_all(true)),
		_button("All old", "Every new model off.", func() -> void: NewModels.set_all(false)),
	]
	for id: String in NewModels.ALL:
		rows.append(_toggle(NewModels.ALL[id], "On: the new model. Off: what was there before (%s)." % id,
				func() -> bool: return NewModels.on(id),
				func(v: bool) -> void: NewModels.set_on(id, v)))
	return rows


func _clip_rows() -> Array[Dictionary]:
	var clips := ClipStage.names()
	var who: Array = ClipStage.WHO.keys()
	return [
		_pick("Animation", "Which one. Whoever is standing beside Pip changes to it at once.", clips,
				func() -> int: return clips.find(ClipStage.clip), func(i: int) -> void: ClipStage.change(clips[i])),
		_pick("Creature", "Who to put beside Pip.", who,
				func() -> int: return who.find(ClipStage.who), func(i: int) -> void: ClipStage.who = who[i]),
		_button("Put it beside Pip", "The creature stands there doing the animation until you take it away.", func() -> void: ClipStage.show(_pip3d())),
		_button("Take it away", "", ClipStage.clear),
		_button("Villagers near Pip do it", "Every two-legged villager within a few steps does it once.",
				func() -> void: ClipStage.everyone(get_tree().current_scene, _pip3d())),
	]


func _header(text: String) -> Dictionary:
	return {"name": text, "kind": "header", "hint": ""}


func _page(page: String, hint: String) -> Dictionary:
	return {"name": page, "kind": "page", "hint": hint}


func _button(label: String, hint: String, press: Callable) -> Dictionary:
	return {"name": label, "kind": "button", "hint": hint, "press": press}


func _toggle(label: String, hint: String, getter: Callable, setter: Callable) -> Dictionary:
	return {"name": label, "kind": "toggle", "hint": hint, "get": getter, "set": setter}


func _pick(label: String, hint: String, names: Array, getter: Callable, setter: Callable) -> Dictionary:
	return {"name": label, "kind": "pick", "hint": hint, "names": names, "get": getter, "set": setter}


func _slider(label: String, hint: String, getter: Callable, setter: Callable, lo: float, hi: float,
		step: float, whole := false) -> Dictionary:
	return {"name": label, "kind": "slider", "hint": hint, "get": getter, "set": setter, "min": lo, "max": hi,
			"step": step, "whole": whole}


## A row for each exported bool, number and enum on obj, under its export groups.
func _prop_rows(obj: Object) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var in_script := false
	for p: Dictionary in obj.get_property_list():
		var usage: int = p.usage
		if usage & PROPERTY_USAGE_CATEGORY:
			# Only the script's own category counts: the node's built-in groups (Transform, Visibility) come before it.
			in_script = p.get("hint_string", "") != "" and String(p.hint_string).ends_with(".gd")
			continue
		if not in_script:
			continue
		if usage & PROPERTY_USAGE_GROUP:
			rows.append(_header(String(p.name)))
			continue
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (usage & PROPERTY_USAGE_EDITOR):
			continue
		var prop: String = p.name
		var label := prop.capitalize()
		var getter := func() -> Variant: return obj.get(prop) if is_instance_valid(obj) else null
		var setter := func(v: Variant) -> void:
			if is_instance_valid(obj):
				obj.set(prop, v)
		var hint_string: String = p.hint_string
		match int(p.type):
			TYPE_BOOL:
				rows.append(_toggle(label, DebugTips.tip(prop), getter, setter))
			TYPE_INT:
				if p.hint == PROPERTY_HINT_ENUM:
					var names: Array = []
					for part in hint_string.split(","):
						names.append(part.get_slice(":", 0))
					rows.append(_pick(label, DebugTips.tip(prop), names, getter, setter))
				else:
					var r := _range(hint_string, p.hint == PROPERTY_HINT_RANGE,
							0.0 if int(obj.get(prop)) >= 0 else -1000000.0, 1000000.0, 1.0)
					rows.append(_slider(label, DebugTips.tip(prop), getter, setter, r.x, r.y, maxf(r.z, 1.0), true))
			TYPE_VECTOR2:
				for axis in ["x", "y"]:
					var vget := func() -> Variant: return (obj.get(prop) as Vector2)[axis]
					var vset := func(v: Variant) -> void:
						var now: Vector2 = obj.get(prop)
						now[axis] = float(v)
						obj.set(prop, now)
					var cur: float = (obj.get(prop) as Vector2)[axis]
					rows.append(_slider("%s %s" % [label, axis.to_upper()], DebugTips.tip(prop), vget, vset,
							-1000000.0, 1000000.0, _nice_step(absf(cur) * 0.1)))
			TYPE_FLOAT:
				var current := float(obj.get(prop))
				var guess := _nice_step(absf(current) * 0.1)
				# With no range given, a setting that starts at or above 0 stays there (timers, speeds).
				var floor_at := 0.0 if current >= 0.0 else -1000000.0
				var r := _range(hint_string, p.hint == PROPERTY_HINT_RANGE, floor_at, 1000000.0, guess)
				if p.hint == PROPERTY_HINT_RANGE and r.z <= 0.0:
					r.z = maxf((r.y - r.x) / 50.0, 0.001)
				rows.append(_slider(label, DebugTips.tip(prop), getter, setter, r.x, r.y, r.z))
	# Drop group headers with nothing under them.
	var kept: Array[Dictionary] = []
	for i in rows.size():
		if rows[i].kind == "header" and (i + 1 >= rows.size() or rows[i + 1].kind == "header"):
			continue
		kept.append(rows[i])
	return kept


## The tidy step nearest a tenth of the value, so a setting that is 0 still moves by whole units, not 0.01.
func _nice_step(raw: float) -> float:
	var best := 1.0
	var best_gap := INF
	for n in NICE_STEPS:
		var gap := absf(log(n) - log(maxf(raw, 0.001)))
		if raw <= 0.001:
			return 1.0
		if gap < best_gap:
			best_gap = gap
			best = n
	return best


## min, max and step from a range hint ("0,1,0.05,or_greater"), else the fallbacks.
func _range(hint_string: String, is_range: bool, lo: float, hi: float, step: float) -> Vector3:
	if not is_range:
		return Vector3(lo, hi, step)
	var parts := hint_string.split(",")
	var out := Vector3(lo, hi, 0.0)
	if parts.size() >= 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
		out.x = parts[0].to_float()
		out.y = parts[1].to_float()
	if parts.size() >= 3 and parts[2].is_valid_float():
		out.z = parts[2].to_float()
	if parts.has("or_greater"):
		out.y = 1000000.0
	if parts.has("or_less"):
		out.x = -1000000.0
	return out


func _value_text(row: Dictionary) -> String:
	match row.kind:
		"page":
			return "›"
		"toggle":
			return "‹  %s  ›" % ("On" if (row.get as Callable).call() else "Off")
		"pick":
			var i := int((row.get as Callable).call())
			var names: Array = row.names
			return "‹  %s  ›" % (str(names[i]).left(28) if i >= 0 and i < names.size() else "?")
		"slider":
			var v: Variant = (row.get as Callable).call()
			if row.whole:
				return "‹  %d  ›" % int(v)
			return "‹  %s  ›" % String.num(float(v), 3)
	return ""


func _refresh() -> void:
	_choice = clampi(_choice, 0, _rows.size() - 1)
	if _choice < _top:
		_top = _choice
	elif _choice >= _top + ROWS_SHOWN:
		_top = _choice - ROWS_SHOWN + 1
	# Show the header just above the first row when scrolled right to it.
	if _top == 1 and _rows[0].kind == "header":
		_top = 0
	for slot in ROWS_SHOWN:
		var i := _top + slot
		if i >= _rows.size():
			_labels[slot].text = ""
			_values[slot].text = ""
			continue
		var row := _rows[i]
		var on := i == _choice
		if row.kind == "header":
			_labels[slot].text = row.name
			_labels[slot].modulate = Color(0.6, 0.95, 0.65, 0.85)
			_values[slot].text = ""
			continue
		_labels[slot].text = ("›  " if on else "    ") + row.name
		_labels[slot].modulate = Color.WHITE if on else Color(1, 1, 1, 0.62)
		_values[slot].text = _value_text(row)
		_values[slot].modulate = _labels[slot].modulate
	var more := ""
	if _top > 0 or _top + ROWS_SHOWN < _rows.size():
		more = "   (%d of %d)" % [_choice + 1, _rows.size()]
	var text := str(_rows[_choice].hint)
	if _rows[_choice].kind == "slider":
		text += "\n" + CONTROLS_NUMBER
	_hint.text = text + more


func _skip_headers(dir: int) -> void:
	for n in _rows.size():
		if _rows[_choice].kind != "header":
			return
		_choice = wrapi(_choice + dir, 0, _rows.size())


# --- Input ---

const DIRS := {
	&"move_up": &"ui_up", &"move_down": &"ui_down", &"move_left": &"ui_left", &"move_right": &"ui_right",
}


## The direction action this event is (or &""), in the menu's own terms: up and down pick a row, left and right
## change it.
func _dir_of(event: InputEvent) -> StringName:
	for action: StringName in DIRS:
		if event.is_action_pressed(action, true) or event.is_action_pressed(DIRS[action], true):
			return action
	return &""


func _dir_down(action: StringName) -> bool:
	return Input.is_action_pressed(action) or Input.is_action_pressed(DIRS[action])


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event is InputEventAction:
		return
	var echo := event.is_echo()
	var review := ReviewList.current()
	if not _shown and event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == PAD_BUTTON \
			and review != null and review.takes_r3():
		return  # slid away, so R3 is the review list's; Select brings this back
	if event.is_action_pressed(ACTION):
		if not echo:
			set_shown(not _shown)
		get_viewport().set_input_as_handled()
		return
	if not _shown:
		return
	var handled := true
	if event is InputEventKey and _row_is_slider() and _type_key(event as InputEventKey):
		get_viewport().set_input_as_handled()
		return
	var dir := _dir_of(event)
	if dir != &"":
		# Only the first press acts here; _process repeats it while it's held. A stick held past its threshold
		# keeps sending motion events, and a held key sends echoes: both are ignored.
		if not _held.has(dir):
			_held[dir] = 0.0
			_next_fire[dir] = HOLD_DELAY
			_step(dir, 1.0)
	elif event.is_action_pressed("ui_cancel") \
			or (InputMap.has_action(&"options") and event.is_action_pressed(&"options")):
		if not echo:
			_back()
	elif event.is_action_pressed("talk") or event.is_action_pressed("ui_accept"):
		if not echo:
			_press()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Repeats a held direction (polled, so a stick that is simply held in a direction keeps going), faster the
## longer it's held.
func _process(delta: float) -> void:
	for dir: StringName in _held.keys():
		if not _dir_down(dir):
			_held.erase(dir)
			_next_fire.erase(dir)
			continue
		var t: float = _held[dir] + delta
		_held[dir] = t
		while t >= _next_fire[dir]:
			_next_fire[dir] += HOLD_EVERY
			var hold := t - HOLD_DELAY
			_step(dir, minf(1.0 + floorf(hold * 1.5), 20.0))


func _step(dir: StringName, accel: float) -> void:
	_typing = ""
	match dir:
		&"move_up":
			_choice = wrapi(_choice - 1, 0, _rows.size())
			_skip_headers(-1)
			_refresh()
		&"move_down":
			_choice = wrapi(_choice + 1, 0, _rows.size())
			_skip_headers(1)
			_refresh()
		&"move_left":
			_change(-1, accel * _modifier())
		&"move_right":
			_change(1, accel * _modifier())


## 10× while Shift or the right shoulder is down, a tenth with Ctrl or the left shoulder.
func _modifier() -> float:
	var fast := Input.is_key_pressed(KEY_SHIFT)
	var fine := Input.is_key_pressed(KEY_CTRL)
	for pad in Input.get_connected_joypads():
		fast = fast or Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)
		fine = fine or Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER)
	if fast:
		return FAST
	return FINE if fine else 1.0


func _row_is_slider() -> bool:
	return not _rows.is_empty() and _rows[_choice].kind == "slider"


## Typed number entry on a number row. Returns true if it used the key.
func _type_key(e: InputEventKey) -> bool:
	if e.echo:
		return _typing != "" and e.keycode in [KEY_BACKSPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	var ch := ""
	match e.keycode:
		KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			ch = str(e.keycode - KEY_0)
		KEY_KP_0, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9:
			ch = str(e.keycode - KEY_KP_0)
		KEY_PERIOD, KEY_KP_PERIOD:
			ch = "."
		KEY_MINUS, KEY_KP_SUBTRACT:
			ch = "-"
		KEY_BACKSPACE:
			if _typing == "":
				return false
			_typing = _typing.left(-1)
			_refresh()
			return true
		KEY_ENTER, KEY_KP_ENTER:
			if _typing == "":
				return false
			_commit_typed()
			return true
		KEY_ESCAPE:
			if _typing == "":
				return false
			_typing = ""
			_refresh()
			return true
		_:
			return false
	if ch == "-" and _typing != "":
		return true
	if ch == "." and _typing.contains("."):
		return true
	_typing += ch
	_refresh()
	return true


func _commit_typed() -> void:
	var row := _rows[_choice]
	if _typing.is_valid_float():
		var v := clampf(_typing.to_float(), row.min, row.max)
		(row.set as Callable).call(roundi(v) if row.whole else v)
	_typing = ""
	_refresh()


## Moves a number by its step times mult (hold time, Shift, Ctrl), or flips a toggle, or picks the next choice.
func _change(by: int, mult := 1.0) -> void:
	var row := _rows[_choice]
	match row.kind:
		"toggle":
			(row.set as Callable).call(not (row.get as Callable).call())
		"pick":
			var n: int = (row.names as Array).size()
			(row.set as Callable).call(wrapi(int((row.get as Callable).call()) + by, 0, n))
		"slider":
			var step: float = row.step
			var span: float = row.max - row.min
			var amount := step * mult
			if span < 100000.0:
				amount = minf(amount, maxf(span / 8.0, step))  # a held key can't leap across a small range
			var now := float((row.get as Callable).call())
			var v := clampf(snappedf(now + by * amount, 0.0001), row.min, row.max)
			if row.whole:
				var whole := roundi(v)
				if whole == int(now) and v != float(row.min) and v != float(row.max):
					whole += by
				(row.set as Callable).call(clampi(whole, int(row.min), int(row.max)))
			else:
				(row.set as Callable).call(v)
		_:
			return
	_refresh()


func _press() -> void:
	var row := _rows[_choice]
	match row.kind:
		"page":
			_go(row.name)
		"button":
			(row.press as Callable).call()
			if is_instance_valid(self) and not is_queued_for_deletion() and not _rows.is_empty():
				_refresh()
		"toggle", "pick":
			_change(1)


# --- The overlay ---

func _ensure_overlay() -> void:
	if not is_instance_valid(_overlay):
		_overlay = DebugOverlay.new()
		_overlay.name = "DebugOverlay"
		get_tree().root.add_child(_overlay)
