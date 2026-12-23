class_name PhotoAlbum
extends RefCounted
## The album Pip keeps: PNGs in `folder` with a caption each. It belongs to the player, not to a save slot, so
## loading an old save or starting again never loses a photo.

const PLAYER_FOLDER := "user://photos/"
const THUMBS := "thumbs/"  ## inside `folder`: small copies, so the album's pages turn at once
const THUMB_WIDE := 400
const CAPTIONS := "res://lines/photo_captions.cfg"
## Tests point this elsewhere so they never touch the player's photos.
static var folder := PLAYER_FOLDER


static func _index() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(folder + "album.cfg")  # no file yet: an empty album
	return cfg


## Every photo, oldest first: {"id", "file": full path, "caption", "place", "taken"}.
static func photos() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cfg := _index()
	for section in cfg.get_sections():
		var file := folder + section + ".png"
		if FileAccess.file_exists(file):
			out.append({"id": section, "file": file, "caption": String(cfg.get_value(section, "caption", "")),
					"place": String(cfg.get_value(section, "place", "")), "taken": String(cfg.get_value(section, "taken", ""))})
	return out


## Saves `image` with a caption. Returns the photo (as in `photos`), or {} when it couldn't be written.
static func add(image: Image, caption: String, place: String) -> Dictionary:
	DirAccess.make_dir_recursive_absolute(folder)
	var cfg := _index()
	var n := 1
	for taken_id in cfg.get_sections():  # after the newest, so a thrown-away photo's number isn't used in the middle
		n = maxi(n, int(taken_id.trim_prefix("photo_")) + 1)
	while FileAccess.file_exists(folder + "photo_%04d.png" % n):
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
	_make_thumb(section, image)
	return {"id": section, "file": folder + section + ".png", "caption": caption, "place": place, "taken": taken}


## The small copy of a photo from `photos`, made now if it's from before there were any. Null if the photo won't open.
static func thumb(photo: Dictionary) -> Image:
	var file := _thumb_file(photo["id"])
	if FileAccess.file_exists(file):
		var small := Image.load_from_file(ProjectSettings.globalize_path(file))
		if small != null:
			return small
	var image := Image.load_from_file(ProjectSettings.globalize_path(photo["file"]))
	return null if image == null else _make_thumb(photo["id"], image)


static func _thumb_file(id: String) -> String:
	return folder + THUMBS + id + ".jpg"


static func _make_thumb(id: String, image: Image) -> Image:
	var small := image.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	var wide := mini(THUMB_WIDE, small.get_width())
	small.resize(wide, maxi(1, roundi(float(wide) * image.get_height() / image.get_width())), Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(folder + THUMBS)
	small.save_jpg(_thumb_file(id), 0.85)
	return small


## Throws a photo away for good. False if its file wouldn't go, and then the album still has it.
static func remove(id: String) -> bool:
	var cfg := _index()
	if not cfg.has_section(id):
		return false
	if FileAccess.file_exists(folder + id + ".png") and DirAccess.remove_absolute(folder + id + ".png") != OK:
		return false
	if FileAccess.file_exists(_thumb_file(id)):
		DirAccess.remove_absolute(_thumb_file(id))
	cfg.erase_section(id)
	return cfg.save(folder + "album.cfg") == OK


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
