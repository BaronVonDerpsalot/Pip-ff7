class_name ScreenMusic
extends RefCounted
## Picks a screen's music from assets/music/screen_music.json (scene file name -> track id -> track.json) and has
## Music switch to it, fading from the old one. Edit the json to move a track to another screen. A screen that
## isn't listed, or whose track isn't on this machine (the district tracks are private and not in the repo),
## leaves the music alone. A screen mapped to "none" fades the music out to silence instead.

const MAP := "res://assets/music/screen_music.json"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(MAP):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAP))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("ScreenMusic: %s isn't a json object" % MAP)
	return _data


## Plays track `id` from the map, fading from the old one. When the track isn't on this machine it plays
## `fallback` (a track.json path), or fades to silence when that is empty, so another place's music never loops on.
static func play(from: Node, id: String, fallback := "") -> void:
	if data().get("pools", {}).has(id):
		play_pool(from, id)
		return
	var path: String = data().get("tracks", {}).get(id, "")
	var fade := float(data().get("fade_seconds", 2.0))
	if path == "" or not FileAccess.file_exists(path):
		path = fallback
	if path == "":
		Music.ensure(from).silence(fade)
	else:
		Music.ensure(from).play_track_once(path, fade)


## Plays from pool `id` of the map, with the track id `odd` as its odd one out. A `playlists` entry of the same
## id wins when any of its tracks is on this machine: those play in order instead.
static func play_pool(from: Node, id: String, odd := "") -> void:
	var tracks: Dictionary = data().get("tracks", {})
	var to_path := func(t: String) -> String: return tracks.get(t, "")
	var list: Array = data().get("playlists", {}).get(id, []).map(to_path)
	if Music.ensure(from).play_list(list, float(data().get("list_fade_seconds", 3.0))):
		return
	var paths: Array = data().get("pools", {}).get(id, []).map(to_path)
	Music.ensure(from).play_pool(paths, tracks.get(odd, ""), float(data().get("fade_seconds", 5.0)))


## The track.json paths of pool `id` that are on this machine.
static func here(id: String) -> Array[String]:
	var out: Array[String] = []
	for t: String in data().get("pools", {}).get(id, []):
		var path: String = data().get("tracks", {}).get(t, "")
		if FileAccess.file_exists(path):
			out.append(path)
	return out


static func apply(screen: Node) -> void:
	data()
	var key := screen.scene_file_path.get_file().get_basename()
	var id: String = _data.get("screens", {}).get(key, "")
	for prefix: String in _data.get("screen_prefixes", {}):
		if id == "" and key.begins_with(prefix):
			id = _data["screen_prefixes"][prefix]
	if _data.get("pools", {}).has(id):
		if not here(id).is_empty():   # or Music would be started for nothing, and play its default track
			play_pool(screen, id)
		return
	if id == "":
		return
	if id == "none":
		Music.ensure(screen).silence(float(_data.get("fade_seconds", 2.0)))
		return
	var path: String = _data.get("tracks", {}).get(id, "")
	if path == "":
		push_warning("ScreenMusic: no track '%s' for screen %s" % [id, key])
		return
	Music.ensure(screen).play_track_once(path, float(_data.get("fade_seconds", 2.0)))
