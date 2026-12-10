class_name BuildPipFrames
extends RefCounted
## Rebuilds assets/pip/pip_frames.tres (Pip's SpriteFrames) from his sheets.
## Every res://assets/pip/pip_<kind>_<direction>_sheet.png becomes an animation
## "<kind>_<direction>", one 320x320 frame per cell, left to right.
##
## Run after replacing or adding sheets (see docs/recipes/pip-blender.md):
##   BuildPipFrames.build()    # e.g. from Ziva's execute_script
##   BuildPipFrames.build_mole()   # the mole's: assets/mole/mole_<kind>_<direction>_sheet.png, 400x400 frames
## The sheets must be imported by the editor first.
## The rebuilt file keeps its own uid and the sheets' uids, also when run from a script outside the editor
## (`godot --headless -s`), where Godot doesn't know them and would otherwise save the file without any.

const SHEET_DIR := "res://assets/pip/"
const OUTPUT := "res://assets/pip/pip_frames.tres"
const FRAME_SIZE := 320
## Frames per second by kind; anything not listed uses DEFAULT_FPS.
const FPS := {"walk": 9.0, "idle": 8.0, "run": 12.0, "creep": 7.0}
const DEFAULT_FPS := 8.0


static func build() -> String:
	return build_from(SHEET_DIR, "pip_", OUTPUT, FRAME_SIZE)


static func build_mole() -> String:
	return build_from("res://assets/mole/", "mole_", "res://assets/mole/mole_frames.tres", 400)


## Every <dir><prefix><kind>_<direction>_sheet.png becomes "<kind>_<direction>", frame_size square frames.
static func build_from(sheet_dir: String, prefix: String, output: String, frame_size: int) -> String:
	var old_uid := _uid_of(output)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var report := PackedStringArray()
	var files := DirAccess.get_files_at(sheet_dir)
	files.sort()
	for file in files:
		if not (file.begins_with(prefix) and file.ends_with("_sheet.png")):
			continue
		var parts := file.trim_prefix(prefix).trim_suffix("_sheet.png").split("_", false, 1)
		if parts.size() != 2:
			report.append("skipped " + file + " (name isn't " + prefix + "<kind>_<direction>_sheet.png)")
			continue
		var anim := StringName(parts[0] + "_" + parts[1])
		var sheet: Texture2D = load(sheet_dir + file)
		if sheet == null:
			report.append("skipped " + file + " (not imported yet)")
			continue
		@warning_ignore("integer_division")  # Whole pixels / whole frames on purpose.
		var count := sheet.get_width() / frame_size
		frames.add_animation(anim)
		frames.set_animation_loop(anim, true)
		frames.set_animation_speed(anim, FPS.get(parts[0], DEFAULT_FPS))
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * frame_size, 0, frame_size, frame_size)
			frames.add_frame(anim, atlas)
		report.append("%s: %d frames" % [anim, count])
	var err := ResourceSaver.save(frames, output)
	if err == OK and old_uid != ResourceUID.INVALID_ID:
		err = ResourceSaver.set_uid(output, old_uid)
	if err == OK:
		err = _restore_sheet_uids(output)
	report.append("saved " + output + (" OK" if err == OK else " FAILED (%d)" % err))
	return "\n".join(report)


## The uid a resource file already has: Godot's own record, or else the uid="..." in the file's first line.
static func _uid_of(path: String) -> int:
	var id := ResourceLoader.get_resource_uid(path)
	if id != ResourceUID.INVALID_ID:
		return id
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ResourceUID.INVALID_ID
	return _uid_in(file.get_line())


## Puts each sheet's uid (from its .import) back into the saved file's ext_resource lines that lack one.
## Outside the editor the saver doesn't know imported files' uids, and telling ResourceUID didn't help (4.7.2).
static func _restore_sheet_uids(path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var lines := file.get_as_text().split("\n")
	file.close()
	var changed := false
	for i in lines.size():
		var line := lines[i]
		if not line.begins_with("[ext_resource ") or line.contains(" uid=\""):
			continue
		var at := line.find(" path=\"")
		if at < 0:
			continue
		var ext_path := line.substr(at + 7, line.find("\"", at + 7) - at - 7)
		var id := _import_uid(ext_path)
		if id == ResourceUID.INVALID_ID:
			continue
		lines[i] = line.insert(at, " uid=\"%s\"" % ResourceUID.id_to_text(id))
		changed = true
	if not changed:
		return OK
	file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	return OK


## The uid in an imported file's .import, or INVALID_ID.
static func _import_uid(path: String) -> int:
	var file := FileAccess.open(path + ".import", FileAccess.READ)
	if file == null:
		return ResourceUID.INVALID_ID
	while not file.eof_reached():
		var id := _uid_in(file.get_line())
		if id != ResourceUID.INVALID_ID:
			return id
	return ResourceUID.INVALID_ID


## The id in a line holding uid="uid://...", or INVALID_ID.
static func _uid_in(line: String) -> int:
	var at := line.find("uid=\"uid://")
	if at < 0:
		return ResourceUID.INVALID_ID
	var start := at + 5
	var end := line.find("\"", start)
	return ResourceUID.text_to_id(line.substr(start, end - start))
