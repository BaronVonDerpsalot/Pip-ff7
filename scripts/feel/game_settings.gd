class_name GameSettings
extends RefCounted
## The player's options (the Options menu, OptionsMenu), kept in user://settings.cfg between runs.
## Read them straight off this class (`GameSettings.shake`); anything that reads one calls nothing first,
## because every getter loads the file on first use (`ensure`).
##
## The game-feel effects (screen shake, hit-stop, rumble, Pip's juicier walk and run) are all here, so each
## can be turned down or off. Built ahead of the slice (Later: Look and polish); it never gates M7.
##
## The `options` action (Esc, the pad's Start) and the remapped bindings are made at run time, as LookTrial
## and Combat do, because input actions are only changed in the editor: if the menu is kept, `options` gets
## added there properly. Remaps are saved per action and laid over the project's own bindings on load.

const PATH := "user://settings.cfg"

## Opens and closes the Options menu.
const OPTIONS_ACTION := &"options"

## Text speed choices, in characters per second (0 = the whole line at once).
const TEXT_SPEEDS: Array[float] = [22.0, 45.0, 90.0, 0.0]
const TEXT_SPEED_NAMES: Array[String] = ["Slow", "Normal", "Fast", "Instant"]
## Shake and rumble strength choices.
const STRENGTHS: Array[float] = [0.0, 0.5, 1.0]
const STRENGTH_NAMES: Array[String] = ["Off", "Low", "Full"]

## Whether foes wait while a fight's windows are open (TurnFight), and what each choice means.
const PACE_NAMES: Array[String] = ["Wait for you", "Wait in lists", "Never wait"]
const PACE_HELP: Array[String] = [
	"Foes do nothing while you are choosing. Take as long as you like; put the kettle on.",
	"Foes keep coming until you open a list (farts, items or a target), then they stop.",
	"Foes keep coming whatever you are doing. For people who find kettles relaxing enough already.",
]

## How close to the ring a fart's tap has to be (FartRing), and what each choice means.
const FART_TAP_NAMES: Array[String] = ["Combo", "Combo, more time", "Off", "Just the ring"]
const FART_TAP_HELP: Array[String] = [
	"Each fart has its own buttons to press, then Talk as the ring closes on Pip. The posher the fart, the longer the list.",
	"The same, with a good deal more time for all of it.",
	"No buttons and no ring. Every fart is a decent, honest fart.",
	"No buttons to remember, only Talk as the ring closes.",
]

## How the pad's face buttons are lettered. Only the letters shown change: a button is bound by where it sits.
## Auto goes by the pad's name.
const PAD_LAYOUTS: Array[String] = ["Auto", "Xbox", "Nintendo / SNES"]
## Bits of a pad's name that mean it is lettered the Nintendo way (B at the bottom, A on the right, X on top).
const NINTENDO_PADS: Array[String] = ["nintendo", "switch", "joy-con", "snes", "sn30", "sf30", "8bitdo"]

## Actions the player can remap, with the names the menu shows. Creep has no pad button (the stick's
## gentle push creeps), so the menu only offers its key.
const REMAPPABLE: Array[Array] = [
	[&"move_up", "Move up"], [&"move_down", "Move down"], [&"move_left", "Move left"], [&"move_right", "Move right"],
	[&"talk", "Talk / confirm"], [&"fart", "Fart"], [&"run_toggle", "Run"], [&"sprint", "Sprint (on/off)"], [&"creep", "Creep"],
	[&"what_now", "Ask Firefly what now"],
]
## Controls added at run time rather than in the project: action -> [key, pad button].
const ADDED := {&"what_now": [KEY_Y, JOY_BUTTON_Y], &"sprint": [KEY_B, JOY_BUTTON_LEFT_SHOULDER]}

## Audio buses the game plays through, made at run time if the project has none by that name.
const BUSES: Array[String] = ["Music", "Effects", "Voice"]
const BEDS := "Ambience"   ## the crowd, water, wind and birds: under Effects, so its slider still has them, and SoundMix can sink them

# --- The settings, with their defaults ---
static var text_speed := 1  # index into TEXT_SPEEDS
static var pad_layout := 0  # index into PAD_LAYOUTS
static var shake := 2  # index into STRENGTHS
static var rumble := 2
static var hit_stop := true
static var juicy_moves := true
static var reduce_flashing := false
static var volume_master := 1.0
static var volume_music := 1.0
static var volume_effects := 1.0
static var volume_voice := 1.0  # babble, hellos and anything spoken
static var spoken_voices := true  # recorded speech on named characters' lines; off leaves the babble
static var full_screen := false  # computers only; off keeps the window it opens in
static var easy_minigames := false  # gentler numbers in every minigame and set piece (MinigameAssist)
static var battle_pace := 0  # index into PACE_NAMES
static var fart_tap := 0  # index into FART_TAP_NAMES
static var fight_cards := {}  # the fight cards this player has had (Combat.first_time), so a run or a review that starts over doesn't show them again
static var minimap_turns := false  # the minimap turns with Pip, so he always points up (off: north is up)
static var camera_follow := 2  # how keenly the camera comes round behind Pip as he walks (CamFollow): index into FOLLOW_NAMES
const FOLLOW_NAMES: Array[String] = ["Off", "Gentle", "Firm", "Keen"]

static var _loaded := false


## A setting by its name (as the menu names them: "shake", "volume_music"...).
static func value(setting: String) -> Variant:
	ensure()
	match setting:
		"text_speed": return text_speed
		"pad_layout": return pad_layout
		"shake": return shake
		"rumble": return rumble
		"hit_stop": return hit_stop
		"juicy_moves": return juicy_moves
		"reduce_flashing": return reduce_flashing
		"volume_master": return volume_master
		"volume_music": return volume_music
		"volume_effects": return volume_effects
		"volume_voice": return volume_voice
		"spoken_voices": return spoken_voices
		"full_screen": return full_screen
		"easy_minigames": return easy_minigames
		"minimap_turns": return minimap_turns
		"camera_follow": return camera_follow
		"battle_pace": return battle_pace
		"fart_tap": return fart_tap
	push_warning("GameSettings: no setting %s" % setting)
	return null


static func set_value(setting: String, to: Variant) -> void:
	ensure()
	match setting:
		"text_speed": text_speed = to
		"pad_layout": pad_layout = to
		"shake": shake = to
		"rumble": rumble = to
		"hit_stop": hit_stop = to
		"juicy_moves": juicy_moves = to
		"reduce_flashing": reduce_flashing = to
		"volume_master": volume_master = to
		"volume_music": volume_music = to
		"volume_effects": volume_effects = to
		"volume_voice": volume_voice = to
		"spoken_voices": spoken_voices = to
		"full_screen": full_screen = to
		"easy_minigames": easy_minigames = to
		"minimap_turns": minimap_turns = to
		"camera_follow": camera_follow = to
		"battle_pace": battle_pace = to
		"fart_tap": fart_tap = to
		_: push_warning("GameSettings: no setting %s" % setting)


## Loads the file once, makes the buses and the options action, lays the remaps over the input map and sets
## the volumes. Safe to call any number of times.
static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_add_options_action()
	_add_pad_cancel()
	for action: StringName in ADDED:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
			_bind_added(action)
	_add_buses()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		text_speed = clampi(_read(cfg, "feel", "text_speed", text_speed), 0, TEXT_SPEEDS.size() - 1)
		pad_layout = clampi(_read(cfg, "controls_shown", "pad_layout", pad_layout), 0, PAD_LAYOUTS.size() - 1)
		shake = clampi(_read(cfg, "feel", "shake", shake), 0, STRENGTHS.size() - 1)
		rumble = clampi(_read(cfg, "feel", "rumble", rumble), 0, STRENGTHS.size() - 1)
		hit_stop = _read(cfg, "feel", "hit_stop", hit_stop)
		juicy_moves = _read(cfg, "feel", "juicy_moves", juicy_moves)
		reduce_flashing = _read(cfg, "access", "reduce_flashing", reduce_flashing)
		volume_master = clampf(_read(cfg, "audio", "master", volume_master), 0.0, 1.0)
		volume_music = clampf(_read(cfg, "audio", "music", volume_music), 0.0, 1.0)
		volume_effects = clampf(_read(cfg, "audio", "effects", volume_effects), 0.0, 1.0)
		volume_voice = clampf(_read(cfg, "audio", "voice", volume_voice), 0.0, 1.0)
		spoken_voices = _read(cfg, "audio", "spoken_voices", spoken_voices)
		full_screen = _read(cfg, "display", "full_screen", full_screen)
		easy_minigames = _read(cfg, "access", "easy_minigames", easy_minigames)
		minimap_turns = _read(cfg, "access", "minimap_turns", minimap_turns)
		# it was an on/off switch: somebody who had turned it off keeps it off
		camera_follow = clampi(_read(cfg, "access", "follow_level", 2 if cfg.get_value("access", "camera_follow", true) else 0), 0, FOLLOW_NAMES.size() - 1)
		battle_pace = clampi(_read(cfg, "access", "battle_pace", battle_pace), 0, PACE_NAMES.size() - 1)
		fart_tap = clampi(_read(cfg, "access", "fart_tap", fart_tap), 0, FART_TAP_NAMES.size() - 1)
		fight_cards = _read(cfg, "told", "fight_cards", fight_cards)
		if cfg.has_section("controls"):
			for action: String in cfg.get_section_keys("controls"):
				_apply_binding_list(StringName(action), cfg.get_value("controls", action, []))
	apply_volumes()
	if full_screen:
		apply_window()


## A value from the file, or `default` when it isn't the same kind of thing (a damaged or hand-edited file).
static func _read(cfg: ConfigFile, section: String, key: String, default: Variant) -> Variant:
	var got: Variant = cfg.get_value(section, key, default)
	var numbers := [TYPE_INT, TYPE_FLOAT]
	if typeof(got) == typeof(default) or (typeof(got) in numbers and typeof(default) in numbers):
		return got
	return default


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("feel", "text_speed", text_speed)
	cfg.set_value("feel", "shake", shake)
	cfg.set_value("controls_shown", "pad_layout", pad_layout)
	cfg.set_value("feel", "rumble", rumble)
	cfg.set_value("feel", "hit_stop", hit_stop)
	cfg.set_value("feel", "juicy_moves", juicy_moves)
	cfg.set_value("access", "reduce_flashing", reduce_flashing)
	cfg.set_value("audio", "master", volume_master)
	cfg.set_value("audio", "music", volume_music)
	cfg.set_value("audio", "effects", volume_effects)
	cfg.set_value("audio", "voice", volume_voice)
	cfg.set_value("audio", "spoken_voices", spoken_voices)
	cfg.set_value("display", "full_screen", full_screen)
	cfg.set_value("access", "easy_minigames", easy_minigames)
	cfg.set_value("access", "minimap_turns", minimap_turns)
	cfg.set_value("access", "follow_level", camera_follow)
	cfg.set_value("access", "battle_pace", battle_pace)
	cfg.set_value("access", "fart_tap", fart_tap)
	cfg.set_value("told", "fight_cards", fight_cards)
	for entry: Array in REMAPPABLE:
		var action: StringName = entry[0]
		if InputMap.has_action(action) and _differs_from_project(action):
			cfg.set_value("controls", action, _binding_list(action))
	var err := cfg.save(PATH)
	if err != OK:
		push_warning("GameSettings: couldn't save %s (%s)" % [PATH, error_string(err)])


## Puts every setting back to its default and the controls back to the project's, and saves.
static func reset_all() -> void:
	text_speed = 1
	pad_layout = 0
	shake = 2
	rumble = 2
	hit_stop = true
	juicy_moves = true
	reduce_flashing = false
	easy_minigames = false
	camera_follow = 2
	minimap_turns = false
	battle_pace = 0
	fart_tap = 0
	volume_master = 1.0
	volume_music = 1.0
	volume_effects = 1.0
	volume_voice = 1.0
	spoken_voices = true
	if full_screen:
		full_screen = false
		apply_window()
	reset_controls()
	apply_volumes()
	save()


# --- Reading them ---

## Characters per second for dialogue (0 = all at once).
static func chars_per_second() -> float:
	ensure()
	return TEXT_SPEEDS[text_speed]


static func shake_strength() -> float:
	ensure()
	return STRENGTHS[shake]


static func rumble_strength() -> float:
	ensure()
	return STRENGTHS[rumble]


## A flash colour as it should be shown: with Reduce flashing on, a bright over-white flash becomes a soft
## tint (each channel at most a little over 1) so nothing strobes.
static func flash_colour(colour: Color) -> Color:
	ensure()
	if not reduce_flashing:
		return colour
	var soft := Color(1, 1, 1).lerp(colour, 0.3)
	return Color(minf(soft.r, 1.15), minf(soft.g, 1.15), minf(soft.b, 1.15), colour.a)


# --- Display ---

## Whether the game sits in a window that can fill the screen: a computer, not a phone, a browser or a headless run.
static func has_window() -> bool:
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless"


static func apply_window() -> void:
	if has_window():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full_screen else DisplayServer.WINDOW_MODE_WINDOWED)


# --- Audio ---

static func apply_volumes() -> void:
	_add_buses()
	_set_bus(0, volume_master)
	_set_bus(AudioServer.get_bus_index("Music"), volume_music)
	_set_bus(AudioServer.get_bus_index("Effects"), volume_effects)
	_set_bus(AudioServer.get_bus_index("Voice"), volume_voice)


static func _set_bus(index: int, volume: float) -> void:
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume <= 0.001)


static func _add_buses() -> void:
	if not (range(AudioServer.get_bus_effect_count(0)) as Array).any(func(i: int) -> bool: return AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter):
		var limiter := AudioEffectHardLimiter.new()   # a bell, a fart and the band at once go past full, and crackle
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limiter)
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, "Master")
	if AudioServer.get_bus_index(BEDS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BEDS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Effects")


## The bus a sound should play on: `name` if it exists, Master otherwise.
static func bus(bus_name: String) -> StringName:
	ensure()
	return StringName(bus_name) if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"


# --- Controls ---

static func _add_options_action() -> void:
	if InputMap.has_action(OPTIONS_ACTION):
		return
	InputMap.add_action(OPTIONS_ACTION, 0.5)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event(OPTIONS_ACTION, key)
	var pad := InputEventJoypadButton.new()
	# View, not Menu: the pad's Menu (Start) button opens the pause menu (GameMenu), which lists Options too.
	pad.button_index = JOY_BUTTON_BACK
	InputMap.action_add_event(OPTIONS_ACTION, pad)


## Godot's own ui_cancel is Esc alone, with no pad button. Every minigame leaves on it and says "B: leave", so B joins it.
static func _add_pad_cancel() -> void:
	for e in InputMap.action_get_events(&"ui_cancel"):
		if e is InputEventJoypadButton:
			return
	var pad := InputEventJoypadButton.new()
	pad.device = -1
	pad.button_index = JOY_BUTTON_B
	InputMap.action_add_event(&"ui_cancel", pad)


## Binds `event` (a key or a pad button) to `action`, in place of the action's first key or pad button (the
## one the menu lists first: Up rather than W). Its other keys and any stick binding stay. The same key or button is taken off any other remappable action, so one
## press never does two things. Returns the actions it was taken from.
static func rebind(action: StringName, event: InputEvent) -> Array[StringName]:
	ensure()
	var taken: Array[StringName] = []
	var fresh := _clean(event)
	if fresh == null:
		return taken
	for entry: Array in REMAPPABLE:
		var other: StringName = entry[0]
		if other == action or not InputMap.has_action(other):
			continue
		for e in InputMap.action_get_events(other):
			if _same(e, fresh):
				InputMap.action_erase_event(other, e)
				taken.append(other)
	var kept: Array[InputEvent] = []
	var replaced := false
	for e in InputMap.action_get_events(action):
		if _same(e, fresh):
			continue
		if _same_kind(e, fresh) and not replaced:
			replaced = true
			kept.append(fresh)
		else:
			kept.append(e)
	if not replaced:
		kept.push_front(fresh)
	InputMap.action_erase_events(action)
	for e in kept:
		InputMap.action_add_event(action, e)
	return taken


static func _bind_added(action: StringName) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = ADDED[action][0]
	InputMap.action_add_event(action, key)
	var pad := InputEventJoypadButton.new()
	pad.device = -1
	pad.button_index = ADDED[action][1]
	InputMap.action_add_event(action, pad)


static func reset_controls() -> void:
	for entry: Array in REMAPPABLE:
		var action: StringName = entry[0]
		if ADDED.has(action) and InputMap.has_action(action):
			InputMap.action_erase_events(action)
			_bind_added(action)
			continue
		if not ProjectSettings.has_setting("input/" + action):
			continue
		InputMap.action_erase_events(action)
		var original: Dictionary = ProjectSettings.get_setting("input/" + action)
		for e: InputEvent in original.get("events", []):
			InputMap.action_add_event(action, e)


## What the menu shows for an action's keys or pad buttons, first first ("Up / W"; "—" when it has none).
static func binding_name(action: StringName, pad: bool) -> String:
	ensure()
	if not InputMap.has_action(action):
		return "—"
	var names: Array[String] = []
	for e in InputMap.action_get_events(action):
		if pad and e is InputEventJoypadButton:
			names.append(pad_button_name((e as InputEventJoypadButton).button_index))
		if not pad and e is InputEventKey:
			var k := e as InputEventKey
			var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			names.append(OS.get_keycode_string(code))
	return " / ".join(names) if not names.is_empty() else "—"


## Whether the face buttons are to be lettered the Nintendo way: as chosen in Options, or on Auto by what is plugged in.
static func nintendo_letters() -> bool:
	ensure()
	if pad_layout != 0:
		return pad_layout == 2
	for pad in Input.get_connected_joypads():
		var called := Input.get_joy_name(pad).to_lower()
		for bit in NINTENDO_PADS:
			if called.contains(bit) and not called.contains("xbox"):
				return true
	return false


## Xbox names unless the pad is lettered the Nintendo way, which swaps A with B and X with Y.
static func pad_button_name(button: JoyButton) -> String:
	const SWAPPED := {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X"}
	if SWAPPED.has(button) and nintendo_letters():
		return SWAPPED[button]
	const NAMES := {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3",
		JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
		JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
	}
	return NAMES.get(button, "Button %d" % button)


## A key or pad button as a fresh event the input map can hold (device -1: any pad), or null for anything else.
static func _clean(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var k := InputEventKey.new()
		var src := event as InputEventKey
		k.physical_keycode = src.physical_keycode if src.physical_keycode != KEY_NONE else src.keycode
		return k
	if event is InputEventJoypadButton:
		var b := InputEventJoypadButton.new()
		b.button_index = (event as InputEventJoypadButton).button_index
		b.device = -1
		return b
	return null


static func _same_kind(a: InputEvent, b: InputEvent) -> bool:
	return (a is InputEventKey and b is InputEventKey) or (a is InputEventJoypadButton and b is InputEventJoypadButton)


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return (a as InputEventKey).physical_keycode == (b as InputEventKey).physical_keycode
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	return false


## An action's key and pad-button bindings as strings for the file: "key:69", "pad:0". Sticks aren't saved:
## they always come from the project.
static func _binding_list(action: StringName) -> Array[String]:
	var out: Array[String] = []
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			out.append("key:%d" % (e as InputEventKey).physical_keycode)
		elif e is InputEventJoypadButton:
			out.append("pad:%d" % (e as InputEventJoypadButton).button_index)
	return out


static func _apply_binding_list(action: StringName, list: Array) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventJoypadButton:
			InputMap.action_erase_event(action, e)
	for item: String in list:
		var parts := item.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int():
			continue
		if parts[0] == "key":
			var k := InputEventKey.new()
			k.physical_keycode = parts[1].to_int() as Key
			InputMap.action_add_event(action, k)
		elif parts[0] == "pad":
			var b := InputEventJoypadButton.new()
			b.button_index = parts[1].to_int() as JoyButton
			b.device = -1
			InputMap.action_add_event(action, b)


static func _differs_from_project(action: StringName) -> bool:
	if ADDED.has(action):
		var had: Array[String] = ["key:%d" % ADDED[action][0], "pad:%d" % ADDED[action][1]]
		var has := _binding_list(action)
		had.sort()
		has.sort()
		return has != had
	if not ProjectSettings.has_setting("input/" + action):
		return true
	var original: Dictionary = ProjectSettings.get_setting("input/" + action)
	var now := _binding_list(action)
	var was: Array[String] = []
	for e: InputEvent in original.get("events", []):
		if e is InputEventKey:
			was.append("key:%d" % (e as InputEventKey).physical_keycode)
		elif e is InputEventJoypadButton:
			was.append("pad:%d" % (e as InputEventJoypadButton).button_index)
	now.sort()
	was.sort()
	return now != was
