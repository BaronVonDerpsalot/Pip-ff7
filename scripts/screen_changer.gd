extends CanvasLayer
## Autoload (ScreenChanger): moves Pip from one screen to the next.
## Pip and the whole screen fade out together, then the next screen fades in
## with Pip already at his entry point (DECISIONS, 2026-11-13).

## Seconds for each half of the fade.
const FADE_TIME := 0.35

## How the screen goes out and comes back (a trial, scripts/screen_fx.gd sets it): the plain fade to black,
## a watercolour bleed (wash soaking in from blots), or the murk swirl meant for going into a battle.
enum Style { FADE, WATERCOLOUR, MURK_SWIRL }
var style := Style.FADE
## Seconds for each half of the watercolour bleed and of the murk swirl.
const BLEED_TIME := 0.9
const SWIRL_TIME := 1.2
const TRANSITION := preload("res://scripts/fx_transition.gdshader")
var _fx: ShaderMaterial

## True from the moment Pip steps into an exit until the next screen has faded in.
var busy := false
## The entry point the next screen should put Pip at, or &"" for its default.
var _pending_entry: StringName = &""
## The last exit taken: the scene path Pip left, the one he went to, and the entry point there (PlaytestHelper reads them).
var last_from := ""
var last_to := ""
var last_entry: StringName = &""
var _veil: ColorRect
var _sticks_down := false

signal arrived


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if RendererRelaunch.apply_choice(get_tree()):
		return   # starting again in the simpler renderer (Options > Simple graphics)
	# edge smoothing for the whole game is FXAA, with MSAA off: 4x cost too much frame rate (the user, 31 Dec 2026)
	get_tree().root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if DebugMenu.enabled():
		CrashLog.start(self)  # first, so it sees what goes wrong below
		DebugMenu.add_key()
		ReviewList.install.call_deferred(get_tree())
		Companion.install(self)
		DialogueNotes.install(self)
		PhoneLink.install(self)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)
	_fx = ShaderMaterial.new()
	_fx.shader = TRANSITION
	_fx.set_shader_parameter("progress", 0.0)  # unset, it reads back as null
	LookTrial.strip_project_keys()
	# On-screen stick and buttons for phones; hidden until the screen is touched (scripts/touch_controls.gd).
	get_tree().root.add_child.call_deferred(TouchControls.new())
	# Started again in Forward+ for one scene (scripts/renderer_relaunch.gd): open it in place of the main scene.
	var relaunch_scene := RendererRelaunch.pending_scene()
	if relaunch_scene != "" and ResourceLoader.exists(relaunch_scene):
		get_tree().change_scene_to_file.call_deferred(relaunch_scene)
	add_child(QuestKeys.new())  # J quest log, N quest notes off and on


## A packaged game played with no graphics (tools/build/check_build.py) says it got as far as closing. Said as an error, which
## Godot writes out at once with everything before it: the no-graphics renderer can crash right after, and lose the lot.
func _exit_tree() -> void:
	if OS.has_feature("template") and DisplayServer.get_name() == "headless":
		printerr("CLOSING")


## L3 + R3 together shows or hides the debug things (DebugMenu.unlocked). Polled, so it doesn't matter which stick
## clicked first, or that the review list takes R3 once it's out.
func _process(_delta: float) -> void:
	var down := false
	for device: int in [0] + Input.get_connected_joypads():
		down = down or (Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_STICK)
				and Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_STICK))
	if down and not _sticks_down and not busy:
		DebugMenu.toggle_unlocked(get_tree())
	_sticks_down = down


## Select (View) on the pad opens the debug menu too, or brings it back if it was slid out, except where there is a map: there
## Select is the map's (world_map_hud.gd), and the debug menu is on L3 + R3. It looks at the raw event
## first because Pip's own handler would otherwise open Options on it (Options is in the debug menu and in Start's menu).
func _input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if pad == null or not pad.pressed or event.is_echo() or pad.button_index != DebugMenu.OPEN_BUTTON:
		return
	if DebugMenu.shown() and not busy and not DebugMenu.is_showing() and not OptionsMenu.is_open() \
			and not PauseMenu.is_open and get_tree().get_first_node_in_group(WorldMapHud.GROUP) == null:
		get_viewport().set_input_as_handled()
		DebugMenu.open(get_tree())


## F1 opens the debug menu on any scene (DebugMenu.enabled) (DebugMenu). This autoload is always there, so it's here.
func _unhandled_input(event: InputEvent) -> void:
	if DebugMenu.enabled() and event.is_action_pressed(FpsLogger.ACTION) and not event.is_echo() and not FpsLogger.is_on():
		get_viewport().set_input_as_handled()
		FpsLogger.set_on(get_tree(), true)
		return
	if DebugMenu.enabled() and event.is_action_pressed(DebugMenu.ACTION) and not event.is_echo() and not busy \
			and (DebugMenu.unlocked or not event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()
		DebugMenu.open(get_tree())


## Fades out, loads the screen at path, puts Pip at its entry point, fades back in.
## `just_this` (a Style) changes the way out and in for this one change only, e.g. the murk swirl into a battle;
## -1 keeps `style`.
func go(path: String, entry: StringName, just_this := -1) -> void:
	if busy:
		return
	if Release.blocked(path):  # a region this build keeps shut: the end card instead (Release)
		EndCard.blocked_path = path
		path = Release.END_CARD
		entry = &""
	path = Release.or_ending(path)
	busy = true
	_pending_entry = entry
	var here := get_tree().current_scene
	last_from = here.scene_file_path if here else ""
	last_to = path
	last_entry = entry
	var was := style
	if just_this >= 0:
		style = just_this as Style
	RoadFight.hold(true)
	await _fade_to(1.0)
	RoadFight.drop()
	get_tree().paused = false   # whatever stopped the last screen is gone with it: left on, Pip stands in a T-pose on the next
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await _fade_to(0.0)
	style = was
	busy = false
	arrived.emit()


## Called by a screen as it loads: the entry point to use, once.
func take_entry() -> StringName:
	var entry := _pending_entry
	_pending_entry = &""
	return entry


func _fade_to(alpha: float) -> void:
	if style == Style.FADE:
		_veil.material = null
		var tween := create_tween()
		tween.tween_property(_veil, "color:a", alpha, FADE_TIME)
		await tween.finished
		return
	await _play(style, alpha)


## Runs a shader transition's progress to `to` (1 = covered, 0 = clear).
func _play(which: Style, to: float) -> void:
	_veil.material = _fx
	_veil.color = Color(1, 1, 1, 1)
	_fx.set_shader_parameter("mode", 1 if which == Style.WATERCOLOUR else 2)
	_fx.set_shader_parameter("view", get_viewport().get_visible_rect().size)
	var from: float = _fx.get_shader_parameter("progress")
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _fx.set_shader_parameter("progress", v), from, to,
			BLEED_TIME if which == Style.WATERCOLOUR else SWIRL_TIME)
	await tween.finished
	if to <= 0.0:
		_veil.material = null
		_veil.color = Color(0, 0, 0, 0)


## Swirls the screen over, calls `covered` while nothing shows (and waits for it), and swirls back: a fight on top of the town (RoadFight).
func swirl_through(covered: Callable) -> void:
	busy = true
	await _play(Style.MURK_SWIRL, 1.0)
	await covered.call()
	await _play(Style.MURK_SWIRL, 0.0)
	busy = false


## The murk swirl in and back out on the screen Pip is on, to look at it (the combat spike swirls into its
## battle with `go`). Holds `hold` seconds fully covered in between.
func battle_swirl(hold := 0.6) -> void:
	if busy:
		return
	busy = true
	await _play(Style.MURK_SWIRL, 1.0)
	await get_tree().create_timer(hold).timeout
	await _play(Style.MURK_SWIRL, 0.0)
	busy = false
