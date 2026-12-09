extends Control
## Music lab: a throwaway screen for hearing the layered music engine. Run scenes/music_lab.tscn on its own
## (F6). Not part of the game.
##   left / right     mood down / up the ladder (explore, tension, battle), starting on the next bar
##   up / down        pick a stinger
##   talk (E, A)      play the picked stinger: its hit lands on its beat or bar
##   fart (Q, X)      switch track: placeholder stems <-> Olympus
## The screen shows bar and beat as heard, each stem's level, and what the engine scheduled and when it fired.

const TRACKS: Array[String] = [
	"res://assets/music/placeholder/track.json",
	"res://assets/music/olympus/track.json",
]

var _music: Music
var _track_i := 0
var _stinger_i := 0
var _info: Label
var _log: Label
var _flash: ColorRect
var _bar_flash := false
var _lines: Array[String] = []


func _ready() -> void:
	_music = Music.ensure(self)
	_music.play_track(TRACKS[_track_i], 0.0)
	_music.beat.connect(_on_beat)
	_music.mood_changed.connect(func(m: String) -> void: _note("mood %s starts" % m))
	_music.stinger_played.connect(func(s: String, b: float) -> void: _note("stinger %s, hit on beat %.0f" % [s, b]))
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.09, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_flash = ColorRect.new()
	_flash.position = Vector2(80, 70)
	_flash.size = Vector2(60, 60)
	add_child(_flash)
	_info = Label.new()
	_info.position = Vector2(170, 60)
	_info.add_theme_font_size_override("font_size", 30)
	add_child(_info)
	_log = Label.new()
	_log.position = Vector2(80, 840)
	_log.add_theme_font_size_override("font_size", 24)
	_log.modulate = Color(0.75, 0.8, 0.85)
	add_child(_log)


func _on_beat(n: int) -> void:
	_bar_flash = n % _music.track.beats_per_bar == 0
	_flash.color = Color(1.0, 0.75, 0.2) if _bar_flash else Color(0.5, 0.7, 1.0)
	_flash.modulate.a = 1.0


func _note(text: String) -> void:
	_lines.append("%8.2f s  %s" % [_music.music_time(), text])
	if _lines.size() > 9:
		_lines.pop_front()
	_log.text = "\n".join(_lines)


func _process(delta: float) -> void:
	_flash.modulate.a = maxf(0.0, _flash.modulate.a - delta * 4.0)
	var t := _music.track
	if t == null:
		return
	var beat := _music.heard_beat()
	var whole := maxi(floori(beat), 0)
	var lines: Array[String] = []
	lines.append("%s   %s bpm, %d/4, %d-beat loop" % [t.name, t.bpm, t.beats_per_bar, t.loop_beats])
	lines.append("bar %d   beat %d" % [whole / t.beats_per_bar + 1, whole % t.beats_per_bar + 1])
	lines.append("")
	lines.append("mood (left/right):  " + "   ".join(t.moods.map(func(m: String) -> String:
		return "[%s]" % m if m == _music.current_mood() else m)))
	lines.append("level on the ladder: %.2f" % _music.level)
	var gains := t.gains_at(_music.level)
	for i in t.stems.size():
		lines.append("  %-8s %s %3d%%" % [t.stems[i], "#".repeat(roundi(gains[i] * 30)).rpad(30, "."), roundi(gains[i] * 100)])
	lines.append("")
	var names: Array = t.stingers.keys()
	if names.is_empty():
		lines.append("stingers: this track has none (Q switches track)")
	else:
		_stinger_i = clampi(_stinger_i, 0, names.size() - 1)
		var shown: Array[String] = []
		for i in names.size():
			var s: String = names[i]
			var label := "%s (on the %s)" % [s, t.stingers[s]["on"]]
			shown.append("> " + label if i == _stinger_i else "  " + label)
		lines.append("stinger (up/down, E to play):")
		lines.append_array(shown)
	lines.append("")
	lines.append("Q: switch track")
	_info.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or _music.track == null:
		return
	var t := _music.track
	var mood := t.mood_index(_music.current_mood())
	if event.is_action_pressed("move_right") and mood < t.moods.size() - 1:
		_music.set_mood(t.moods[mood + 1])
		_note("asked for %s (next bar)" % t.moods[mood + 1])
	elif event.is_action_pressed("move_left") and mood > 0:
		_music.set_mood(t.moods[mood - 1])
		_note("asked for %s (next bar)" % t.moods[mood - 1])
	elif event.is_action_pressed("move_down"):
		_stinger_i += 1
	elif event.is_action_pressed("move_up"):
		_stinger_i = maxi(_stinger_i - 1, 0)
	elif event.is_action_pressed("talk") and not t.stingers.is_empty():
		var s: String = t.stingers.keys()[clampi(_stinger_i, 0, t.stingers.size() - 1)]
		_music.play_stinger(s)
		_note("asked for stinger %s" % s)
	elif event.is_action_pressed("fart"):
		_track_i = (_track_i + 1) % TRACKS.size()
		_music.play_track(TRACKS[_track_i], 1.0)
		_note("switched track")
