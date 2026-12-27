class_name MusicTrack
extends RefCounted
## One piece of music for the layered engine (Music): a folder of stems that loop together at one fixed
## tempo, described by a `track.json` beside them. Filmstro exports, or any stems cut at the same samples,
## drop in as a new folder with its own track.json; nothing in code changes.
##
## track.json:
##   name            shown in logs
##   bpm             the fixed tempo
##   beats_per_bar   4 for 4/4
##   loop_beats      the loop's length in beats (every stem is exactly this long)
##   first_beat      seconds into the files where beat 0 (a downbeat) falls; 0 when the loop starts on one
##   fade_beats      how long a mood change crossfades, in beats, unless the caller says otherwise
##   stems           { name: file } relative to the folder, all the same length, all looping
##   parts           optional: { job: [stems] }, what each stem is for, so Music.shape() can say "drop the beat" on any
##                   track. The usual jobs are beat, low, body and tune; a track may have more (The Divide's two banks).
##   back_in         optional: the order the stems come back in after Music.stop_band(); their own order without it
##   moods           an ordered list, calm to intense: { name, mix: { stem: gain 0..1 } }; stems a mood
##                   leaves out are silent in it. The order is the intensity ladder that Music.drive() blends
##                   along (0 = the first mood), so the conventional set is explore, tension, battle.
##   stingers        { name: { file, on: "now"|"beat"|"bar"|"phrase", pickup_beats, volume_db, duck_db } }
##                   `on` is where the stinger's hit lands by default; `pickup_beats` is how long its lead-in
##                   is before that hit (the file starts that much early); `duck_db` lowers the music under it.

const QUANTIZE: Array[String] = ["now", "beat", "bar", "phrase"]

var name := ""
var folder := ""
var bpm := 120.0
var beats_per_bar := 4
var loop_beats := 0.0
var first_beat := 0.0
var fade_beats := 2.0
## Stem names in a fixed order: stream index i in Music's AudioStreamSynchronized is stems[i].
var stems: Array[String] = []
var stem_files: Array[String] = []
## job -> the indexes of the stems that do it
var parts := {}
## The stems' indexes in the order they come back in (Music.stop_band).
var back_in: Array[int] = []
## Mood names, calm to intense, and each one's gain per stem (same order as `stems`).
var moods: Array[String] = []
var mixes: Array[PackedFloat32Array] = []
## name -> { file, on, pickup_beats, volume_db, duck_db }
var stingers: Dictionary = {}
## Problems found while loading. Empty means the track is usable.
var errors: Array[String] = []


static func load_json(path: String) -> MusicTrack:
	var track := MusicTrack.new()
	track.folder = path.get_base_dir()
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(text)
	if not data is Dictionary:
		track.errors.append("%s: not a JSON object" % path)
		return track
	track._read(data as Dictionary, path)
	return track


func _read(d: Dictionary, path: String) -> void:
	name = str(d.get("name", path.get_base_dir().get_file()))
	bpm = float(d.get("bpm", 0.0))
	beats_per_bar = int(d.get("beats_per_bar", 4))
	loop_beats = float(d.get("loop_beats", 0.0))
	first_beat = float(d.get("first_beat", 0.0))
	fade_beats = float(d.get("fade_beats", 2.0))
	if bpm <= 0.0:
		errors.append("%s: bpm must be above 0" % path)
	if loop_beats <= 0.0:
		errors.append("%s: loop_beats must be above 0" % path)
	if beats_per_bar <= 0:
		errors.append("%s: beats_per_bar must be above 0" % path)
	var stem_dict: Dictionary = d.get("stems", {})
	for stem: String in stem_dict:
		stems.append(stem)
		stem_files.append(folder.path_join(str(stem_dict[stem])))
	if stems.is_empty():
		errors.append("%s: no stems" % path)
	var jobs: Dictionary = d.get("parts", {})
	for job: String in jobs:
		parts[job] = _indexes(jobs[job], "part " + job, path)
	back_in = _indexes(d.get("back_in", []), "back_in", path)
	for i in stems.size():
		if not i in back_in:
			back_in.append(i)
	for m: Variant in d.get("moods", []):
		var mood := m as Dictionary
		var mix := PackedFloat32Array()
		mix.resize(stems.size())
		var gains: Dictionary = mood.get("mix", {})
		for stem: String in gains:
			var i := stems.find(stem)
			if i < 0:
				errors.append("%s: mood %s uses unknown stem %s" % [path, mood.get("name", "?"), stem])
				continue
			mix[i] = clampf(float(gains[stem]), 0.0, 1.0)
		moods.append(str(mood.get("name", "mood%d" % moods.size())))
		mixes.append(mix)
	if moods.is_empty():
		errors.append("%s: no moods" % path)
	var st: Dictionary = d.get("stingers", {})
	for s: String in st:
		var info := st[s] as Dictionary
		var on := str(info.get("on", "beat"))
		if not on in QUANTIZE:
			errors.append("%s: stinger %s has on=%s (use one of %s)" % [path, s, on, QUANTIZE])
			on = "beat"
		stingers[s] = {
			"file": folder.path_join(str(info.get("file", ""))),
			"on": on,
			"pickup_beats": float(info.get("pickup_beats", 0.0)),
			"volume_db": float(info.get("volume_db", 0.0)),
			"duck_db": float(info.get("duck_db", 0.0)),
		}


func _indexes(named: Array, what: String, path: String) -> Array[int]:
	var out: Array[int] = []
	for stem: Variant in named:
		var i := stems.find(str(stem))
		if i < 0:
			errors.append("%s: %s has unknown stem %s" % [path, what, stem])
		else:
			out.append(i)
	return out


## Each stem's share under `gains`, by stem name, by job or "*" for all of them. They multiply; a name this track
## doesn't have is passed over, so one shape works on every track.
func shares(gains: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(stems.size())
	out.fill(1.0)
	for who: String in gains:
		var which: Array = range(stems.size()) if who == "*" else parts.get(who, [stems.find(who)])
		for i: int in which:
			if i >= 0:
				out[i] *= maxf(float(gains[who]), 0.0)
	return out


func seconds_per_beat() -> float:
	return 60.0 / bpm


func loop_seconds() -> float:
	return loop_beats * seconds_per_beat()


## Seconds in one quantize unit ("now" is 0).
func unit_seconds(on: String) -> float:
	match on:
		"beat":
			return seconds_per_beat()
		"bar":
			return seconds_per_beat() * beats_per_bar
		"phrase":
			return seconds_per_beat() * beats_per_bar * 4
	return 0.0


## The mood's place on the intensity ladder, or -1.
func mood_index(mood: String) -> int:
	return moods.find(mood)


## Each stem's gain (0..1) at a level on the ladder: between two whole levels, the two moods crossfade.
## Stems are parts of one mix that sum, so a plain linear crossfade per stem keeps the loudness even.
func gains_at(level: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(stems.size())
	if mixes.is_empty():
		return out
	var l := clampf(level, 0.0, mixes.size() - 1.0)
	var lo := floori(l)
	var hi := mini(lo + 1, mixes.size() - 1)
	var f := l - lo
	for i in stems.size():
		out[i] = lerpf(mixes[lo][i], mixes[hi][i], f)
	return out


## The music time (seconds, counted from beat 0 and running on through loops) of the first `on` boundary
## at least `lead` seconds after `now`. "now" gives now + lead. Pure maths, so tests can check it.
func next_boundary(now: float, on: String, lead := 0.0) -> float:
	var unit := unit_seconds(on)
	if unit <= 0.0:
		return now + lead
	return ceilf((now + lead - 1e-6) / unit) * unit
