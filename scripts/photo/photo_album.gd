class_name PhotoAlbum
extends RefCounted
## The album Pip keeps: PNGs in `folder` with a caption each. It belongs to the player, not to a save slot, so
## loading an old save or starting again never loses a photo.

const PLAYER_FOLDER := "user://photos/"
const CAPTIONS := "res://lines/photo_captions.cfg"
## Tests point this elsewhere so they never touch the player's photos.
static var folder := PLAYER_FOLDER


static func _index() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(folder + "album.cfg")  # no file yet: an empty album
	return cfg


## Every photo, oldest first: {"file": full path, "caption", "place", "taken"}.
static func photos() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cfg := _index()
	for section in cfg.get_sections():
		var file := folder + section + ".png"
		if FileAccess.file_exists(file):
			out.append({"file": file, "caption": String(cfg.get_value(section, "caption", "")),
					"place": String(cfg.get_value(section, "place", "")), "taken": String(cfg.get_value(section, "taken", ""))})
	return out


## Saves `image` with a caption. Returns the photo (as in `photos`), or {} when it couldn't be written.
static func add(image: Image, caption: String, place: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(folder)
	var cfg := _index()
	var n := 1
	while cfg.has_section("photo_%04d" % n) or FileAccess.file_exists(folder + "photo_%04d.png" % n):
		n += 1
	var section := "photo_%04d" % n
	if image.save_png(folder + section + ".png") != OK:
		return {}
	var taken := Time.get_datetime_string_from_system(false, true)
	cfg.set_value(section, "caption", caption)
	cfg.set_value(section, "place", place)
	cfg.set_value(section, "taken", taken)
	if cfg.save(folder + "album.cfg") != OK:
		return {}
	return {"file": folder + section + ".png", "caption": caption, "place": place, "taken": taken}


## A caption from the lists named in `tags` and [any], the one used least in the album so far.
static func caption_for(tags: Array[String]) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(CAPTIONS) != OK:
		return ""
	var used := {}
	for photo in photos():
		used[photo["caption"]] = int(used.get(photo["caption"], 0)) + 1
	var fitting: Array = []
	for tag in tags:
		fitting.append_array(cfg.get_value(tag, "lines", []))
	var pool: Array = fitting.duplicate()
	pool.append_array(cfg.get_value("any", "lines", []))
	var fewest := 1 << 30
	var best: Array = []
	for line: String in pool:
		var k := int(used.get(line, 0))
		if k < fewest:
			fewest = k
			best = []
		if k == fewest:
			best.append(line)
	# a line about where he is or what he did beats a general one, while there's a fresh one
	var close := best.filter(func(line: String) -> bool: return fitting.has(line))
	if not close.is_empty() and randf() < 0.75:
		best = close
	return "" if best.is_empty() else String(best.pick_random())
