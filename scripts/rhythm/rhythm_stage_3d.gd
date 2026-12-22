class_name RhythmStage3D
extends StageGame3D
## A music game in the 3D world that is played to the beat: the BeatClock, the tune, a pulse on each beat, judgements and
## the score. The flat version, for the games that still are, is RhythmStage.

var clock: BeatClock
## 1 on each beat, falling to 0 before the next: for things that bounce on the beat.
var pulse := 0.0
var score := 0
var combo := 0
var best_combo := 0
var _counts := {"perfect": 0, "good": 0, "miss": 0}
var _music_db := -6.0


func enter(p_host: Node, p_anchor: Transform3D) -> void:
	clock = BeatClock.new()
	add_child(clock)
	clock.player.bus = GameSettings.bus("Music")
	_music_db = clock.player.volume_db
	clock.beat.connect(func(_n: int) -> void: pulse = 1.0)
	super.enter(p_host, p_anchor)


func exit() -> Dictionary:
	clock.stop()
	return super.exit()


## A recorded track by path, imported or not (local_music/ isn't on every machine). Null when it isn't there.
static func recorded(path: String) -> AudioStreamOggVorbis:
	if ResourceLoader.exists(path):
		return load(path) as AudioStreamOggVorbis
	return AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null


func _process(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta / maxf(clock.seconds_per_beat(), 0.1) * 1.6)
	super(delta)


## Turns the music toward `down` decibels under its own level.
func _duck(down: float, delta: float) -> void:
	clock.player.volume_db = move_toward(clock.player.volume_db, _music_db - down, delta * 20.0)


## Counts a judgement and bumps score and combo.
func _count_judgement(kind: String) -> void:
	_counts[kind] += 1
	match kind:
		"perfect":
			combo += 1
			score += 100 + combo * 5
		"good":
			combo += 1
			score += 50 + combo * 2
		_:
			combo = 0
	best_combo = maxi(best_combo, combo)


func _clear_score() -> void:
	score = 0
	combo = 0
	best_combo = 0
	for kind: String in _counts:
		_counts[kind] = 0


func tally() -> String:
	return "Perfect %d   Good %d   Miss %d   Best combo %d" % [_counts["perfect"], _counts["good"], _counts["miss"], best_combo]
