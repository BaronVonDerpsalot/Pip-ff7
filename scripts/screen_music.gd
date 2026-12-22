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
	var path: String = data().get("tracks", {}).get(id, "")
	var fade := float(data().get("fade_seconds", 2.0))
	if path == "" or not FileAccess.file_exists(path):
		path = fallback
	if path == "":
		Music.ensure(from).silence(fade)
	else:
		Music.ensure(from).play_track_once(path, fade)


static func apply(screen: Node) -> void:
	data()
	var key := screen.scene_file_path.get_file().get_basename()
	var id: String = _data.get("screens", {}).get(key, "")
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
