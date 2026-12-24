extends SceneTree
## Writes the chart SongChart makes of some songs, to look at or compare: one JSON a song.
##   godot --headless --path . -s res://scratch/night_piano/chart.gd -- --out=/tmp/chart.json [--gap=1.6] a.ogg [b.ogg ...]


func _init() -> void:
	var streams: Array[AudioStream] = []
	var out := "/tmp/chart.json"
	var gap := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--gap="):
			gap = float(a.trim_prefix("--gap="))
		else:
			streams.append(AudioStreamOggVorbis.load_from_file(a))
	var from := Time.get_ticks_msec()
	var chart: RefCounted = load("res://scripts/night/song_chart.gd").listen(streams, gap)
	print("%d strikes, %d notes, %d ms" % [chart.strikes.size(), chart.notes.size(), Time.get_ticks_msec() - from])
	var beats: Variant = chart.get("beats")
	FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify({"notes": chart.notes, "strikes": chart.strikes,
			"beats": Array(beats) if beats != null else []}))
	quit()
