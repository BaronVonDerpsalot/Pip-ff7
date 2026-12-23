extends Node2D
## The rhythm prototypes' menu (throwaway, not part of the slice). Up and down pick, talk (A / Space) starts.
## Run scenes/rhythm/rhythm_menu.tscn on its own (F6). Every game comes back here with ui_cancel (Esc / B).

## [title, scene, one-line description]
const GAMES := [
	["Mushroom stacking", "res://scenes/rhythm/mushroom_stack.tscn", "Falling mushrooms; fill a row and Pip eats it, and the music builds"],
	["Tap-along calibration", "res://scenes/rhythm/calibrate.tscn", "Do this first: sets the lag for your TV and pad"],
	["Dance-off", "res://scenes/rhythm/dance_off.tscn", "Out-dance the hypnotised mole on the d-pad"],
	["Frog choir", "res://scenes/rhythm/frog_choir.tscn", "Cue each section on time, or they stop and stare"],
	["Lullaby tiptoe", "res://scenes/rhythm/lullaby.tscn", "Creep past the sleeping beast on the beat"],
]

var _pick := 0
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	BeatClock.load_calibration()
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/screens/marsh/marsh_willow_bg.jpg")
	bg.centered = false
	bg.scale = Vector2(1920.0, 1080.0) / bg.texture.get_size()
	bg.modulate = Color(0.45, 0.45, 0.5)
	add_child(bg)
	bg.show_behind_parent = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_down"):
		_pick = (_pick + 1) % GAMES.size()
	elif event.is_action_pressed("move_up"):
		_pick = (_pick + GAMES.size() - 1) % GAMES.size()
	elif event.is_action_pressed("talk"):
		get_tree().change_scene_to_file(GAMES[_pick][1])
		return
	queue_redraw()


func _draw() -> void:
	_text("Pip's rhythm corner", Vector2(960, 170), 72, Color(1, 0.92, 0.6))
	_text("Lag offset: %+d ms" % roundi(BeatClock.calibration * 1000.0), Vector2(960, 250), 30, Color(1, 1, 1, 0.75))
	for i in GAMES.size():
		var y := 380.0 + i * 110.0
		var on := i == _pick
		if on:
			draw_rect(Rect2(560, y - 48, 800, 96), Color(1, 0.85, 0.4, 0.25))
			draw_rect(Rect2(560, y - 48, 800, 96), Color(1, 0.85, 0.4, 0.9), false, 4.0)
		_text(GAMES[i][0], Vector2(960, y - 10), 48 if on else 40, Color.WHITE if on else Color(1, 1, 1, 0.7))
		_text(GAMES[i][2], Vector2(960, y + 30), 24, Color(1, 1, 1, 0.6 if on else 0.4))
	_text("Up / Down: pick    A / Space: play    Esc / B in a game: back here", Vector2(960, 1040), 26, Color(1, 1, 1, 0.6))


func _text(text: String, at: Vector2, size: int, colour: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w / 2.0, size * 0.35)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.7))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
