class_name RhythmStage
extends Node2D
## Shared bits for the throwaway rhythm prototypes: a painted backdrop, the BeatClock, judgement pop-ups
## ("Perfect!" floating up), a beat pulse and a little screen shake, a score line, and ui_cancel (Esc, pad B)
## back to the rhythm menu. Each game extends this and draws its own pieces in _draw.

const MENU := "res://scenes/rhythm/rhythm_menu.tscn"
const FONT_SIZE := 44

## The painting behind the game, dimmed.
@export var backdrop: Texture2D
@export_range(0.0, 1.0) var backdrop_dim := 0.45

@export_group("Recorded track")
## A recorded track (a licensed Filmstro render, say) to play instead of the game's generated tune. The charts
## are counted in beats, so they follow any tempo. Empty: the generated tune.
@export var track: AudioStream
## The track's tempo in beats per minute. 0 reads it from the Ogg or MP3 import settings (BPM field).
@export var track_bpm := 0.0
## Seconds from the start of the file to its first downbeat, where the game's beat 0 falls.
@export var track_first_beat := 0.0
@export_group("")

var clock: BeatClock
## Whether the HUD shows score and combo.
var show_score := true
var font: Font
var score := 0
var combo := 0
var best_combo := 0
## 1 on each beat, falling to 0 before the next: for things that bounce on the beat.
var pulse := 0.0
var _popups: Array = []  # [text, position, colour, age]
var _shake := 0.0
var _counts := {"perfect": 0, "good": 0, "miss": 0}


func _ready() -> void:
	font = ThemeDB.fallback_font
	if backdrop:
		var bg := Sprite2D.new()
		bg.texture = backdrop
		bg.centered = false
		bg.scale = Vector2(1920.0, 1080.0) / backdrop.get_size()
		bg.modulate = Color(1, 1, 1).darkened(backdrop_dim)
		bg.z_index = -10
		add_child(bg)
	clock = BeatClock.new()
	add_child(clock)
	clock.beat.connect(_on_beat)


## Starts the music: the recorded `track` if one is set, otherwise the game's generated tune.
func play_music(song: Dictionary) -> void:
	if track:
		clock.use_track(track, track_bpm, track_first_beat)
	else:
		clock.use_song(song)
	clock.start()


func _on_beat(_n: int) -> void:
	pulse = 1.0


func _process(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta / maxf(clock.seconds_per_beat(), 0.1) * 1.6)
	_shake = maxf(0.0, _shake - delta * 3.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 14.0
	for p: Array in _popups:
		p[3] += delta
	_popups = _popups.filter(func(p: Array) -> bool: return p[3] < 0.7)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		clock.stop()
		if MinigameLink.active():  # started from a creature in the world: back to it, not to the menu
			MinigameLink.leave()
			return
		get_tree().change_scene_to_file(MENU)


## Counts a judgement, bumps score and combo, and shows it where it happened.
func show_judgement(kind: String, at: Vector2) -> void:
	_counts[kind] += 1
	match kind:
		"perfect":
			combo += 1
			score += 100 + combo * 5
			popup("Perfect!", at, Color(1.0, 0.92, 0.35))
		"good":
			combo += 1
			score += 50 + combo * 2
			popup("Good", at, Color(0.6, 1.0, 0.6))
		_:
			combo = 0
			popup("Miss", at, Color(1.0, 0.45, 0.45))
			shake(0.6)
	best_combo = maxi(best_combo, combo)


func popup(text: String, at: Vector2, colour := Color.WHITE) -> void:
	_popups.append([text, at, colour, 0.0])


func shake(amount := 1.0) -> void:
	_shake = maxf(_shake, amount)


func tally() -> String:
	return "Perfect %d   Good %d   Miss %d   Best combo %d" % [_counts["perfect"], _counts["good"], _counts["miss"], best_combo]


## Text centred on a point.
func text_at(text: String, at: Vector2, size := FONT_SIZE, colour := Color.WHITE, outline := 8) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w / 2.0, size * 0.35)
	if outline > 0:
		draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, 0.75 * colour.a))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)


## Draws the pop-ups and the score line; call at the end of a game's _draw.
func draw_hud(title: String, hint: String) -> void:
	for p: Array in _popups:
		var k: float = p[3] / 0.7
		var c: Color = p[2]
		c.a = 1.0 - k * k
		text_at(p[0], p[1] + Vector2(0, -90.0 * k), int(56 + 20 * (1.0 - k)), c)
	text_at(title, Vector2(960, 50), 40, Color(1, 1, 1, 0.9))
	if show_score:
		text_at("Score %d    Combo %d" % [score, combo], Vector2(960, 100), 32, Color(1, 0.95, 0.8))
	text_at(hint + "    Esc / %s: back" % GameSettings.pad_button_name(JOY_BUTTON_B), Vector2(960, 1050), 26, Color(1, 1, 1, 0.7), 6)


## A rounded arrow pointing `dir` ("left", "right", "up", "down"), for lanes and prompts.
func draw_arrow(at: Vector2, dir: String, size: float, colour: Color, filled := true) -> void:
	var pts := PackedVector2Array([Vector2(0, -1), Vector2(0.9, 0.05), Vector2(0.38, 0.05), Vector2(0.38, 0.85),
		Vector2(-0.38, 0.85), Vector2(-0.38, 0.05), Vector2(-0.9, 0.05)])
	var angle: float = {"up": 0.0, "right": PI / 2.0, "down": PI, "left": -PI / 2.0}[dir]
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + p.rotated(angle) * size)
	if filled:
		draw_colored_polygon(out, colour)
	out.append(out[0])
	draw_polyline(out, Color(0, 0, 0, 0.6 * colour.a) if filled else colour, 4.0 if filled else 6.0, true)
