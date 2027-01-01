class_name MinigameLink
extends CanvasLayer
## Runs a minigame from the world and brings Pip back (THE-192). `start` remembers the screen and where Pip stood,
## fades to the minigame's own scene (each one runs exactly as it does on its own), and puts this layer on the
## root so it outlives the scene change. Hold ui_cancel (Esc, pad B) for a moment, or finish the minigame's own
## "leave" if it has one (the rhythm games leave on a tap, see RhythmStage), and `leave` fades back to the screen,
## where Screen._arrive puts Pip back at his feet. Nothing here is saved: leaving a minigame is not a save point.

## Seconds ui_cancel must be held to leave.
const HOLD := 0.7
## Seconds the "hold Esc to leave" hint stays up after a minigame opens.
const HINT_SECONDS := 5.0

## Where Pip goes back to: {screen, position, heading}. Cleared by take_return.
static var _return := {}
static var _current: MinigameLink
static var _leaving := false

## How a go went, worst to best. "left" is a go nobody finished: walked out, or skipped.
const HOW: Array[String] = ["left", "low", "close", "won", "great"]
## How the visit to the last game went, for its host to talk about: {game, how, score}, {} once it has been said.
static var _went := {}

## For a game played in the place (MinigamePlace): called instead of a scene change on leaving.
var _on_leave := Callable()

var _game_id := ""
var _held := 0.0
var _age := 0.0
var _label: Label
var _bar: ColorRect


## Whether a minigame is running (or being left): the world's creatures wait.
static func busy() -> bool:
	return _current != null or _leaving or ScreenChanger.busy


## Starts a spot's minigame from the screen Pip is on.
static func start(spot: MinigameSpot) -> void:
	var screen := spot.get_tree().current_scene as Screen
	if screen == null:
		return
	var pip := screen.pip
	await start_game(spot.get_tree(), spot.minigame, screen.scene_file_path, pip.position, pip.heading)


## Starts a minigame from any scene (the 3D Lantern Market district uses this): `back_to` is the scene to return to,
## `position` and `heading` are where Pip stood, handed back by take_return when that scene loads.
static func start_game(tree: SceneTree, game_id: String, back_to: String, position: Variant, heading: Variant) -> void:
	var game: Dictionary = MinigameSpots.minigames().get(game_id, {})
	var scene: String = game.get("scene", "")
	if scene == "" or back_to == "" or busy():
		return
	_return = {"screen": back_to, "position": position, "heading": heading}
	_went = {"game": game_id, "how": "left", "score": 0}
	_hush(game)
	var again: bool = GameState.get_flag("played_" + game_id) == true
	GameState.set_flag("played_" + game_id)
	var link := MinigameLink.new()
	link._game_id = game_id
	_current = link
	tree.root.add_child(link)
	if again:
		PipVoice.now(link, ["game_again"], 0.7)
	await ScreenChanger.go(scene, &"")


## Starts a minigame that runs where Pip stands, with no scene change (MinigamePlace). `on_leave` ends it.
static func start_here(tree: SceneTree, game_id: String, on_leave: Callable) -> void:
	if busy():
		return
	_went = {"game": game_id, "how": "left", "score": 0}
	_hush(MinigameSpots.minigames().get(game_id, {}))
	GameState.set_flag("played_" + game_id)
	var link := MinigameLink.new()
	link._on_leave = on_leave
	link._game_id = game_id
	_current = link
	tree.root.add_child(link)


## A game with music of its own ("own_music" in spots.json) gets quiet to play it in. The world it came from
## starts its district's track again when Pip is back.
static func _hush(game: Dictionary) -> void:
	if game.get("own_music", false) and Music.current() != null:
		Music.current().silence(1.0)


## True while a minigame was opened from the world, and takes the tap that RhythmStage and the like use to leave.
static func active() -> bool:
	return _current != null


## A game says how a go went (one of HOW) as its win or lose card comes up. The best go of the visit is the one its host
## talks about; between two alike, the later. `score` is what {score} in the host's words stands for.
static func went(how: String, score := 0) -> void:
	if _current == null:
		return
	if how == "great" or how == "won":
		PipVoice.now(_current, ["react_yay", "react_yes", "feel_laugh"])
		Levels.earn_once("game_first_win", "xp_game_" + _current._game_id)
	elif how != "left":
		PipVoice.now(_current, ["game_miss", "react_no", "react_oh"], 0.8, 4.0)
	if HOW.find(how) < HOW.find(_went.get("how", "left")):
		return
	_went = {"game": _current._game_id, "how": how, "score": score}


## The same, for a game that counts up to a number: won at `goal`, great at `great`, close from six tenths of the way.
static func went_by(score: int, goal: int, great: int) -> void:
	went("great" if score >= great else "won" if score >= goal else "close" if score >= goal * 0.6 else "low", score)


static func how_it_went() -> Dictionary:
	return _went


## The host has said it, or Pip has wandered off.
static func forget_went() -> void:
	_went = {}


## Forgets an in-place game whose world has gone, without calling back into it.
static func drop() -> void:
	_went = {}
	MinigameAssist.dismiss()
	if _current != null:
		if _current.get_parent() != null:
			_current.get_parent().remove_child(_current)  # now, so its hooks are gone before a new game adds them
		_current.queue_free()
	_current = null


## Back to the world.
static func leave() -> void:
	if _current == null or _leaving:
		return
	MinigameAssist.dismiss()
	var link := _current
	if link._on_leave.is_valid():
		_current = null
		link.queue_free()
		link._on_leave.call()
		return
	if ScreenChanger.busy:   # mid-fade, go() would do nothing and he would be left in the game with nothing running it
		return
	_leaving = true
	var path: String = _return.get("screen", "")
	await ScreenChanger.go(path, &"")
	_leaving = false
	_current = null
	if is_instance_valid(link):
		link.queue_free()


## A phone has no Esc to hold: a button that leaves, on phones only (null elsewhere).
static func leave_button(on: Node) -> CanvasLayer:
	if not OS.has_feature("mobile"):
		return null
	var corner := CanvasLayer.new()
	corner.layer = 111
	on.add_child(corner)
	var b := Button.new()
	b.theme = UIStyle.menu_theme()
	b.text = "Leave"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 36)
	b.position = Vector2(885, 24)
	b.size = Vector2(150, 70)
	b.pressed.connect(func() -> void: MinigameLink.leave())
	corner.add_child(b)
	return corner


## Called by Screen._arrive: where Pip stood when he left for a minigame, if this is the screen he left, once.
static func take_return(screen_path: String) -> Dictionary:
	if _return.get("screen", "") != screen_path:
		return {}
	var out := _return
	_return = {}
	return out


func _ready() -> void:
	layer = 99
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.text = "Hold Esc / B to leave      Start / Tab: easy mode or skip"
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override("outline_size", 8)
	var plate := StyleBoxFlat.new()   # it stands over pale stone as often as not
	plate.bg_color = Color(0.06, 0.05, 0.1, 0.55)
	plate.set_corner_radius_all(20)
	plate.content_margin_left = 20.0
	plate.content_margin_right = 20.0
	_label.add_theme_stylebox_override("normal", plate)
	_label.position = Vector2(20, 1000)
	add_child(_label)
	_bar = ColorRect.new()
	_bar.color = Color(1, 0.95, 0.7, 0.9)
	_bar.position = Vector2(0, 1070)
	_bar.size = Vector2(0, 10)
	add_child(_bar)
	# Easy mode reaches the game as it is built (a new scene) or now (a game already built in the place).
	get_tree().node_added.connect(MinigameAssist.apply)
	MinigameAssist.apply_all.call_deferred(get_tree().root)


## The hook is a static function, so it outlives this node unless it is taken off: a second game would add it twice.
func _exit_tree() -> void:
	if get_tree().node_added.is_connected(MinigameAssist.apply):
		get_tree().node_added.disconnect(MinigameAssist.apply)


## `menu` (pad Start, Tab) in a minigame: easy mode and skip (MinigameAssist).
func _input(event: InputEvent) -> void:
	if _leaving or ScreenChanger.busy or MinigameAssist.is_open():
		return
	if event.is_action_pressed("menu") and not event.is_echo():
		get_viewport().set_input_as_handled()
		MinigameLink.pause()


## Pauses the minigame being played, if there is one, with the same card (the pad came out, or an alt-tab: GameMenu).
static func pause() -> void:
	if _current == null or not _current.is_inside_tree() or _leaving or ScreenChanger.busy or MinigameAssist.is_open():
		return
	_current._open_card()


func _open_card() -> void:
	MinigameAssist.open(get_tree(), MinigameSpots.minigames().get(_game_id, {}).get("title", "Minigame"),
				"Carry on", "Skip this game", _skip)


## Skipping leaves, and remembers that this one was skipped rather than played out.
func _skip() -> void:
	GameState.set_flag("skipped_" + _game_id)
	MinigameLink.leave()


func _process(delta: float) -> void:
	if _leaving or ScreenChanger.busy:
		return
	if MinigameAssist.is_open():
		_held = 0.0
		return
	_age += delta
	_label.modulate.a = clampf((HINT_SECONDS - _age) * 1.5, 0.0, 1.0) if _held <= 0.0 else 1.0
	if Input.is_action_pressed("ui_cancel"):
		_held += delta
	else:
		_held = 0.0
	_bar.size.x = 1920.0 * clampf(_held / HOLD, 0.0, 1.0)
	if _held >= HOLD:
		_held = 0.0
		MinigameLink.leave()
